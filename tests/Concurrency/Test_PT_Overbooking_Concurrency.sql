-- =====================================================================
-- File: tests/Concurrency/Test_PT_Overbooking_Concurrency.sql
-- Mục tiêu: Test concurrency - 2 session cùng đặt lịch PT trùng lịch
-- Test Case: TC-CONC-01
-- Expected: Session A SUCCESS, Session B Error 53008 (Overlap)
-- =====================================================================
-- Thực hiện: Mở 2 cửa sổ SSMS, chạy Session A trước, sau đó Session B
-- Lưu ý: Cần fixture DKG PT 1-1 hoạt động cho HV0001, PT NV0001, CN CN001
-- =====================================================================

USE FitLifeHub;
GO

-- =====================================================================
-- SETUP (Chạy 1 lần trước test, COMMIT để persist fixture)
-- =====================================================================
-- Tạo hóa đơn PT 1-1 (GV007) cho HV0001
/*
DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV007', 1);

DECLARE @Invoice TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
    @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
    @ChiTiet = @ChiTiet, @GiamGia = 0;

DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);
DECLARE @Gia007 DECIMAL(12,0) = (SELECT GiaTien FROM dbo.GOIDICHVU WHERE MaGoi = N'GV007');
DECLARE @NgayBD DATE = CAST(SYSDATETIME() AS DATE);

DECLARE @MaDKG1 CHAR(10) = N'DG' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), NEXT VALUE FOR dbo.Seq_MaDKG, 0), 8);

INSERT INTO dbo.DANGKYGOI (MaDKG, MaHV, MaGoi, MaHD, NgayBD, NgayHetHan, SoBuoiConLai, GiaBan, TrangThai)
VALUES (@MaDKG1, N'HV0001', N'GV007', @MaHD, @NgayBD, DATEADD(MONTH, 30, @NgayBD), 10, @Gia007, N'Đang hoạt động');

-- Thanh toán để kích hoạt DKG
EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt', @SoTienNhan = NULL;
*/

-- =====================================================================
-- SESSION A (Chạy trước)
-- =====================================================================
/*
-- Copy vào cửa sổ SSMS Session A
SET NOCOUNT ON;
USE FitLifeHub;
GO

DECLARE @MaDKG CHAR(10);
SELECT TOP 1 @MaDKG = MaDKG
FROM dbo.DANGKYGOI
WHERE MaHV = N'HV0001'
  AND MaGoi IN (SELECT MaGoi FROM dbo.GOIPT)
  AND TrangThai = N'Đang hoạt động'
  AND NgayHetHan > CAST(SYSDATETIME() AS DATE);

PRINT N'[Session A] MaDKG = ' + @MaDKG;
PRINT N'[Session A] Starting at ' + CONVERT(NVARCHAR, SYSDATETIME(), 121);

DECLARE @KQ TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
INSERT INTO @KQ
EXEC dbo.sp_DatLichPT
    @MaDKG = @MaDKG,
    @MaPT = N'NV0001',
    @MaCN = N'CN001',
    @NgayGioTap = '2026-12-20T18:00:00',
    @ThoiLuongPhut = 60;

SELECT * FROM @KQ;
PRINT N'[Session A] Completed at ' + CONVERT(NVARCHAR, SYSDATETIME(), 121);
*/
GO

-- =====================================================================
-- SESSION B (Chạy sau Session A ~10ms, cùng tham số)
-- =====================================================================
/*
-- Copy vào cửa sổ SSMS Session B
SET NOCOUNT ON;
USE FitLifeHub;
GO

-- Delay nhỏ để Session A lấy lock trước
WAITFOR DELAY '00:00:00.010';

DECLARE @MaDKG CHAR(10);
SELECT TOP 1 @MaDKG = MaDKG
FROM dbo.DANGKYGOI
WHERE MaHV = N'HV0001'
  AND MaGoi IN (SELECT MaGoi FROM dbo.GOIPT)
  AND TrangThai = N'Đang hoạt động'
  AND NgayHetHan > CAST(SYSDATETIME() AS DATE);

PRINT N'[Session B] MaDKG = ' + @MaDKG;
PRINT N'[Session B] Starting at ' + CONVERT(NVARCHAR, SYSDATETIME(), 121);

BEGIN TRY
    DECLARE @KQ TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
    INSERT INTO @KQ
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG,
        @MaPT = N'NV0001',
        @MaCN = N'CN001',
        @NgayGioTap = '2026-12-20T18:00:00',
        @ThoiLuongPhut = 60;

    SELECT * FROM @KQ;
    PRINT N'[Session B] UNEXPECTED SUCCESS';
END TRY
BEGIN CATCH
    PRINT N'[Session B] Expected Error: ' + ERROR_MESSAGE();
END CATCH

PRINT N'[Session B] Completed at ' + CONVERT(NVARCHAR, SYSDATETIME(), 121);
*/
GO

-- =====================================================================
-- VERIFICATION (Chạy sau cả 2 session)
-- =====================================================================
/*
SELECT MaLH, MaDKG, MaPT, MaCN, NgayGioTap, TrangThai
FROM dbo.LICHHENPT
WHERE MaDKG = @MaDKG AND MaPT = N'NV0001' AND NgayGioTap = '2026-12-20T18:00:00';
-- Expected: 1 row, TrangThai = 'Đã đặt'
*/
GO

-- =====================================================================
-- CLEANUP (Chạy sau test)
-- =====================================================================
/*
DELETE FROM dbo.LICHHENPT WHERE MaDKG = @MaDKG AND MaPT = N'NV0001';
*/
GO