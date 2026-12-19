-- =====================================================================
-- File: 04_Benchmark_Queries.sql
-- Mục tiêu: Query mẫu benchmark trước/sau (chưa chạy vì perf data = 0).
-- Database: FitLifeHub (SQL Server 2022)
-- Lưu ý: Chạy sau khi 02_Generate_PerfData.sql thành công; nếu perf = 0,
--        kết quả chỉ là cấu trúc, không phải số hiệu năng.
-- =====================================================================

USE FitLifeHub;
GO
SET NOCOUNT ON;
GO

-- 1. Tra cứu hội viên (perf)
SELECT TOP (10) MaHV, HoTen
FROM perf.HOIVIEN
WHERE MaHV = N'HV000001';

-- 2. Quyền check-in (nếu có bản perf/function; nếu chưa, dùng real function với data chính)
SELECT HasRight, MaDKG, MaGoi, LyDo
FROM dbo.fn_KiemTraQuyenCheckIn(N'HV0001', N'CN001', '2026-12-20T09:00:00');

-- 3. Check-in theo tháng/CN (partitioned) vs không lọc thời gian
-- Cách A: lọc tháng (có thể Partition Elimination)
SELECT COUNT(*) AS SoLan
FROM perf.CHECKIN_Partitioned
WHERE TGVao >= '2026-06-01' AND TGVao < '2026-07-01';

-- Cách B: không lọc thời gian (đọc nhiều partition)
SELECT COUNT(*) AS SoLan
FROM perf.CHECKIN_Partitioned;

-- 4. Doanh thu theo tháng/CN
SELECT MaCN, YEAR(NgayLap) AS Nam, MONTH(NgayLap) AS Thang, SUM(TongTien) AS DoanhThu
FROM perf.HOADON
GROUP BY MaCN, YEAR(NgayLap), MONTH(NgayLap)
ORDER BY MaCN, Nam, Thang;

-- 5. Lịch PT theo PT/thời gian (nếu bảng perf lịch tồn tại; nếu không, dùng dbo.LICHHENPT khi có data)
SELECT MaPT, MaCN, NgayGioTap, TrangThai
FROM dbo.LICHHENPT
WHERE MaPT = N'NV0001'
ORDER BY NgayGioTap DESC;

-- 6. Tồn kho thấp
SELECT MaCN, MaSP, SoLuongTon
FROM perf.TONKHO
WHERE SoLuongTon <= 100
ORDER BY SoLuongTon;

-- 7. Lịch sử công tác/chi nhánh theo thời điểm
SELECT *
FROM dbo.fn_LayChiNhanhTheoThoiDiem(N'NV0001', '2026-06-15');

-- 8. Execution plan mẫu: bật Actual Plan trong SSMS, hoặc:
-- SET STATISTICS IO ON; SET STATISTICS TIME ON;
-- Chạy lại query 3/4/6 nhiều lần, ghi logical reads/CPU/elapsed vào CSV.
GO