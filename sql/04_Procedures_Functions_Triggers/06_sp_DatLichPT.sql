-- =====================================================================
-- File: 06_sp_DatLichPT.sql
-- Mục tiêu: Đặt lịch PT 1-1, kiểm tra gói/PT/chi nhánh/giờ/chồng lấn,
--          bảo vệ concurrency bằng sp_getapplock theo MaPT.
-- Database: FitLifeHub (SQL Server 2022)
-- Giả định: LICHHENPT chưa có cột thời lượng/kết thúc, nên SP nhận
--          @ThoiLuongPhut (mặc định 60) để tính khoảng chồng lấn.
--          Đây là giả định cấu hình, cần nhóm xác nhận thời lượng chuẩn.
-- Trạng thái: ĐÃ DEPLOY. Sửa 2026-12-17: bổ sung RB26 (chi nhánh Đang hoạt động,
--   buổi tập kết thúc trước GioDong) và RB27 (PT có CONGTAC tại chi nhánh vào ngày tập).
-- =====================================================================
-- Input:
--   @MaDKG CHAR(10), @MaPT CHAR(10), @MaCN CHAR(5),
--   @NgayGioTap DATETIME2, @ThoiLuongPhut INT = 60
-- Output: result set (MaLH, MaDKG, MaPT, MaCN, NgayGioTap, TrangThai)
-- Lỗi: 53001 DKG không tồn tại; 53002 DKG không hợp lệ/hết hạn;
--       53003 gói không phải PT 1-1; 53004 không còn buổi;
--       53005 PT không tồn tại; 53006 chi nhánh không tồn tại;
--       53007 ngoài giờ chi nhánh; 53008 chồng lấn lịch;
--       53009 không lấy được khóa PT; 53010 lỗi bọc transaction;
--       53011 chi nhánh không hoạt động; 53012 PT không công tác tại CN (RB27).
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DatLichPT
    @MaDKG CHAR(10),
    @MaPT CHAR(10),
    @MaCN CHAR(5),
    @NgayGioTap DATETIME2,
    @ThoiLuongPhut INT = 60
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT OFF;

    DECLARE @InOuterTran BIT = CASE WHEN @@TRANCOUNT > 0 THEN 1 ELSE 0 END,
            @OwnsTransaction BIT = 0,
            @SavepointCreated BIT = 0,
            @RollbackOk BIT = 0,
            @ErrorNumber INT,
            @ErrorMessage NVARCHAR(2048),
            @XactState INT,
            @LockResult INT,
            @LockResource NVARCHAR(255),
            @MaHV CHAR(10),
            @TrangThaiDKG NVARCHAR(20),
            @NgayBD DATE,
            @NgayHetHan DATE,
            @SoBuoiConLai INT,
            @LoaiGoi NVARCHAR(20),
            @GioMo TIME,
            @GioDong TIME,
            @TrangThaiCN NVARCHAR(20),
            @EndTap DATETIME2 = DATEADD(MINUTE, @ThoiLuongPhut, @NgayGioTap);

    BEGIN TRY
        IF @InOuterTran = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnsTransaction = 1;
        END
        ELSE
        BEGIN
            SAVE TRANSACTION sp_DatLichPT_Savepoint;
            SET @SavepointCreated = 1;
        END

        -- Khóa theo PT để hai đặt lịch cùng PT không cùng nhau thông qua kiểm tra.
        SET @LockResource = N'PT_' + @MaPT;

        EXEC @LockResult = sp_getapplock
            @Resource = @LockResource,
            @LockMode = 'Exclusive',
            @LockOwner = 'Transaction',
            @LockTimeout = 5000;
        IF @LockResult < 0
            THROW 53009, N'Không lấy được khóa cho PT (timeout hoặc deadlock).', 1;

        SELECT @MaHV = k.MaHV,
               @TrangThaiDKG = k.TrangThai,
               @NgayBD = k.NgayBD,
               @NgayHetHan = k.NgayHetHan,
               @SoBuoiConLai = k.SoBuoiConLai,
               @LoaiGoi = p.LoaiGoi
        FROM dbo.DANGKYGOI k
        JOIN dbo.GOIDICHVU p ON p.MaGoi = k.MaGoi
        WHERE k.MaDKG = @MaDKG;

        IF @@ROWCOUNT = 0
            THROW 53001, N'Dang ky goi (MaDKG) không tồn tại.', 1;

        IF @TrangThaiDKG <> N'Đang hoạt động'
           OR @NgayBD > CAST(@NgayGioTap AS DATE)
           OR @NgayHetHan < CAST(@NgayGioTap AS DATE)  -- RB26: NgayBD <= ngày tập <= NgayHetHan
            THROW 53002, N'Dang ky goi khong hop le hoac da het han tai thoi diem dat lich.', 1;

        IF @LoaiGoi <> N'PT 1-1'
            THROW 53003, N'Goi dich vu khong phai PT 1-1.', 1;

        IF @SoBuoiConLai IS NULL OR @SoBuoiConLai <= 0
            THROW 53004, N'Hang phai PT 1-1 khong con buoi dat lich.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.HLV WHERE MaNV = @MaPT)
            THROW 53005, N'NV huấn luyện (MaPT) không tồn tại.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.CHINHANH WHERE MaCN = @MaCN)
            THROW 53006, N'Chi nhánh (MaCN) không tồn tại.', 1;

        SELECT @GioMo = GioMo, @GioDong = GioDong, @TrangThaiCN = TrangThai
        FROM dbo.CHINHANH
        WHERE MaCN = @MaCN;

        -- RB26: chi nhánh phải đang hoạt động.
        IF @TrangThaiCN <> N'Đang hoạt động'
            THROW 53011, N'Chi nhánh không ở trạng thái Đang hoạt động.', 1;

        -- RB26: giờ tập nằm trong khung GioMo – GioDong (cả giờ bắt đầu và giờ kết thúc buổi).
        IF CAST(@NgayGioTap AS TIME) < @GioMo
           OR CAST(@NgayGioTap AS TIME) > @GioDong
           OR CAST(@EndTap AS DATE) <> CAST(@NgayGioTap AS DATE)
           OR CAST(@EndTap AS TIME) > @GioDong
            THROW 53007, N'Thoi diem dat lich ngoai gio hoat dong cua chi nhanh.', 1;

        -- RB27: tại ngày tập, PT phải có dòng CONGTAC ở đúng chi nhánh của lịch hẹn
        --       (NgayBD <= ngày tập và (NgayKT IS NULL hoặc ngày tập <= NgayKT)).
        IF NOT EXISTS (
            SELECT 1
            FROM dbo.CONGTAC ct
            WHERE ct.MaNV = @MaPT
              AND ct.MaCN = @MaCN
              AND ct.NgayBD <= CAST(@NgayGioTap AS DATE)
              AND (ct.NgayKT IS NULL OR CAST(@NgayGioTap AS DATE) <= ct.NgayKT)
        )
            THROW 53012, N'PT không công tác tại chi nhánh này vào ngày tập (RB27).', 1;

        IF EXISTS (
            SELECT 1
            FROM dbo.LICHHENPT l
            WHERE l.MaPT = @MaPT
              AND l.TrangThai = N'Đã đặt'
              AND l.NgayGioTap < @EndTap
              AND @NgayGioTap < DATEADD(MINUTE, @ThoiLuongPhut, l.NgayGioTap)
        )
            THROW 53008, N'Lich PT bi chong lan voi lich da dat.', 1;

        INSERT INTO dbo.LICHHENPT (MaLH, MaDKG, MaPT, MaCN, NgayGioTap, TrangThai, DiemDanhGia)
        SELECT
            N'LH' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), NEXT VALUE FOR dbo.Seq_MaLH, 0), 8),
            @MaDKG, @MaPT, @MaCN, @NgayGioTap, N'Đã đặt', NULL;

        IF @OwnsTransaction = 1
        BEGIN
            SET XACT_ABORT ON;
            COMMIT TRANSACTION;
        END

        SELECT
            (SELECT MAX(MaLH) FROM dbo.LICHHENPT
             WHERE MaDKG = @MaDKG AND MaPT = @MaPT AND NgayGioTap = @NgayGioTap) AS MaLH,
            @MaDKG AS MaDKG,
            @MaPT AS MaPT,
            @MaCN AS MaCN,
            @NgayGioTap AS NgayGioTap,
            N'Đã đặt' AS TrangThai;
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
            THROW 53010, @ErrorMessage, 1;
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
                    ROLLBACK TRANSACTION sp_DatLichPT_Savepoint;
                    SET @RollbackOk = 1;
                END TRY
                BEGIN CATCH
                    SET @RollbackOk = 0;
                END CATCH
            END
            ELSE
            BEGIN
                SET @ErrorMessage = LEFT(@ErrorMessage + N' (Không có savepoint của procedure; caller phải xử lý transaction.)', 2048);
                THROW 53010, @ErrorMessage, 1;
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
            THROW 53010, @ErrorMessage, 1;
            RETURN;
        END

        ELSE IF @XactState = 0
        BEGIN
            THROW;
        END
    END CATCH;
END;
GO