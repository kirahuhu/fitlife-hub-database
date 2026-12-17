-- =====================================================================
-- File: 03_Validate_PerfData.sql
-- Mục tiêu: Kiểm tra số dòng, khoảng thời gian, partition, ràng buộc nội bộ.
-- Database: FitLifeHub (SQL Server 2022)
-- =====================================================================

USE FitLifeHub;
GO
SET NOCOUNT ON;
GO

SELECT 'perf.CHECKIN' AS Bang, COUNT(*) AS SoDong,
       MIN(TGVao) AS TuTGVao, MAX(TGVao) AS DenTGVao
FROM perf.CHECKIN
UNION ALL
SELECT 'perf.CHECKIN_Partitioned', COUNT(*), MIN(TGVao), MAX(TGVao)
FROM perf.CHECKIN_Partitioned
UNION ALL
SELECT 'perf.HOADON', COUNT(*), MIN(NgayLap), MAX(NgayLap)
FROM perf.HOADON
UNION ALL
SELECT 'perf.CHITIETBANHANG', COUNT(*), NULL, NULL
FROM perf.CHITIETBANHANG
UNION ALL
SELECT 'perf.HOIVIEN', COUNT(*), NULL, NULL
FROM perf.HOIVIEN
UNION ALL
SELECT 'perf.SANPHAM', COUNT(*), NULL, NULL
FROM perf.SANPHAM
UNION ALL
SELECT 'perf.TONKHO', COUNT(*), NULL, NULL
FROM perf.TONKHO;

SELECT 'Orphan HOADON.MaHV' AS CheckName, COUNT(*) AS SoLoi
FROM perf.HOADON h
LEFT JOIN perf.HOIVIEN v ON v.MaHV = h.MaHV
WHERE v.MaHV IS NULL
UNION ALL
SELECT 'Orphan CHITIETBANHANG.MaHD', COUNT(*)
FROM perf.CHITIETBANHANG d
LEFT JOIN perf.HOADON h ON h.MaHD = d.MaHD
WHERE h.MaHD IS NULL
UNION ALL
SELECT 'Orphan TONKHO.MaSP', COUNT(*)
FROM perf.TONKHO t
LEFT JOIN perf.SANPHAM s ON s.MaSP = t.MaSP
WHERE s.MaSP IS NULL
UNION ALL
SELECT 'TONKHO am', COUNT(*)
FROM perf.TONKHO
WHERE SoLuongTon < 0;

SELECT partition_number, SUM(rows) AS SoDong
FROM sys.partitions
WHERE object_id = OBJECT_ID(N'perf.CHECKIN_Partitioned') AND index_id IN (0,1)
GROUP BY partition_number
ORDER BY partition_number;