-- =====================================================================
-- File: 06_Recheck_Anomaly.sql
-- Mục tiêu: Đo lại 2 truy vấn bất thường trong results/Benchmark/Benchmark_Raw.txt
--   (lần chạy cũ trên schema perf):
--     Q4  "Check-in by branch"  : CPU 47 ms  nhưng elapsed 34.872 ms
--     Q10 "Multi-table join"    : CPU 157 ms nhưng elapsed 91.564 ms
--   CPU nhỏ mà elapsed rất lớn => thời gian bị tốn khi CHỜ (không phải khi xử lý).
--   Run_Benchmark.ps1 ghi thêm wait lớn nhất của phiên (sys.dm_exec_session_wait_stats)
--   cho từng truy vấn để biết đã chờ gì.
--   Ở đây chạy lại cùng logic trên bảng THẬT với khối lượng lớn hơn (1.000.000 check-in,
--   120.000 hóa đơn, 240.000 chi tiết).
-- =====================================================================
USE FitLifeHub_Benchmark;
GO
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

-- [AN-01][DO_LAI] Q4 cũ: lượt check-in theo chi nhánh (toàn bảng)
SELECT MaCN, COUNT(*) AS SoLan
FROM dbo.CHECKIN
GROUP BY MaCN
ORDER BY SoLan DESC;
GO

-- [AN-02][DO_LAI] Q10 cũ: doanh thu chi tiết theo CN/ngày (join 3 bảng)
SELECT h.MaCN, CAST(h.NgayLap AS DATE) AS Ngay, COUNT(*) AS SoDong,
       SUM(d.SoLuong * d.DonGia) AS DoanhThuChiTiet
FROM dbo.HOADON h
JOIN dbo.CHITIETBANHANG d ON d.MaHD = h.MaHD
JOIN dbo.SANPHAM s ON s.MaSP = d.MaSP
GROUP BY h.MaCN, CAST(h.NgayLap AS DATE)
ORDER BY Ngay DESC;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO
