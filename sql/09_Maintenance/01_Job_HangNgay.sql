-- =====================================================================
-- File: 01_Job_HangNgay.sql
-- Mục tiêu: Tạo SQL Agent Job chạy 02:00 mỗi ngày cho FitLifeHub:
--   Bước 1: sp_TongHop_CheckIn  - tổng hợp lượt check-in của hôm qua (bài toán 3)
--   Bước 2: sp_XetHangTheoKy    - xét hạng theo 12 tháng trượt (bài toán 4, D1b)
-- Chạy tay một lần (cần quyền sysadmin hoặc SQLAgentOperatorRole), không nằm
-- trong deploy_on.sql vì job thuộc msdb (cấp server). Chạy lại sẽ tạo lại job.
-- Dịch vụ SQL Server Agent phải đang chạy thì job mới tự kích hoạt.
-- =====================================================================

USE msdb;
GO
SET NOCOUNT ON;
GO

DECLARE @TenJob SYSNAME = N'FitLifeHub - Hang ngay 02h00';

IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = @TenJob)
    EXEC msdb.dbo.sp_delete_job @job_name = @TenJob, @delete_unused_schedule = 1;

EXEC msdb.dbo.sp_add_job
     @job_name = @TenJob,
     @enabled = 1,
     @description = N'Tổng hợp check-in hôm qua (TONGHOP_CHECKIN_GIO) và xét hạng hội viên 12 tháng trượt (RB06).';

-- Bước 1: lỗi vẫn chạy tiếp bước 2 (hai việc độc lập)
EXEC msdb.dbo.sp_add_jobstep
     @job_name = @TenJob,
     @step_name = N'1. Tong hop check-in hom qua',
     @subsystem = N'TSQL',
     @database_name = N'FitLifeHub',
     @command = N'SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON; SET ANSI_WARNINGS ON; SET ARITHABORT ON;
EXEC dbo.sp_TongHop_CheckIn @Ngay = NULL;',
     @on_success_action = 3,   -- sang bước tiếp
     @on_fail_action = 3;

EXEC msdb.dbo.sp_add_jobstep
     @job_name = @TenJob,
     @step_name = N'2. Xet hang 12 thang truot',
     @subsystem = N'TSQL',
     @database_name = N'FitLifeHub',
     @command = N'SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON; SET ANSI_WARNINGS ON; SET ARITHABORT ON;
EXEC dbo.sp_XetHangTheoKy @Ngay = NULL;',
     @on_success_action = 1,   -- kết thúc, báo thành công
     @on_fail_action = 2;      -- kết thúc, báo lỗi

EXEC msdb.dbo.sp_add_jobschedule
     @job_name = @TenJob,
     @name = N'Hang ngay 02:00',
     @freq_type = 4,            -- hằng ngày
     @freq_interval = 1,
     @active_start_time = 20000; -- 02:00:00

EXEC msdb.dbo.sp_add_jobserver @job_name = @TenJob, @server_name = N'(local)';

PRINT N'[OK] Đã tạo job "FitLifeHub - Hang ngay 02h00". Chạy thử: EXEC msdb.dbo.sp_start_job N''FitLifeHub - Hang ngay 02h00'';';
GO
