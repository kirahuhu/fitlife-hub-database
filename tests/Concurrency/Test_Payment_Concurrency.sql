-- =====================================================================
-- File: tests/Concurrency/Test_Payment_Concurrency.sql
-- Mục tiêu: Test concurrency - 2 session cùng thanh toán 1 hóa đơn
-- Test Case: TC-CONC-02
-- Expected: Session A SUCCESS, Session B Early Return (Idempotent)
--           Stock chỉ trừ 1 lần, Loyalty chỉ cộng 1 lần
-- =====================================================================
-- Thực hiện: Mở 2 cửa sổ SSMS, chạy Session A trước, sau đó Session B
-- Fixture: HD 'Chờ thanh toán' có SP001 x1, tồn kho CN001/SP001 = 10
-- =====================================================================

USE FitLifeHub;
GO

-- =====================================================================
-- SETUP (Chạy 1 lần trước test)
-- =====================================================================
/*
-- Tạo HD chỉ có SP001 x1
DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 1);

DECLARE @Invoice TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
    @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
    @ChiTiet = @ChiTiet, @GiamGia = 0;

DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);
PRINT N'Setup MaHD = ' + @MaHD;

-- Kiểm tra tồn kho trước
SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001';
-- Expected: 10 (seed data)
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
    PRINT N'[Session A] SUCCESS';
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

-- Delay nhỏ
WAITFOR DELAY '00:00:00.005';

PRINT N'[Session B] Starting at ' + CONVERT(NVARCHAR, SYSDATETIME(), 121);

BEGIN TRY
    EXEC dbo.sp_ThanhToanHoaDon
        @MaHD = @MaHD,
        @HinhThucTT = N'Tiền mặt',
        @SoTienNhan = NULL;
    PRINT N'[Session B] SUCCESS (Early return expected)';
END TRY
BEGIN CATCH
    PRINT N'[Session B] Error: ' + ERROR_MESSAGE();
END CATCH

PRINT N'[Session B] Completed at ' + CONVERT(NVARCHAR, SYSDATETIME(), 121);
*/
GO

-- =====================================================================
-- VERIFICATION (Chạy sau cả 2 session)
-- =====================================================================
/*
-- 1. Kiểm tra tồn kho chỉ trừ 1 lần (10 -> 9)
SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001';
-- Expected: 9

-- 2. Kiểm tra DKG chỉ tạo 1 lần
SELECT COUNT(*) FROM dbo.DANGKYGOI WHERE MaHD = @MaHD;
-- Expected: 0 (HD chỉ có SP, không có gói)

-- 3. Kiểm tra Loyalty chỉ cộng 1 lần
SELECT DiemLoyalty, ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001';
-- Expected: Chỉ tăng 1 lần

-- 4. Trạng thái HD
SELECT TrangThai, DaTruKho FROM dbo.HOADON WHERE MaHD = @MaHD;
-- Expected: TrangThai = 'Đã thanh toán', DaTruKho = 1
*/
GO

-- =====================================================================
-- CLEANUP (Chạy sau test)
-- =====================================================================
/*
DELETE FROM dbo.CHITIETBANHANG WHERE MaHD = @MaHD;
DELETE FROM dbo.HOADON WHERE MaHD = @MaHD;
-- Reset TONKHO nếu cần
UPDATE dbo.TONKHO SET SoLuongTon = 10 WHERE MaCN = N'CN001' AND MaSP = N'SP001';
*/
GO