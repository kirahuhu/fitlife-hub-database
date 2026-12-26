-- =====================================================================
-- File: demo/00_TaoDatabaseDemo.sql
-- Chuẩn bị: tạo FitLifeHub_Demo, bản sao sạch của FitLifeHub
--
-- Vấn đề   : Demo có ghi dữ liệu, không được ghi vào database chính.
-- Giải pháp: Sao lưu FitLifeHub (COPY_ONLY) rồi khôi phục thành FitLifeHub_Demo.
--
-- Cách chạy:
--   Mở bằng SSMS, bấm F5. Chạy 1 lần trước buổi demo.
--   Chạy lại bất cứ lúc nào để có database demo sạch.
--   Nếu FitLifeHub_Demo đã có thì bị xóa và tạo lại; FitLifeHub giữ nguyên.
-- =====================================================================
USE master;
GO
SET NOCOUNT ON;
IF DB_ID(N'FitLifeHub_Demo') IS NOT NULL
BEGIN
    ALTER DATABASE FitLifeHub_Demo SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE FitLifeHub_Demo;
END;

DECLARE @BackupDir NVARCHAR(400) = CAST(SERVERPROPERTY('InstanceDefaultBackupPath') AS NVARCHAR(400)),
        @DataDir   NVARCHAR(400) = CAST(SERVERPROPERTY('InstanceDefaultDataPath')   AS NVARCHAR(400)),
        @LogDir    NVARCHAR(400) = CAST(SERVERPROPERTY('InstanceDefaultLogPath')    AS NVARCHAR(400));
IF RIGHT(@BackupDir, 1) <> N'\' SET @BackupDir += N'\';
IF RIGHT(@DataDir, 1)   <> N'\' SET @DataDir   += N'\';
IF RIGHT(@LogDir, 1)    <> N'\' SET @LogDir    += N'\';

DECLARE @Bak NVARCHAR(500) = @BackupDir + N'FitLifeHub_for_demo.bak', @Move NVARCHAR(MAX) = N'', @Sql NVARCHAR(MAX);
BACKUP DATABASE FitLifeHub TO DISK = @Bak WITH COPY_ONLY, INIT, FORMAT;

SELECT @Move += N', MOVE N''' + name + N''' TO N'''
              + CASE WHEN type_desc = N'LOG' THEN @LogDir ELSE @DataDir END
              + N'FitLifeHub_Demo_' + name
              + CASE WHEN type_desc = N'LOG' THEN N'.ldf' ELSE N'.mdf' END + N''''
FROM sys.master_files WHERE database_id = DB_ID(N'FitLifeHub');

SET @Sql = N'RESTORE DATABASE FitLifeHub_Demo FROM DISK = N''' + @Bak + N''' WITH REPLACE' + @Move + N';';
EXEC (@Sql);
ALTER DATABASE FitLifeHub_Demo SET RECOVERY SIMPLE;
GO
SELECT N'Đã tạo xong FitLifeHub_Demo' AS [Kết quả], (SELECT COUNT(*) FROM FitLifeHub_Demo.dbo.HOIVIEN) AS [Số hội viên], (SELECT COUNT(*) FROM FitLifeHub_Demo.dbo.CHECKIN) AS [Số lượt check-in];
GO
