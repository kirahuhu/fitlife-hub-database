-- =====================================================================
-- File: tests/Performance/Auto/LT_Cleanup.sql
-- Mục tiêu: Xóa dữ liệu load test (HV HVL%, gói, hóa đơn, check-in) và bảng log.
-- Lưu ý: nếu đã deploy trigger tùy chọn 18 (chặn DELETE CHECKIN) thì dùng
--        restore backup thay vì script này.
-- =====================================================================
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
USE FitLifeHub;
GO
BEGIN TRANSACTION;
DELETE FROM dbo.CHECKIN WHERE MaHV LIKE 'HVL%';
DELETE FROM dbo.DANGKYGOI WHERE MaHV LIKE 'HVL%';
DELETE FROM dbo.CHITIETBANHANG WHERE MaHD IN (SELECT MaHD FROM dbo.HOADON WHERE MaHV LIKE 'HVL%');
DELETE FROM dbo.HOADON WHERE MaHV LIKE 'HVL%';
DELETE FROM dbo.HOIVIEN WHERE MaHV LIKE 'HVL%';
COMMIT TRANSACTION;
IF OBJECT_ID('tempdb.dbo.FL_LoadLog') IS NOT NULL DROP TABLE tempdb.dbo.FL_LoadLog;
PRINT N'Đã dọn dữ liệu load test.';
GO
