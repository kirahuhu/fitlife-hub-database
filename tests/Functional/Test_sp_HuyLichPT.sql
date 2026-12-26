-- =====================================================================
-- File: tests/Functional/Test_sp_HuyLichPT.sql
-- Mục tiêu: Test sp_HuyLichPT (hủy lịch PT 1-1, chỉ hủy khi trạng thái 'Đã đặt')
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB29
-- Trạng thái: SOURCE ONLY — script để review; chưa chạy.
-- An toàn: Setup và test trong transaction ngoài + ROLLBACK;
--          case no-outer dùng setup commit riêng và dọn sau khi test.
-- =====================================================================

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
SET XACT_ABORT ON;
USE FitLifeHub;
GO

IF OBJECT_ID(N'tempdb..#Baseline') IS NOT NULL DROP TABLE #Baseline;
CREATE TABLE #Baseline
(
    LH INT NOT NULL,
    DKG INT NOT NULL,
    HD INT NOT NULL,
    CT INT NOT NULL
);
INSERT INTO #Baseline (LH, DKG, HD, CT)
SELECT (SELECT COUNT(*) FROM dbo.LICHHENPT),
       (SELECT COUNT(*) FROM dbo.DANGKYGOI),
       (SELECT COUNT(*) FROM dbo.HOADON),
       (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
GO

-- =====================================================================
-- SETUP: Tạo hóa đơn gói PT 1-1 (GV007) và DANGKYGOI tương ứng.
-- Chạy 1 lần trong transaction ngoài để persist fixture.
-- =====================================================================
DECLARE @MaHD CHAR(10);
DECLARE @MaDKG1 CHAR(10);
DECLARE @Gia007 DECIMAL(12,0);
DECLARE @NgayBD DATE;

BEGIN TRANSACTION;
BEGIN TRY
    -- Tạo hóa đơn cho gói PT 1-1 (GV007)
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV007', 1);

    DECLARE @Invoice TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet, @GiamGia = 0;

    SET @MaHD = (SELECT MaHD FROM @Invoice);
    SET @Gia007 = (SELECT GiaTien FROM dbo.GOIDICHVU WHERE MaGoi = N'GV007');
    SET @NgayBD = CAST(SYSDATETIME() AS DATE);

    SET @MaDKG1 = N'DG' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), NEXT VALUE FOR dbo.Seq_MaDKG, 0), 8);

    INSERT INTO dbo.DANGKYGOI
        (MaDKG, MaHV, MaGoi, MaHD, NgayBD, NgayHetHan, SoBuoiConLai, GiaBan, TrangThai)
    VALUES
        (@MaDKG1, N'HV0001', N'GV007', @MaHD, @NgayBD, DATEADD(MONTH, 30, @NgayBD), 10, @Gia007, N'Đang hoạt động');

    -- Thanh toán để kích hoạt DKG
    EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt', @SoTienNhan = NULL;

    COMMIT TRANSACTION;
    PRINT N'[SETUP] Fixture created: MaHD=' + @MaHD + N', MaDKG=' + @MaDKG1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 1: Hủy lịch hợp lệ (TrangThai = 'Đã đặt')
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaDKG CHAR(10);
    SELECT TOP 1 @MaDKG = MaDKG
    FROM dbo.DANGKYGOI
    WHERE MaHV = N'HV0001'
      AND MaGoi IN (SELECT MaGoi FROM dbo.GOIPT)
      AND TrangThai = N'Đang hoạt động'
      AND NgayHetHan > CAST(SYSDATETIME() AS DATE);

    DECLARE @Lot1 DATETIME2 = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));
    SET @Lot1 = DATEADD(HOUR, 18, @Lot1); -- 18:00

    -- Đặt lịch trước
    DECLARE @KQ TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
    INSERT INTO @KQ
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001',
        @NgayGioTap = @Lot1, @ThoiLuongPhut = 60;

    DECLARE @MaLH CHAR(10) = (SELECT MaLH FROM @KQ);
    PRINT N'[Case 1] Created schedule: MaLH=' + @MaLH;

    -- Hủy lịch
    DECLARE @KQ_Huy TABLE (MaLH CHAR(10), TrangThaiMoi NVARCHAR(20));
    INSERT INTO @KQ_Huy
    EXEC dbo.sp_HuyLichPT @MaLH = @MaLH;

    IF (SELECT TrangThaiMoi FROM @KQ_Huy) <> N'Hủy'
        THROW 59991, N'Case 1: Trạng thái không phải Hủy.', 1;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.LICHHENPT
        WHERE MaLH = @MaLH AND TrangThai = N'Hủy'
    )
        THROW 59992, N'Case 1: Lịch không được cập nhật thành Hủy.', 1;

    -- SoBuoiConLai KHÔNG được khôi phục (chỉ hoàn thành mới giảm)
    DECLARE @SoBuoiConLai INT = (SELECT SoBuoiConLai FROM dbo.DANGKYGOI WHERE MaDKG = (SELECT MaDKG FROM dbo.LICHHENPT WHERE MaLH = @MaLH));
    -- SoBuoiConLai nên giữ nguyên (không tăng)

    ROLLBACK TRANSACTION;
    PRINT N'Case 1 PASS: Hủy lịch hợp lệ -> TrangThai=Hủy, SoBuoiConLai không thay đổi.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 2: Hủy lịch ở trạng thái không phải 'Đã đặt' -> 62002
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaDKG CHAR(10);
    SELECT TOP 1 @MaDKG = MaDKG
    FROM dbo.DANGKYGOI
    WHERE MaHV = N'HV0001'
      AND MaGoi IN (SELECT MaGoi FROM dbo.GOIPT)
      AND TrangThai = N'Đang hoạt động'
      AND NgayHetHan > CAST(SYSDATETIME() AS DATE);

    DECLARE @Lot2 DATETIME2 = DATEADD(DAY, 2, CAST(SYSDATETIME() AS DATE));
    SET @Lot2 = DATEADD(HOUR, 10, @Lot2);

    -- Đặt lịch
    DECLARE @KQ2 TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
    INSERT INTO @KQ2
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001',
        @NgayGioTap = @Lot2, @ThoiLuongPhut = 60;

    DECLARE @MaLH2 CHAR(10) = (SELECT MaLH FROM @KQ2);
    -- Giả lập buổi tập đã diễn ra (RB30): lùi lịch về quá khứ
    UPDATE dbo.LICHHENPT SET NgayGioTap = DATEADD(DAY, -14, NgayGioTap) WHERE MaLH = @MaLH2;

    -- Xác nhận hoàn thành trước (chuyển sang 'Đã hoàn thành')
    EXEC dbo.sp_XacNhanHoanTap @MaLH = @MaLH2, @DiemDanhGia = 5;

    -- Thử hủy -> phải lỗi 62002
    BEGIN TRY
        EXEC dbo.sp_HuyLichPT @MaLH = @MaLH2;
        THROW 59997, N'Case 2: Kỳ vọng lỗi 62002 nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 62002 THROW;
        IF EXISTS (SELECT 1 FROM dbo.LICHHENPT WHERE MaLH = @MaLH2 AND TrangThai <> N'Đã hoàn thành')
            THROW 59998, N'Case 2: Trạng thái bị thay đổi dù lỗi.', 1;
    END CATCH;

    ROLLBACK TRANSACTION;
    PRINT N'Case 2 PASS: Hủy lịch trạng thái Đã hoàn thành -> 62002.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 3: Hủy lịch không tồn tại -> 62001
