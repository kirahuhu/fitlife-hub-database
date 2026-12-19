-- =====================================================================
-- File: 05_Benchmark_Run.sql
-- Mục tiêu: Chạy 10 truy vấn benchmark trên dữ liệu perf/dummy đã có,
--          bật STATISTICS IO/TIME, lưu raw output.
-- Database: FitLifeHub (SQL Server 2022)
-- Lưu ý: Một số kịch bản thiếu fixture (DANGKYGOI/LICHHENPT/CONGTAC trong perf)
--        -> đánh dấu BLOCKED/NOT EXECUTED, không bịa số.
-- =====================================================================

USE FitLifeHub;
GO
SET NOCOUNT ON;
GO

PRINT '=== Q1 Member search (perf.HOIVIEN by MaHV; real HOIVIEN by SoDT/CCCD) ===';
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT TOP (10) MaHV, HoTen, DiemLoyalty, ChiTieuNam
FROM perf.HOIVIEN
WHERE MaHV = N'HV00000001';

SELECT TOP (10) MaHV, HoTen, SoDT, Email, CCCD
FROM dbo.HOIVIEN
WHERE SoDT = N'0900000001';
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

PRINT '=== Q2 Check-in permission (real function; DANGKYGOI seed may be 0 -> fixture-limited) ===';
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT HasRight, MaDKG, MaGoi, LyDo
FROM dbo.fn_KiemTraQuyenCheckIn(N'HV0001', N'CN001', '2026-12-20T09:00:00');
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

PRINT '=== Q3 Check-in history: one month (partitioned vs non-partitioned) vs no time filter ===';
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT COUNT(*) AS SoLan
FROM perf.CHECKIN_Partitioned
WHERE TGVao >= '2026-06-01' AND TGVao < '2026-07-01';

SELECT COUNT(*) AS SoLan
FROM perf.CHECKIN
WHERE TGVao >= '2026-06-01' AND TGVao < '2026-07-01';

SELECT COUNT(*) AS SoLan
FROM perf.CHECKIN_Partitioned;
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

PRINT '=== Q4 Check-in by branch ===';
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT MaCN, COUNT(*) AS SoLan
FROM perf.CHECKIN
GROUP BY MaCN
ORDER BY SoLan DESC;
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

PRINT '=== Q5 Revenue by month/branch ===';
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT MaCN, YEAR(NgayLap) AS Nam, MONTH(NgayLap) AS Thang, SUM(TongTien) AS DoanhThu
FROM perf.HOADON
GROUP BY MaCN, YEAR(NgayLap), MONTH(NgayLap)
ORDER BY MaCN, Nam, Thang;
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

PRINT '=== Q6 PT schedule (real LICHHENPT is 0; fixture-limited) ===';
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT TOP (20) MaLH, MaDKG, MaPT, MaCN, NgayGioTap, TrangThai
FROM dbo.LICHHENPT
ORDER BY NgayGioTap DESC;
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

PRINT '=== Q7 Staff branch at a point in time (real CONGTAC seed) ===';
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT *
FROM dbo.fn_LayChiNhanhTheoThoiDiem(N'NV0001', '2026-06-15');
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

PRINT '=== Q8 PT performance (no perf/real completed PT data; fixture-limited) ===';
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT MaPT, COUNT(*) AS SoBuoi
FROM dbo.LICHHENPT
WHERE TrangThai = N'Đã hoàn thành'
GROUP BY MaPT;
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

PRINT '=== Q9 Low stock ===';
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT TOP (50) MaCN, MaSP, SoLuongTon
FROM perf.TONKHO
WHERE SoLuongTon <= 100
ORDER BY SoLuongTon;
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

PRINT '=== Q10 Multi-table join (perf HOADON + CHITIETBANHANG + SANPHAM) ===';
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT h.MaCN, h.NgayLap, COUNT(*) AS SoDong, SUM(d.SoLuong * d.DonGia) AS DoanhThuChiTiets
FROM perf.HOADON h
JOIN perf.CHITIETBANHANG d ON d.MaHD = h.MaHD
JOIN perf.SANPHAM s ON s.MaSP = d.MaSP
GROUP BY h.MaCN, h.NgayLap
ORDER BY h.NgayLap DESC;
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

PRINT '=== Benchmark run complete. Compare with Execution Plan/actual plan for partition elimination. ===';