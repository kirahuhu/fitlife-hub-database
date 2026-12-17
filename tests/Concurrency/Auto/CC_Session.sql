-- =====================================================================
-- File: tests/Concurrency/Auto/CC_Session.sql
-- Mục tiêu: 1 session của test concurrency. Run_Concurrency.ps1 mở N
--           session song song, tất cả chờ đến cùng thời điểm $(T) rồi
--           gọi SP cùng lúc (burst).
-- Tham số sqlcmd: -v CASE=CCxx SID=<số session> T=HHmmss.fff (sqlcmd không nhận dấu : trong -v) N=<số session>
-- Output: 1 dòng "RESULT|SID|OK|..." hoặc "RESULT|SID|ERR|<mã>|<thông báo>"
-- =====================================================================
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT OFF;
USE FitLifeHub;
GO

DECLARE @Case VARCHAR(10) = '$(CASE)', @Sid INT = $(SID);
DECLARE @MaDKG CHAR(10), @Slot DATETIME2, @MaHD CHAR(10), @MaHV CHAR(10);
SELECT @MaDKG = V FROM tempdb.dbo.FL_ConcCtx WHERE K = 'MaDKG';
SELECT @Slot  = CONVERT(DATETIME2, V, 126) FROM tempdb.dbo.FL_ConcCtx WHERE K = 'Slot';
SELECT @MaHD  = V FROM tempdb.dbo.FL_ConcCtx WHERE K = CASE WHEN @Case = 'CC03' THEN 'HD' + CONVERT(VARCHAR(5), @Sid) ELSE 'MaHD' END;
SELECT @MaHV  = V FROM tempdb.dbo.FL_ConcCtx WHERE K = 'MaHV';

DECLARE @T VARCHAR(12) = STUFF(STUFF('$(T)', 5, 0, ':'), 3, 0, ':'); -- HHmmss.fff -> HH:mm:ss.fff
WAITFOR TIME @T;   -- mọi session bắt đầu cùng lúc
DECLARE @T0 DATETIME2 = SYSDATETIME();

BEGIN TRY
    IF @Case = 'CC01'
        EXEC dbo.sp_DatLichPT @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001', @NgayGioTap = @Slot, @ThoiLuongPhut = 60;
    ELSE IF @Case IN ('CC02', 'CC03')
        EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt';
    ELSE IF @Case = 'CC04'
    BEGIN
        DECLARE @TGVao DATETIME2 = DATEADD(MICROSECOND, @Sid, SYSDATETIME()); -- lệch nhau để unique (MaHV,TGVao) không che lỗi race
        EXEC dbo.sp_CheckIn @MaHV = @MaHV, @MaCN = N'CN001', @TGVao = @TGVao, @CuaKiemSoat = 'QR001';
    END
    PRINT CONCAT('RESULT|', @Sid, '|OK|', DATEDIFF(MILLISECOND, @T0, SYSDATETIME()), 'ms');
END TRY
BEGIN CATCH
    PRINT CONCAT('RESULT|', @Sid, '|ERR|', ERROR_NUMBER(), '|', ERROR_MESSAGE());
END CATCH
GO
