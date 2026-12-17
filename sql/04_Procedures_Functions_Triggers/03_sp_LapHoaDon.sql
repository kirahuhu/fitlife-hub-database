-- =====================================================================
-- File: 03_sp_LapHoaDon.sql
-- Mục tiêu: Tạo/cập nhật dbo.sp_LapHoaDon — lập hóa đơn mới, thêm dòng
--          chi tiết, tính tổng tiền, trạng thái Chờ thanh toán.
-- Database: FitLifeHub (SQL Server 2022)
-- Trạng thái: SOURCE ONLY — chưa deploy; chờ review/phê duyệt.
-- =====================================================================
-- Input:
--   @MaHV CHAR(10), @MaNV CHAR(10), @MaCN CHAR(5)
--   @ChiTiet dbo.TTp_ChiTietHoaDon READONLY (MaSP, MaGoi, SoLuong)
--   @GiamGia DECIMAL(12,0) = 0
-- Output: result set (MaHD, TongTien, SoDong)
--
-- Quy tắc: RB12 (chỉ hàng đang kinh doanh), RB17 (khóa/tham chiếu hóa đơn),
-- RB19 (mới = Chờ thanh toán), RB20 (giá lịch sử tại thời điểm bán),
-- RB21 (TongTien = tổng thành tiền - GiamGia), RB22 (mỗi dòng đúng một
-- MaSP/MaGoi, SoLuong > 0, DonGia >= 0).
--
-- Không: thanh toán, trừ kho, kích hoạt gói, cộng Loyalty. Kiểm tra tồn kho
-- RB14 chỉ là kiểm tra sớm, không phải reservation và không đảm bảo khi thanh toán.
--
-- Transaction:
--   - Không có transaction ngoài: SP tự BEGIN/COMMIT hoặc ROLLBACK.
--   - Có transaction ngoài: SP dùng SAVE TRANSACTION sp_LapHoaDon_Savepoint
--     và không COMMIT; caller quyết định COMMIT/ROLLBACK.
--   - CATCH phân biệt XACT_STATE(): 1 = committable (rollback own/savepoint),
--     -1 = uncommittable (không rollback savepoint; own -> full rollback,
--     caller -> không rollback caller, báo caller phải ROLLBACK), 0 = không
--     còn transaction (không ROLLBACK, THROW lỗi ban đầu).
--   - 51015 là lỗi bọc cho các trường hợp cần hướng dẫn caller (doomed/không
--     có savepoint/rollback thất bại), giữ thông điệp lỗi gốc kèm hướng dẫn.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_LapHoaDon
    @MaHV CHAR(10),
    @MaNV CHAR(10),
    @MaCN CHAR(5),
    @ChiTiet dbo.TTp_ChiTietHoaDon READONLY,
    @GiamGia DECIMAL(12,0) = 0
AS
BEGIN
    SET NOCOUNT ON;
    -- XACT_ABORT OFF để THROW kiểm soát không làm doomed transaction.
    -- CATCH tự rollback theo XACT_STATE; khôi phục ON trước COMMIT/khi lỗi.
    SET XACT_ABORT OFF;

    DECLARE @MaHD CHAR(10),
            @MaHDSeq BIGINT,
            @TongTienThanhRaw DECIMAL(38,0),
            @TongTienThanh DECIMAL(15,0),
            @TongTien DECIMAL(15,0),
            @SoDong INT = (SELECT COUNT(*) FROM @ChiTiet),
            @InOuterTran BIT = CASE WHEN @@TRANCOUNT > 0 THEN 1 ELSE 0 END,
            @OwnsTransaction BIT = 0,
            @SavepointCreated BIT = 0,
            @ErrorNumber INT,
            @ErrorMessage NVARCHAR(2048),
            @XactState INT,
            @RollbackOk BIT = 0;

    DECLARE @ChiTietDaGia TABLE
    (
        MaSP    CHAR(10) NULL,
        MaGoi   CHAR(10) NULL,
        SoLuong INT      NOT NULL,
        DonGia  DECIMAL(12,0) NOT NULL
    );

    BEGIN TRY
        IF @InOuterTran = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnsTransaction = 1;
        END
        ELSE
        BEGIN
            SAVE TRANSACTION sp_LapHoaDon_Savepoint;
            SET @SavepointCreated = 1;
        END

        -- TVP không rỗng
        IF @SoDong = 0
            THROW 51001, N'Danh sách chi tiết hóa đơn rỗng.', 1;

        -- GiamGia không âm
        IF @GiamGia < 0
            THROW 51002, N'GiamGia không được âm.', 1;

        -- RB22: đúng một trong MaSP/MaGoi; không cả hai, không cả hai NULL/trống
        IF EXISTS (
            SELECT 1
            FROM @ChiTiet c
            WHERE (NULLIF(LTRIM(RTRIM(c.MaSP)), '') IS NULL
                   AND NULLIF(LTRIM(RTRIM(c.MaGoi)), '') IS NULL)
               OR (NULLIF(LTRIM(RTRIM(c.MaSP)), '') IS NOT NULL
                   AND NULLIF(LTRIM(RTRIM(c.MaGoi)), '') IS NOT NULL)
        )
            THROW 51003, N'Mỗi dòng chi tiết phải có đúng một trong MaSP hoặc MaGoi (không cả hai, không cả hai NULL).', 1;

        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE SoLuong <= 0)
            THROW 51004, N'SoLuong phải lớn hơn 0.', 1;

        -- Giải quyết đơn giá từ danh mục tại thời điểm lập hóa đơn (RB20/RB22)
        INSERT INTO @ChiTietDaGia (MaSP, MaGoi, SoLuong, DonGia)
        SELECT
            CASE WHEN NULLIF(LTRIM(RTRIM(c.MaSP)), '') IS NULL THEN NULL ELSE c.MaSP END,
            CASE WHEN NULLIF(LTRIM(RTRIM(c.MaGoi)), '') IS NULL THEN NULL ELSE c.MaGoi END,
            c.SoLuong,
            CASE WHEN NULLIF(LTRIM(RTRIM(c.MaSP)), '') IS NOT NULL THEN p.GiaBan ELSE g.GiaTien END
        FROM @ChiTiet c
        LEFT JOIN dbo.SANPHAM p
               ON p.MaSP = c.MaSP
              AND NULLIF(LTRIM(RTRIM(c.MaSP)), '') IS NOT NULL
        LEFT JOIN dbo.GOIDICHVU g
               ON g.MaGoi = c.MaGoi
              AND NULLIF(LTRIM(RTRIM(c.MaGoi)), '') IS NOT NULL;

        -- Sản phẩm/gói không tồn tại trong danh mục
        IF EXISTS (SELECT 1 FROM @ChiTietDaGia d WHERE d.DonGia IS NULL)
            THROW 51005, N'Có dòng chi tiết tham chiếu sản phẩm/gói không tồn tại trong danh mục.', 1;

        -- RB12: chỉ sản phẩm/gói đang kinh doanh
        IF EXISTS (
            SELECT 1
            FROM @ChiTietDaGia d
            WHERE (d.MaSP IS NOT NULL AND NOT EXISTS (
                      SELECT 1 FROM dbo.SANPHAM p
                      WHERE p.MaSP = d.MaSP AND p.TrangThaiKD = N'Đang kinh doanh'))
               OR (d.MaGoi IS NOT NULL AND NOT EXISTS (
                      SELECT 1 FROM dbo.GOIDICHVU g
                      WHERE g.MaGoi = d.MaGoi AND g.TrangThaiKD = N'Đang kinh doanh'))
        )
            THROW 51006, N'Có dòng chi tiết tham chiếu sản phẩm/gói đang ngừng kinh doanh.', 1;

        -- RB17: hội viên, nhân viên, chi nhánh tồn tại
        IF NOT EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = @MaHV)
            THROW 51007, N'Hội viên không tồn tại.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.NHANVIEN WHERE MaNV = @MaNV)
            THROW 51008, N'Nhân viên không tồn tại.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.CHINHANH WHERE MaCN = @MaCN)
            THROW 51009, N'Chi nhánh không tồn tại.', 1;

        -- RB14 (kiểm tra sớm, không trừ kho, không đảm bảo khi thanh toán):
        -- tổng lượng theo từng sản phẩm không vượt SoLuongTon tại chi nhánh.
        IF EXISTS (
            SELECT 1
            FROM (
                SELECT d.MaSP, SUM(d.SoLuong) AS SoLuongYeuCau
                FROM @ChiTietDaGia d
                WHERE d.MaSP IS NOT NULL
                GROUP BY d.MaSP
            ) y
            LEFT JOIN dbo.TONKHO t
                   ON t.MaSP = y.MaSP
                  AND t.MaCN = @MaCN
            WHERE ISNULL(t.SoLuongTon, 0) < y.SoLuongYeuCau
        )
            THROW 51010, N'Tồn kho không đủ cho một hoặc nhiều sản phẩm tại chi nhánh (kiểm tra sớm, không phải reservation và không đảm bảo khi thanh toán).', 1;

        -- RB21: tính tổng thành tiền, kiểm tra overflow và giới hạn GiamGia
        SELECT @TongTienThanhRaw = ISNULL((
            SELECT SUM(CAST(d.SoLuong AS DECIMAL(19,0)) * d.DonGia)
            FROM @ChiTietDaGia d
        ), 0);

        IF @TongTienThanhRaw > 999999999999999
            THROW 51011, N'Tổng tiền vượt giới hạn DECIMAL(15,0) của HOADON.TongTien.', 1;

        IF @GiamGia > @TongTienThanhRaw
            THROW 51012, N'GiamGia không được vượt tổng giá trị hàng.', 1;

        SET @TongTienThanh = CAST(@TongTienThanhRaw AS DECIMAL(15,0));
        SET @TongTien = @TongTienThanh - @GiamGia;

        -- Sinh MaHD bằng sequence (không MAX+1).
        -- BIGINT được CONVERT sang NVARCHAR trước khi nối chuỗi, không ép kiểu
        -- trực tiếp trong phép nối; RIGHT(...) đảm bảo đúng 8 chữ số.
        SET @MaHDSeq = NEXT VALUE FOR dbo.Seq_MaHD;
        SET @MaHD = N'HD' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), @MaHDSeq, 0), 8);

        IF RTRIM(@MaHD) NOT LIKE N'HD[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
            THROW 51014, N'MaHD sinh ra không đúng định dạng HD + 8 chữ số.', 1;

        INSERT INTO dbo.HOADON
            (MaHD, MaHV, MaNV, MaCN, NgayLap, GiamGia, HinhThucTT, TongTien, TrangThai, DaTruKho)
        VALUES
            (@MaHD, @MaHV, @MaNV, @MaCN, SYSDATETIME(), @GiamGia, NULL, @TongTien, N'Chờ thanh toán', 0);

        INSERT INTO dbo.CHITIETBANHANG (MaHD, MaSP, MaGoi, SoLuong, DonGia)
        SELECT @MaHD, d.MaSP, d.MaGoi, d.SoLuong, d.DonGia
        FROM @ChiTietDaGia d;

        -- Đối chiếu tổng tiền sau khi ghi
        DECLARE @TongTienKiemTra DECIMAL(15,0) =
            ISNULL((
                SELECT SUM(CAST(SoLuong AS DECIMAL(19,0)) * DonGia)
                FROM dbo.CHITIETBANHANG
                WHERE MaHD = @MaHD
            ), 0) - @GiamGia;

        IF @TongTienKiemTra <> @TongTien
            THROW 51013, N'Tổng tiền sau khi ghi không khớp tính toán.', 1;

        SET XACT_ABORT ON;

        -- Chỉ COMMIT khi SP tự mở transaction; nếu được gọi trong transaction
        -- bên ngoài, để caller quyết định COMMIT/ROLLBACK.
        IF @OwnsTransaction = 1
            COMMIT TRANSACTION;

        SELECT @MaHD AS MaHD, @TongTien AS TongTien, @SoDong AS SoDong;
    END TRY
    BEGIN CATCH
        SET @ErrorNumber = ERROR_NUMBER();
        SET @ErrorMessage = ERROR_MESSAGE();
        SET @XactState = XACT_STATE();
        SET @RollbackOk = 0;

        IF @XactState = -1
        BEGIN
            -- Transaction uncommittable: không thể rollback savepoint.
            IF @OwnsTransaction = 1
            BEGIN
                BEGIN TRY
                    ROLLBACK TRANSACTION;
                    SET @RollbackOk = 1;
                END TRY
                BEGIN CATCH
                    -- Giữ lỗi ban đầu; lỗi rollback không được che lỗi gốc.
                    SET @RollbackOk = 0;
                END CATCH
            END

            IF @OwnsTransaction = 1 AND @RollbackOk = 1
            BEGIN
                IF @ErrorNumber >= 50000
                    THROW @ErrorNumber, @ErrorMessage, 1;
                ELSE
                    THROW;
                RETURN;
            END

            -- Nếu procedure thuộc transaction caller: không tự rollback caller.
            -- Nếu rollback full thất bại: báo caller kiểm tra transaction.
            SET @ErrorMessage = @ErrorMessage
                + CASE
                      WHEN @OwnsTransaction = 1
                          THEN N' (Procedure thử rollback toàn bộ transaction nhưng rollback thất bại; caller cần kiểm tra transaction.)'
                      ELSE N' (Transaction bị uncommittable: XACT_STATE = -1; caller phải ROLLBACK transaction trước khi tiếp tục.)'
                  END;

            SET @ErrorMessage = LEFT(@ErrorMessage, 2048);
            THROW 51015, @ErrorMessage, 1;
            RETURN;
        END

        ELSE IF @XactState = 1
        BEGIN
            IF @OwnsTransaction = 1
            BEGIN
                BEGIN TRY
                    ROLLBACK TRANSACTION;
                    SET @RollbackOk = 1;
                END TRY
                BEGIN CATCH
                    SET @RollbackOk = 0;
                END CATCH
            END
            ELSE IF @SavepointCreated = 1
            BEGIN
                BEGIN TRY
                    ROLLBACK TRANSACTION sp_LapHoaDon_Savepoint;
                    SET @RollbackOk = 1;
                END TRY
                BEGIN CATCH
                    -- Giữ lỗi ban đầu; lỗi rollback không được che lỗi gốc.
                    SET @RollbackOk = 0;
                END CATCH
            END
            ELSE
            BEGIN
                -- Không có savepoint: không rollback transaction caller.
                SET @ErrorMessage = LEFT(@ErrorMessage + N' (Không có savepoint của procedure; caller phải xử lý transaction.)', 2048);
                THROW 51015, @ErrorMessage, 1;
                RETURN;
            END

            IF @RollbackOk = 1
            BEGIN
                IF @ErrorNumber >= 50000
                    THROW @ErrorNumber, @ErrorMessage, 1;
                ELSE
                    THROW;
                RETURN;
            END

            SET @ErrorMessage = @ErrorMessage
                + N' (Procedure thử rollback nhưng rollback thất bại; caller cần kiểm tra transaction.)';
            SET @ErrorMessage = LEFT(@ErrorMessage, 2048);
            THROW 51015, @ErrorMessage, 1;
            RETURN;
        END

        ELSE IF @XactState = 0
        BEGIN
            -- XACT_STATE = 0: không còn transaction, không ROLLBACK.
            THROW;
        END
    END CATCH;
END;
GO