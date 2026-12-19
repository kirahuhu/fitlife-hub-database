-- =====================================================================
-- File: 01_Create_BenchDB.sql
-- Mục tiêu: Tạo database benchmark riêng FitLifeHub_Benchmark bằng cách
--           clone FitLifeHub (BACKUP COPY_ONLY + RESTORE WITH MOVE).
--           => Benchmark chạy trên ĐÚNG 16 bảng, index, partition thật của thiết kế,
--              nhưng KHÔNG đụng dữ liệu / index của DB chính FitLifeHub
--              (Performance_Benchmark_Plan §3.1: "Tạo DB benchmark riêng").
-- Chạy:    sqlcmd -S localhost -E -C -I -b -f 65001 -i 01_Create_BenchDB.sql
-- Yêu cầu: FitLifeHub đã deploy đủ (luồng 00 -> 13); quyền sysadmin/dbcreator.
-- =====================================================================
USE master;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

IF DB_ID(N'FitLifeHub') IS NULL
BEGIN
    THROW 50000, N'Không tìm thấy database FitLifeHub. Deploy DB chính trước.', 1;
END
GO

-- 1. Xóa DB benchmark cũ (nếu có)
IF DB_ID(N'FitLifeHub_Benchmark') IS NOT NULL
BEGIN
    ALTER DATABASE FitLifeHub_Benchmark SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE FitLifeHub_Benchmark;
    PRINT N'Đã xóa FitLifeHub_Benchmark cũ.';
END
GO

-- 2. Backup COPY_ONLY (không ảnh hưởng chuỗi backup của DB chính) rồi restore thành DB mới
DECLARE @BackupDir NVARCHAR(400) = CAST(SERVERPROPERTY('InstanceDefaultBackupPath') AS NVARCHAR(400));
DECLARE @DataDir   NVARCHAR(400) = CAST(SERVERPROPERTY('InstanceDefaultDataPath')   AS NVARCHAR(400));
DECLARE @LogDir    NVARCHAR(400) = CAST(SERVERPROPERTY('InstanceDefaultLogPath')    AS NVARCHAR(400));
IF RIGHT(@BackupDir, 1) <> N'\' SET @BackupDir += N'\';
IF RIGHT(@DataDir, 1)   <> N'\' SET @DataDir   += N'\';
IF RIGHT(@LogDir, 1)    <> N'\' SET @LogDir    += N'\';

DECLARE @Bak NVARCHAR(500) = @BackupDir + N'FitLifeHub_for_benchmark.bak';

BACKUP DATABASE FitLifeHub TO DISK = @Bak WITH COPY_ONLY, INIT, FORMAT;

-- MOVE từng file logic của FitLifeHub sang tên file mới
DECLARE @Move NVARCHAR(MAX) = N'';
SELECT @Move += N', MOVE N''' + mf.name + N''' TO N'''
             + CASE WHEN mf.type_desc = N'LOG' THEN @LogDir ELSE @DataDir END
             + N'FitLifeHub_Benchmark_' + mf.name
             + CASE WHEN mf.type_desc = N'LOG' THEN N'.ldf' ELSE N'.mdf' END + N''''
FROM sys.master_files mf
WHERE mf.database_id = DB_ID(N'FitLifeHub');

DECLARE @Sql NVARCHAR(MAX) =
    N'RESTORE DATABASE FitLifeHub_Benchmark FROM DISK = N''' + @Bak + N''' WITH REPLACE' + @Move + N';';
EXEC (@Sql);
GO

-- 3. SIMPLE recovery để sinh dữ liệu lớn không phình log
ALTER DATABASE FitLifeHub_Benchmark SET RECOVERY SIMPLE;
GO

PRINT N'Đã tạo FitLifeHub_Benchmark (clone schema + seed của FitLifeHub).';
GO
