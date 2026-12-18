-- =====================================================================
-- File: 05_Benchmark_Partition.sql
-- Mục tiêu: So sánh CÓ / KHÔNG partition cho CHECKIN.
--   dbo.CHECKIN                : partition theo tháng (PS_CheckIn_ByMonth, 14 partition)
--   dbo.CHECKIN_KhongPartition : CÙNG 1.000.000 dòng, CÙNG 6 index, nằm trên [PRIMARY]
--   => khác biệt duy nhất là partition.
--
-- Cách chạy: như 04_Benchmark_Index.sql (Run_Benchmark.ps1 hoặc SSMS + Ctrl+M).
--   Trong SSMS, xem thuộc tính "Actual Partition Count" / "Partitions Accessed"
--   của toán tử Index Seek/Scan (F4) để thấy partition elimination.
-- =====================================================================
USE FitLifeHub_Benchmark;
GO
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

-- =====================================================================
-- BP-01. Tổng lượt check-in và thời gian tập TB trong 1 tháng (lọc theo khóa partition)
-- =====================================================================
-- [BP-01][PARTITION] Tổng hợp 1 tháng (11/2026)
SELECT COUNT(*) AS SoLuot, AVG(DATEDIFF(MINUTE, TGVao, TGRa)) AS PhutTapTB
FROM dbo.CHECKIN
WHERE TGVao >= '2026-11-01' AND TGVao < '2026-12-01';
GO
-- [BP-01][KHONG_PARTITION] Tổng hợp 1 tháng (11/2026)
SELECT COUNT(*) AS SoLuot, AVG(DATEDIFF(MINUTE, TGVao, TGRa)) AS PhutTapTB
FROM dbo.CHECKIN_KhongPartition
WHERE TGVao >= '2026-11-01' AND TGVao < '2026-12-01';
GO

-- =====================================================================
-- BP-02. Lượt check-in theo chi nhánh trong 1 tháng
-- =====================================================================
-- [BP-02][PARTITION] Lượt check-in theo CN tháng 11
SELECT MaCN, COUNT(*) AS SoLuot
FROM dbo.CHECKIN
WHERE TGVao >= '2026-11-01' AND TGVao < '2026-12-01'
GROUP BY MaCN
ORDER BY MaCN;
GO
-- [BP-02][KHONG_PARTITION] Lượt check-in theo CN tháng 11
SELECT MaCN, COUNT(*) AS SoLuot
FROM dbo.CHECKIN_KhongPartition
WHERE TGVao >= '2026-11-01' AND TGVao < '2026-12-01'
GROUP BY MaCN
ORDER BY MaCN;
GO

-- =====================================================================
-- BP-03. Top 10 hội viên đến tập nhiều nhất trong quý 4 (3 partition / 12)
-- =====================================================================
-- [BP-03][PARTITION] Top 10 HV quý 4
SELECT TOP (10) MaHV, COUNT(*) AS SoLuot
FROM dbo.CHECKIN
WHERE TGVao >= '2026-10-01' AND TGVao < '2027-01-01'
GROUP BY MaHV
ORDER BY SoLuot DESC, MaHV;
GO
-- [BP-03][KHONG_PARTITION] Top 10 HV quý 4
SELECT TOP (10) MaHV, COUNT(*) AS SoLuot
FROM dbo.CHECKIN_KhongPartition
WHERE TGVao >= '2026-10-01' AND TGVao < '2027-01-01'
GROUP BY MaHV
ORDER BY SoLuot DESC, MaHV;
GO

-- =====================================================================
-- BP-04. Lịch sử check-in 1 HV KHÔNG lọc thời gian (chi phí của partition:
--        index aligned phải seek vào cả 14 partition)
-- =====================================================================
-- [BP-04][PARTITION] Lịch sử 1 HV, không lọc thời gian
SELECT TGVao, TGRa, MaCN
FROM dbo.CHECKIN
WHERE MaHV = 'HB00010257'
ORDER BY TGVao DESC;
GO
-- [BP-04][KHONG_PARTITION] Lịch sử 1 HV, không lọc thời gian
SELECT TGVao, TGRa, MaCN
FROM dbo.CHECKIN_KhongPartition
WHERE MaHV = 'HB00010257'
ORDER BY TGVao DESC;
GO

-- =====================================================================
-- BP-05. Lịch sử check-in 1 HV TRONG 1 THÁNG (index aligned + partition elimination)
-- =====================================================================
-- [BP-05][PARTITION] Lịch sử 1 HV trong tháng 11
SELECT TGVao, TGRa, MaCN
FROM dbo.CHECKIN
WHERE MaHV = 'HB00010257' AND TGVao >= '2026-11-01' AND TGVao < '2026-12-01';
GO
-- [BP-05][KHONG_PARTITION] Lịch sử 1 HV trong tháng 11
SELECT TGVao, TGRa, MaCN
FROM dbo.CHECKIN_KhongPartition
WHERE MaHV = 'HB00010257' AND TGVao >= '2026-11-01' AND TGVao < '2026-12-01';
GO

-- =====================================================================
-- BP-06. Viết điều kiện KHÔNG sargable (YEAR/MONTH trên cột) -> mất partition elimination
--        So sánh với BP-01: cùng kết quả nhưng phải quét cả 14 partition.
-- =====================================================================
-- [BP-06][PARTITION] Lọc bằng YEAR()/MONTH() (không sargable)
SELECT COUNT(*) AS SoLuot, AVG(DATEDIFF(MINUTE, TGVao, TGRa)) AS PhutTapTB
FROM dbo.CHECKIN
WHERE YEAR(TGVao) = 2026 AND MONTH(TGVao) = 11;
GO
-- [BP-06][KHONG_PARTITION] Lọc bằng YEAR()/MONTH() (không sargable)
SELECT COUNT(*) AS SoLuot, AVG(DATEDIFF(MINUTE, TGVao, TGRa)) AS PhutTapTB
FROM dbo.CHECKIN_KhongPartition
WHERE YEAR(TGVao) = 2026 AND MONTH(TGVao) = 11;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO
