-- =====================================================================
-- File: tests/Performance/Auto/LT_Worker.sql
-- Mục tiêu: 1 worker của load test: lặp $(ITER) lượt (check-in rồi check-out)
--           cho hội viên HVL<SID>, ghi độ trễ từng lệnh vào tempdb.dbo.FL_LoadLog.
-- Tham số sqlcmd: -v SID=<số worker> ITER=<số lượt> T=HHmmss.fff
-- =====================================================================
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT OFF;
USE FitLifeHub;
GO

DECLARE @Sid INT = $(SID), @Iter INT = 1;
DECLARE @MaHV CHAR(10) = 'HVL' + RIGHT('00000' + CAST(@Sid AS VARCHAR(5)), 5);
DECLARE @MaCN CHAR(5) = 'CN' + RIGHT('000' + CAST((@Sid - 1) % 12 + 1 AS VARCHAR(3)), 3);
DECLARE @t0 DATETIME2, @TG DATETIME2, @PrevTG DATETIME2 = '2000-01-01', @Ok BIT, @ErrNo INT, @ErrMsg NVARCHAR(400);

DECLARE @T VARCHAR(12) = STUFF(STUFF('$(T)', 5, 0, ':'), 3, 0, ':');
WAITFOR TIME @T;   -- mọi worker bắt đầu cùng lúc

WHILE @Iter <= $(ITER)
BEGIN
    -- Check-in
    SELECT @t0 = SYSDATETIME(), @Ok = 1, @ErrNo = NULL, @ErrMsg = NULL;
    -- Vòng lặp nhanh hơn độ phân giải đồng hồ (~1ms) -> ép TGVao tăng dần để không
    -- trùng khóa ứng viên (MaHV, TGVao) với lượt trước của chính HV này.
    SET @TG = IIF(@t0 > @PrevTG, @t0, DATEADD(MICROSECOND, 1, @PrevTG));
    SET @PrevTG = @TG;
    BEGIN TRY
        EXEC dbo.sp_CheckIn @MaHV = @MaHV, @MaCN = @MaCN, @TGVao = @TG, @CuaKiemSoat = 'QR_LOAD';
    END TRY
    BEGIN CATCH
        SELECT @Ok = 0, @ErrNo = ERROR_NUMBER(), @ErrMsg = LEFT(ERROR_MESSAGE(), 400);
    END CATCH
    INSERT INTO tempdb.dbo.FL_LoadLog VALUES (@Sid, @Iter, 'CheckIn', @t0, DATEDIFF(MICROSECOND, @t0, SYSDATETIME()) / 1000.0, @Ok, @ErrNo, @ErrMsg);

    -- Check-out
    SELECT @t0 = SYSDATETIME(), @Ok = 1, @ErrNo = NULL, @ErrMsg = NULL;
    SET @TG = IIF(@t0 > @PrevTG, @t0, @PrevTG);  -- TGRa >= TGVao (RB34)
    SET @PrevTG = @TG;
    BEGIN TRY
        EXEC dbo.sp_CheckOut @MaHV = @MaHV, @MaCN = @MaCN, @TGRa = @TG;
    END TRY
    BEGIN CATCH
        SELECT @Ok = 0, @ErrNo = ERROR_NUMBER(), @ErrMsg = LEFT(ERROR_MESSAGE(), 400);
    END CATCH
    INSERT INTO tempdb.dbo.FL_LoadLog VALUES (@Sid, @Iter, 'CheckOut', @t0, DATEDIFF(MICROSECOND, @t0, SYSDATETIME()) / 1000.0, @Ok, @ErrNo, @ErrMsg);

    SET @Iter += 1;
END
GO
