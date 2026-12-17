-- =====================================================================
-- File: tests/Performance/Auto/LT_Report.sql
-- Mục tiêu: Tổng hợp kết quả load test từ tempdb.dbo.FL_LoadLog
--   Target (TC-LOAD-01): Avg < 50ms, p99 < 100ms, 0 deadlock, 0 check-in trùng
-- =====================================================================
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
USE FitLifeHub;
GO

PRINT N'--- Độ trễ theo thao tác (ms) ---';
SELECT DISTINCT
    Op,
    COUNT(*)  OVER (PARTITION BY Op) AS SoLenh,
    SUM(CAST(Ok AS INT)) OVER (PARTITION BY Op) AS ThanhCong,
    CAST(AVG(Ms) OVER (PARTITION BY Op) AS DECIMAL(10,2)) AS AvgMs,
    CAST(PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY Ms) OVER (PARTITION BY Op) AS DECIMAL(10,2)) AS P50,
    CAST(PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY Ms) OVER (PARTITION BY Op) AS DECIMAL(10,2)) AS P95,
    CAST(PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY Ms) OVER (PARTITION BY Op) AS DECIMAL(10,2)) AS P99,
    MAX(Ms) OVER (PARTITION BY Op) AS MaxMs
FROM tempdb.dbo.FL_LoadLog;

PRINT N'--- Thông lượng ---';
SELECT COUNT(*) AS TongLenh,
       DATEDIFF(MILLISECOND, MIN(StartAt), MAX(DATEADD(MICROSECOND, CAST(Ms * 1000 AS INT), StartAt))) AS TongThoiGianMs,
       CAST(COUNT(*) * 1000.0 / NULLIF(DATEDIFF(MILLISECOND, MIN(StartAt), MAX(DATEADD(MICROSECOND, CAST(Ms * 1000 AS INT), StartAt))), 0) AS DECIMAL(10,1)) AS LenhMoiGiay
FROM tempdb.dbo.FL_LoadLog;

PRINT N'--- Lỗi (nếu có) ---';
SELECT Op, ErrNo, COUNT(*) AS SoLan, MIN(ErrMsg) AS ViDu
FROM tempdb.dbo.FL_LoadLog WHERE Ok = 0
GROUP BY Op, ErrNo;

DECLARE @Dead INT = (SELECT COUNT(*) FROM tempdb.dbo.FL_LoadLog WHERE ErrNo = 1205 OR ErrMsg LIKE N'%deadlock%');
DECLARE @Open INT = (SELECT COUNT(*) FROM dbo.CHECKIN WHERE MaHV LIKE 'HVL%' AND TGRa IS NULL);
DECLARE @Rows INT = (SELECT COUNT(*) FROM dbo.CHECKIN WHERE MaHV LIKE 'HVL%');
DECLARE @OkIn INT = (SELECT COUNT(*) FROM tempdb.dbo.FL_LoadLog WHERE Op = 'CheckIn' AND Ok = 1);
DECLARE @Total INT = (SELECT COUNT(*) FROM tempdb.dbo.FL_LoadLog WHERE Op = 'CheckIn');
DECLARE @Avg DECIMAL(10,2) = (SELECT AVG(Ms) FROM tempdb.dbo.FL_LoadLog WHERE Op = 'CheckIn');
DECLARE @P99 DECIMAL(10,2) = (SELECT DISTINCT PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY Ms) OVER () FROM tempdb.dbo.FL_LoadLog WHERE Op = 'CheckIn');

PRINT CONCAT(N'CHECK|', IIF(@OkIn = @Total, N'PASS', N'FAIL'), N'|Check-in thành công ', @OkIn, N'/', @Total);
PRINT CONCAT(N'CHECK|', IIF(@Dead = 0, N'PASS', N'FAIL'), N'|Deadlock = ', @Dead, N' (kỳ vọng 0)');
PRINT CONCAT(N'CHECK|', IIF(@Open = 0, N'PASS', N'FAIL'), N'|Lượt check-in còn mở sau test = ', @Open, N' (kỳ vọng 0)');
PRINT CONCAT(N'CHECK|', IIF(@Avg < 50, N'PASS', N'FAIL'), N'|Check-in Avg = ', @Avg, N' ms (mục tiêu < 50 ms)');
PRINT CONCAT(N'CHECK|', IIF(@P99 < 100, N'PASS', N'FAIL'), N'|Check-in P99 = ', @P99, N' ms (mục tiêu < 100 ms)');
PRINT CONCAT(N'INFO|Số dòng CHECKIN của HV test = ', @Rows);
GO
