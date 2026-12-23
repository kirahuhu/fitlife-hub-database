-- =====================================================================
-- File: 05_sp_ThanhToanHoaDon.sql
-- Mục tiêu: Xác nhận thanh toán hóa đơn Chờ thanh toán, trừ kho đúng một lần,
--          kích hoạt gói dịch vụ (tạo DANGKYGOI), cập nhật Loyalty/chi tiêu.
-- Database: FitLifeHub (SQL Server 2022)
-- Phạm vi: Chỉ thanh toán/lưu trữ chính. Không tự đổi trạng thái khi đã hủy.
--          RB06: cộng ChiTieuNam và xét lại HangTV ngay khi thanh toán (chỉ 1 dòng
--          HOIVIEN, không quét lại hóa đơn cũ).
-- Trạng thái: ĐÃ DEPLOY (xem reports/Final_Report/Bugfix_Report.md).
-- Sửa 2026-12-17: NgayHetHan = NgayBD + ThoiHan NGÀY (trước đây cộng nhầm THÁNG);
--                 bổ sung RB24 (nối tiếp gói cùng loại còn hạn).
-- Sửa 2026-12-19: BỎ cập nhật HangTV (chờ nhóm xác nhận ngưỡng chính thức).
-- Sửa 2026-12-23: nhóm đã chốt ngưỡng (D1) và kỳ 12 tháng trượt (D1b):
--                 cập nhật HangTV ngay theo dbo.fn_GetHangTVByChiTieu; hóa đơn
--                 có NgayLap ngoài 12 tháng gần nhất không cộng vào ChiTieuNam
--                 (job sp_XetHangTheoKy lo phần hóa đơn rơi khỏi kỳ).
-- =====================================================================
-- Input:
--   @MaHD CHAR(10), @HinhThucTT NVARCHAR(20), @SoTienNhan DECIMAL(15,0) = NULL
-- Output: result set (MaHD, TrangThai, TongTien, SoDiem, SoGoi, SoStock)
-- Lỗi: 52001 HD không tồn tại; 52002 trạng thái không chờ thanh toán;
--       52003 hình thức TT không hợp lệ; 52004 số tiền không khớp;
--       52005 DaTruKho không nhất quán; 52006 tồn kho không đủ;
--       52007 cập nhật thất bại; 52010 lỗi bọc hướng dẫn transaction.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_ThanhToanHoaDon
    @MaHD CHAR(10),
    @HinhThucTT NVARCHAR(20),
    @SoTienNhan DECIMAL(15,0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- XACT_ABORT OFF để THROW kiểm soát không làm doomed transaction;
    -- CATCH tự rollback theo XACT_STATE. Khôi phục ON trước COMMIT khi SP sở hữu.
    SET XACT_ABORT OFF;

    DECLARE @InOuterTran BIT = CASE WHEN @@TRANCOUNT > 0 THEN 1 ELSE 0 END,
            @OwnsTransaction BIT = 0,
            @SavepointCreated BIT = 0,
            @RollbackOk BIT = 0,
            @ErrorNumber INT,
            @ErrorMessage NVARCHAR(2048),
            @XactState INT,
            @TongTien DECIMAL(15,0),
            @TrangThai NVARCHAR(20),
            @MaHV CHAR(10),
            @MaCN CHAR(5),
            @NgayLap DATETIME2,
            @DaTruKho BIT,
            @SoDiem INT,
            @SoGoi INT = 0,
            @SoStock INT = 0,
            @NgayBD DATE = CAST(SYSDATETIME() AS DATE);

    BEGIN TRY
        IF @InOuterTran = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnsTransaction = 1;
        END
        ELSE
        BEGIN
            SAVE TRANSACTION sp_ThanhToan_Savepoint;
            SET @SavepointCreated = 1;
        END

        SELECT @TongTien = TongTien,
               @TrangThai = TrangThai,
               @MaHV = MaHV,
               @MaCN = MaCN,
               @NgayLap = NgayLap,
               @DaTruKho = DaTruKho
        FROM dbo.HOADON WITH (UPDLOCK, ROWLOCK)  -- serialize thanh toán cùng HĐ: session sau chờ rồi early return
        WHERE MaHD = @MaHD;

        IF @@ROWCOUNT = 0
            THROW 52001, N'Hóa đơn không tồn tại.', 1;

        -- Idempotent: đã thanh toán -> không trừ kho/kích hoạt/cộng điểm lại.
        IF @TrangThai = N'Đã thanh toán'
        BEGIN
            SELECT @MaHD AS MaHD,
                   @TrangThai AS TrangThai,
                   @TongTien AS TongTien,
                   0 AS SoDiem,
                   0 AS SoGoi,
                   0 AS SoStock;
            IF @OwnsTransaction = 1
            BEGIN
                SET XACT_ABORT ON;
                COMMIT TRANSACTION;
            END
            RETURN;
        END

        IF @TrangThai <> N'Chờ thanh toán'
            THROW 52002, N'Hóa đơn không ở trạng thái Chờ thanh toán (có thể đã hủy).', 1;

        IF @HinhThucTT NOT IN (N'Tiền mặt', N'VNPay', N'Thẻ')
            THROW 52003, N'Hình thức thanh toán không hợp lệ.', 1;

        IF @SoTienNhan IS NOT NULL AND @SoTienNhan <> @TongTien
            THROW 52004, N'Số tiền nhận không khớp TongTien.', 1;

        IF @DaTruKho = 1
            THROW 52005, N'Hóa đơn đã đánh dấu trừ kho nhưng chưa thanh toán; cần kiểm tra dữ liệu.', 1;

        -- Kiểm tra tồn kho theo từng sản phẩm (cộng dồn nếu có nhiều dòng).
        IF EXISTS (
            SELECT 1
            FROM (
                SELECT d.MaSP, SUM(d.SoLuong) AS SoLuongYeuCau
                FROM dbo.CHITIETBANHANG d
                WHERE d.MaHD = @MaHD AND d.MaSP IS NOT NULL
                GROUP BY d.MaSP
            ) y
            LEFT JOIN dbo.TONKHO t WITH (UPDLOCK, ROWLOCK)  -- giữ khóa dòng tồn kho đến hết transaction (chống stock race)
                   ON t.MaCN = @MaCN AND t.MaSP = y.MaSP
            WHERE ISNULL(t.SoLuongTon, 0) < y.SoLuongYeuCau
        )
            THROW 52006, N'Tồn kho không đủ cho một hoặc nhiều sản phẩm khi thanh toán.', 1;

        -- Trừ kho theo sản phẩm (đã kiểm tra đủ). Chỉ chạy khi DaTruKho = 0.
        IF @DaTruKho = 0
        BEGIN
            UPDATE t
            SET t.SoLuongTon = t.SoLuongTon - x.SoLuongYeuCau
            FROM dbo.TONKHO t
            JOIN (
                SELECT d.MaSP, SUM(d.SoLuong) AS SoLuongYeuCau
                FROM dbo.CHITIETBANHANG d
                WHERE d.MaHD = @MaHD AND d.MaSP IS NOT NULL
                GROUP BY d.MaSP
            ) x ON x.MaSP = t.MaSP AND t.MaCN = @MaCN;

            SET @SoStock = (
                SELECT COUNT(*)
                FROM (
                    SELECT d.MaSP
                    FROM dbo.CHITIETBANHANG d
                    WHERE d.MaHD = @MaHD AND d.MaSP IS NOT NULL
                    GROUP BY d.MaSP
                ) p
            );
        END

        -- Kích hoạt gói: một DANGKYGOI cho mỗi MaGoi trong hóa đơn, nếu chưa có.
        -- FIX: GOIDICHVU.ThoiHan tính theo NGÀY (ThietKeMucLogic: "Thời hạn sử dụng (ngày)",
        --      seed 30/90/180/365) -> DATEADD(DAY, ...), không phải MONTH.
        -- RB24: nếu HV đang có gói cùng LoaiGoi còn hiệu lực thì gói mới bắt đầu
        --       sau ngày hết hạn của gói trước (NgayBD mới = NgayHetHan cũ + 1 ngày).
        INSERT INTO dbo.DANGKYGOI
            (MaDKG, MaHV, MaGoi, MaHD, NgayBD, NgayHetHan, SoBuoiConLai, GiaBan, TrangThai)
        SELECT
            N'DG' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), NEXT VALUE FOR dbo.Seq_MaDKG, 0), 8),
            @MaHV,
            d.MaGoi,
            @MaHD,
            s.NgayBDMoi,
            DATEADD(DAY, p.ThoiHan, s.NgayBDMoi),
            CASE WHEN p.LoaiGoi = N'PT 1-1' THEN ip.SoBuoiPT ELSE NULL END,
            d.DonGia,
            N'Đang hoạt động'
        FROM (
            SELECT d.MaGoi, MAX(d.DonGia) AS DonGia
            FROM dbo.CHITIETBANHANG d
            WHERE d.MaHD = @MaHD AND d.MaGoi IS NOT NULL
            GROUP BY d.MaGoi
        ) d
        JOIN dbo.GOIDICHVU p ON p.MaGoi = d.MaGoi
        LEFT JOIN dbo.GOIPT ip ON ip.MaGoi = d.MaGoi
        OUTER APPLY (
            SELECT MAX(k2.NgayHetHan) AS MaxHetHan
            FROM dbo.DANGKYGOI k2
            JOIN dbo.GOIDICHVU p2 ON p2.MaGoi = k2.MaGoi
            WHERE k2.MaHV = @MaHV
              AND p2.LoaiGoi = p.LoaiGoi
              AND k2.TrangThai = N'Đang hoạt động'
              AND k2.NgayHetHan >= @NgayBD
        ) prev
        CROSS APPLY (
            SELECT CASE WHEN prev.MaxHetHan IS NULL THEN @NgayBD
                        ELSE DATEADD(DAY, 1, prev.MaxHetHan) END AS NgayBDMoi
        ) s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.DANGKYGOI k
            WHERE k.MaHD = @MaHD AND k.MaGoi = d.MaGoi
        );

        SET @SoGoi = @@ROWCOUNT;

        -- Chốt trạng thái thanh toán và cờ đã trừ kho.
        UPDATE dbo.HOADON
        SET HinhThucTT = @HinhThucTT,
            TrangThai = N'Đã thanh toán',
            DaTruKho = 1
        WHERE MaHD = @MaHD
          AND TrangThai = N'Chờ thanh toán';

        IF @@ROWCOUNT = 0
            THROW 52007, N'Cập nhật hóa đơn thất bại (trạng thái đã thay đổi).', 1;

        -- RB05 Loyalty: 1 điểm / 100.000 VNĐ (làm tròn xuống), điểm không reset.
        -- RB06: cộng dồn ChiTieuNam rồi xét lại HangTV ngay trên 1 dòng HOIVIEN.
        --       Hóa đơn lập trước kỳ 12 tháng thì không tính vào chi tiêu kỳ này.
        SET @SoDiem = CAST(@TongTien / 100000 AS INT);
        DECLARE @ChiTieuCong DECIMAL(15,0) =
            CASE WHEN @NgayLap >= CAST(DATEADD(MONTH, -12, CAST(SYSDATETIME() AS DATE)) AS DATETIME2)
                 THEN @TongTien ELSE 0 END;

        UPDATE hv
        SET hv.DiemLoyalty = hv.DiemLoyalty + @SoDiem,
            hv.ChiTieuNam = hv.ChiTieuNam + @ChiTieuCong,
            hv.HangTV = ISNULL(h.HangTV, hv.HangTV)
        FROM dbo.HOIVIEN hv
        OUTER APPLY dbo.fn_GetHangTVByChiTieu(hv.ChiTieuNam + @ChiTieuCong) AS h
        WHERE hv.MaHV = @MaHV;

        IF @OwnsTransaction = 1
        BEGIN
            SET XACT_ABORT ON;
            COMMIT TRANSACTION;
        END

        SELECT @MaHD AS MaHD,
               N'Đã thanh toán' AS TrangThai,
               @TongTien AS TongTien,
               @SoDiem AS SoDiem,
               @SoGoi AS SoGoi,
               @SoStock AS SoStock;
    END TRY
    BEGIN CATCH
        SET @ErrorNumber = ERROR_NUMBER();
        SET @ErrorMessage = ERROR_MESSAGE();
        SET @XactState = XACT_STATE();
        SET @RollbackOk = 0;

        IF @XactState = -1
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

            IF @OwnsTransaction = 1 AND @RollbackOk = 1
            BEGIN
                IF @ErrorNumber >= 50000
                    THROW @ErrorNumber, @ErrorMessage, 1;
                ELSE
                    THROW;
                RETURN;
            END

            SET @ErrorMessage = @ErrorMessage
                + CASE
                      WHEN @OwnsTransaction = 1
                          THEN N' (Procedure thử rollback toàn bộ transaction nhưng rollback thất bại; caller cần kiểm tra transaction.)'
                      ELSE N' (Transaction bị uncommittable: XACT_STATE = -1; caller phải ROLLBACK transaction trước khi tiếp tục.)'
                  END;

            SET @ErrorMessage = LEFT(@ErrorMessage, 2048);
            THROW 52010, @ErrorMessage, 1;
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
                    ROLLBACK TRANSACTION sp_ThanhToan_Savepoint;
                    SET @RollbackOk = 1;
                END TRY
                BEGIN CATCH
                    SET @RollbackOk = 0;
                END CATCH
            END
            ELSE
            BEGIN
                SET @ErrorMessage = LEFT(@ErrorMessage + N' (Không có savepoint của procedure; caller phải xử lý transaction.)', 2048);
                THROW 52010, @ErrorMessage, 1;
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
            THROW 52010, @ErrorMessage, 1;
            RETURN;
        END

        ELSE IF @XactState = 0
        BEGIN
            THROW;
        END
    END CATCH;
END;
GO