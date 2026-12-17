-- =====================================================================
-- File: tests/Concurrency/Test_Stock_Concurrency.sql
-- Mục tiêu: Test concurrency - 2 session cùng thanh toán HD có SP tồn kho hạn chế
-- Test Case: TC-CONC-03
-- Expected: Session A SUCCESS (stock=0), Session B Error 52006 (Stock not enough)
-- =====================================================================
-- Fixture: HD 'Chờ thanh toán' có SP001 x5, tồn kho CN001/SP001 = 5
-- =====================================================================

USE FitLifeHub;
GO

-- =====================================================================
-- SETUP (Chạy 1 lần trước test)
-- =====================================================================
/*
-- Tạo HD có SP001 x5
DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 5);

DECLARE @Invoice TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
    @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
    @ChiTiet = @ChiTiet, @GiamGia = 0;

DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);
PRINT N'Setup MaHD = ' + @MaHD;

-- Set tồn kho = 5 (đủ đúng 1 HD)
UPDATE dbo.TONKHO SET SoLuongTon = 5 WHERE MaCN = N'CN001' AND MaSP = N'SP001';
SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001';
-- Expected: 5
*/
GO

-- =====================================================================
-- SESSION A (Chạy trước)
-- =====================================================================
/*
SET NOCOUNT ON;
USE FitLifeHub;
GO

DECLARE @MaHD CHAR(10) = N'HD00000001'; -- Thay bằng MaHD từ setup

PRINT N'[Session A] Starting at ' + CONVERT(NVARCHAR, SYSDATETIME(), 121);

BEGIN TRY
    EXEC dbo.sp_ThanhToanHoaDon
        @MaHD = @MaHD,
        @HinhThucTT = N'Tiền mặt',
        @SoTienNhan = NULL;
    PRINT N'[Session A] SUCCESS (Stock should be 0)';
END TRY
BEGIN CATCH
    PRINT N'[Session A] Error: ' + ERROR_MESSAGE();
END CATCH

PRINT N'[Session A] Completed at ' + CONVERT(NVARCHAR, SYSDATETIME(), 121);
*/
GO

-- =====================================================================
-- SESSION B (Chạy sau Session A ~5ms)
-- =====================================================================
/*
SET NOCOUNT ON;
USE FitLifeHub;
GO

DECLARE @MaHD CHAR(10) = N'HD00000001'; -- Cùng MaHD

WAITFOR DELAY '00:00:00.005';

PRINT N'[Session B] Starting at ' + CONVERT(NVARCHAR, SYSDATETIME(), 121);

BEGIN TRY
    EXEC dbo.sp_ThanhToanHoaDon
        @MaHD = @MaHD,
        @HinhThucTT = N'Tiền mặt',
        @SoTienNhan = NULL;
    PRINT N'[Session B] UNEXPECTED SUCCESS';
END TRY
BEGIN CATCH
    PRINT N'[Session B] Expected Error: ' + ERROR_MESSAGE();
END CATCH

PRINT N'[Session B] Completed at ' + CONVERT(NVARCHAR, SYSDATETIME(), 121);
*/
GO

-- =====================================================================
-- VERIFICATION
-- =====================================================================
/*
-- 1. Tồn kho cuối = 0
SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001';
-- Expected: 0

-- 2. Chỉ 1 lần trừ kho (kiểm tra DaTruKho)
SELECT DaTruKho FROM dbo.HOADON WHERE MaHD = @MaHD;
-- Expected: 1

-- 3. Không có deadlock (error 1205)
-- Check SQL Server logs if any deadlock
*/
GO

-- =====================================================================
-- CLEANUP
-- =====================================================================
/*
DELETE FROM dbo.CHITIETBANHANG WHERE MaHD = @MaHD;
DELETE FROM dbo.HOADON WHERE MaHD = @MaHD;
UPDATE dbo.TONKHO SET SoLuongTon = 10 WHERE MaCN = N'CN001' AND MaSP = N'SP001';
*/
GO