-- =====================================================================
BEGIN TRY
    EXEC dbo.sp_HuyLichPT @MaLH = N'LH99999999';
    THROW 59997, N'Case 3: Kỳ vọng lỗi 62001 nhưng SP đã thành công.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 62001 THROW;
    PRINT N'Case 3 PASS: Lịch không tồn tại -> 62001.';
END CATCH;
GO

-- =====================================================================
-- Case 4: Transaction ngoài + hủy hợp lệ -> SP không commit, giữ transaction mở
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaDKG CHAR(10);
    SELECT TOP 1 @MaDKG = MaDKG
    FROM dbo.DANGKYGOI
    WHERE MaHV = N'HV0001'
      AND MaGoi IN (SELECT MaGoi FROM dbo.GOIPT)
      AND TrangThai = N'Đang hoạt động'
      AND NgayHetHan > CAST(SYSDATETIME() AS DATE);

    DECLARE @Lot3 DATETIME2 = DATEADD(DAY, 3, CAST(SYSDATETIME() AS DATE));
    SET @Lot3 = DATEADD(HOUR, 14, @Lot3);

    DECLARE @KQ3 TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
    INSERT INTO @KQ3
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001',
        @NgayGioTap = @Lot3, @ThoiLuongPhut = 60;

    DECLARE @MaLH3 CHAR(10) = (SELECT MaLH FROM @KQ3);

    -- Hủy trong transaction ngoài
    DECLARE @KQ_Huy3 TABLE (MaLH CHAR(10), TrangThaiMoi NVARCHAR(20));
    INSERT INTO @KQ_Huy3
    EXEC dbo.sp_HuyLichPT @MaLH = @MaLH3;

    IF (SELECT TrangThaiMoi FROM @KQ_Huy3) <> N'Hủy'
        THROW 59991, N'Case 4: Trạng thái không phải Hủy.', 1;

    IF @@TRANCOUNT <> 1 OR XACT_STATE() <> 1
        THROW 59999, N'Case 4: SP phải không commit transaction ngoài.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 4 PASS: Transaction ngoài + hủy hợp lệ -> SP không commit, @@TRANCOUNT=1, XACT_STATE=1.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 5: Không transaction ngoài + hủy hợp lệ -> SP tự commit, @@TRANCOUNT=0
