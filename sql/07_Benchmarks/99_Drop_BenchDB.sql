-- =====================================================================
-- File: 99_Drop_BenchDB.sql
-- Mục tiêu: Xóa database benchmark FitLifeHub_Benchmark (file FitLifeHub_for_benchmark.bak
--           trong thư mục Backup mặc định giữ lại, có thể xóa tay).
--           Không đụng database chính FitLifeHub.
-- =====================================================================
USE master;
GO
IF DB_ID(N'FitLifeHub_Benchmark') IS NOT NULL
BEGIN
    ALTER DATABASE FitLifeHub_Benchmark SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE FitLifeHub_Benchmark;
    PRINT N'Đã xóa FitLifeHub_Benchmark.';
END
ELSE
    PRINT N'FitLifeHub_Benchmark không tồn tại.';
GO