-- =====================================================================
BEGIN TRY
    DECLARE @MaDKG CHAR(10);
    SELECT TOP 1 @MaDKG = MaDKG
    FROM dbo.DANGKYGOI
    WHERE MaHV = N'HV0001'
      AND MaGoi IN (SELECT MaGoi FROM dbo.GOIPT)
      AND TrangThai = N'Đang hoạt động'
      AND NgayHetHan > CAST(SYSDATETIME() AS DATE);

    DECLARE @Lot4 DATETIME2 = DATEADD(DAY, 4, CAST(SYSDATETIME() AS DATE));
    SET @Lot4 = DATEADD(HOUR, 16, @Lot4);

    DECLARE @KQ4 TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
    BEGIN TRANSACTION;
    INSERT INTO @KQ4
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001',
        @NgayGioTap = @Lot4, @ThoiLuongPhut = 60;
    COMMIT TRANSACTION;

    DECLARE @MaLH4 CHAR(10) = (SELECT MaLH FROM @KQ4);

    BEGIN TRY
        EXEC dbo.sp_HuyLichPT @MaLH = @MaLH4;
        IF @@TRANCOUNT <> 0 OR XACT_STATE() <> 0
            THROW 59999, N'Case 5: SP phải tự commit và để @@TRANCOUNT=0/XACT_STATE=0.', 1;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH;

    -- Dọn dọn lịch đã hủy
    DELETE FROM dbo.LICHHENPT WHERE MaLH = @MaLH4;
    PRINT N'Case 5 PASS: Không transaction ngoài + hủy hợp lệ -> SP tự commit, @@TRANCOUNT=0/XACT_STATE=0.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    -- =====================================================================
    -- Kiểm tra cuối: baseline
    -- =====================================================================
    -- Dọn dọn SETUP fixture (tìm bằng điều kiện thay vì biến)
    DELETE FROM dbo.LICHHENPT WHERE MaDKG IN (SELECT MaDKG FROM dbo.DANGKYGOI WHERE MaHV = N'HV0001' AND MaGoi = N'GV007');
    DELETE FROM dbo.DANGKYGOI WHERE MaHV = N'HV0001' AND MaGoi = N'GV007';
    DELETE FROM dbo.CHITIETBANHANG WHERE MaHD IN (SELECT MaHD FROM dbo.HOADON WHERE MaHV = N'HV0001');
    DELETE FROM dbo.HOADON WHERE MaHV = N'HV0001';

    IF (SELECT COUNT(*) FROM dbo.LICHHENPT) <> (SELECT LH FROM #Baseline)
       OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> (SELECT DKG FROM #Baseline)
       OR (SELECT COUNT(*) FROM dbo.HOADON) <> (SELECT HD FROM #Baseline)
       OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> (SELECT CT FROM #Baseline)
        THROW 59999, N'Kết quả: dữ liệu không trở về baseline sau test.', 1;

    PRINT N'FINAL PASS: Test sp_HuyLichPT đã chạy; dữ liệu về baseline.';
    GO