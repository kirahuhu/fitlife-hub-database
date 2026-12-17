-- =====================================================================
-- File: 21_sp_HuyLichPT.sql
-- Mục tiêu: SP hủy lịch PT 1-1 (chỉ hủy khi trạng thái 'Đã đặt')
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB29
-- Trạng thái: SOURCE READY - Chờ deploy
-- =====================================================================
-- Input: @MaLH CHAR(10)
-- Output: Result set (MaLH, TrangThaiMoi)
-- Logic: Chỉ cho phép hủy khi TrangThai = 'Đã đặt'
--        Cập nhật TrangThai = 'Hủy'
--        Không khôi phục SoBuoiConLai (chỉ khi hoàn thành mới giảm)
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_HuyLichPT
    @MaLH CHAR(10)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT OFF;

    DECLARE @InOuterTran BIT = CASE WHEN @@TRANCOUNT > 0 THEN 1 ELSE 0 END,
            @OwnsTransaction BIT = 0,
            @SavepointCreated BIT = 0,
            @RollbackOk BIT = 0,
            @ErrorNumber INT,
            @ErrorMessage NVARCHAR(2048),
            @XactState INT,
            @TrangThaiCu NVARCHAR(20),
            @MaDKG CHAR(10),
            @MaPT CHAR(10);

    BEGIN TRY
        IF @InOuterTran = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnsTransaction = 1;
        END
        ELSE
        BEGIN
            SAVE TRANSACTION sp_HuyLichPT_Savepoint;
            SET @SavepointCreated = 1;
        END

        -- Lấy trạng thái hiện tại
        SELECT @TrangThaiCu = TrangThai, @MaDKG = MaDKG, @MaPT = MaPT
        FROM dbo.LICHHENPT
        WHERE MaLH = @MaLH;

        IF @@ROWCOUNT = 0
            THROW 62001, N'Lịch hẹn PT không tồn tại.', 1;

        IF @TrangThaiCu <> N'Đã đặt'
            THROW 62002, N'Chỉ được hủy lịch ở trạng thái ''Đã đặt''.', 1;

        -- Cập nhật trạng thái
        UPDATE dbo.LICHHENPT
        SET TrangThai = N'Hủy'
        WHERE MaLH = @MaLH
          AND TrangThai = N'Đã đặt';

        IF @@ROWCOUNT = 0
            THROW 62003, N'Cập nhật lịch hẹn thất bại (trạng thái đã thay đổi).', 1;

        -- Không khôi phục SoBuoiConLai ở DANGKYGOI
        -- Chỉ khi hoàn thành (sp_XacNhanHoanTap) mới giảm SoBuoiConLai

        IF @OwnsTransaction = 1
        BEGIN
            SET XACT_ABORT ON;
            COMMIT TRANSACTION;
        END

        SELECT @MaLH AS MaLH, N'Hủy' AS TrangThaiMoi;
    END TRY
    BEGIN CATCH
        SET @ErrorNumber = ERROR_NUMBER();
        SET @ErrorMessage = ERROR_MESSAGE();
        SET @XactState = XACT_STATE();
        SET @RollbackOk = 0;

        IF @XactState = -1
        BEGIN
            IF @OwnsTransaction = 1
            BEGIN TRY ROLLBACK TRANSACTION; SET @RollbackOk = 1; END TRY BEGIN CATCH SET @RollbackOk = 0; END CATCH;
            IF @OwnsTransaction = 1 AND @RollbackOk = 1
            BEGIN THROW @ErrorNumber, @ErrorMessage, 1; RETURN; END
            SET @ErrorMessage = @ErrorMessage + CASE WHEN @OwnsTransaction = 1 THEN N' (Rollback failed)' ELSE N' (Transaction doomed; caller must ROLLBACK)' END;
            SET @ErrorMessage = LEFT(@ErrorMessage, 2048);
            THROW 62010, @ErrorMessage, 1; RETURN;
        END
        ELSE IF @XactState = 1
        BEGIN
            IF @OwnsTransaction = 1
            BEGIN TRY ROLLBACK TRANSACTION; SET @RollbackOk = 1; END TRY BEGIN CATCH SET @RollbackOk = 0; END CATCH;
            ELSE IF 1 = 1 -- @SavepointCreated always 1 here
            BEGIN TRY ROLLBACK TRANSACTION sp_HuyLichPT_Savepoint; SET @RollbackOk = 1; END TRY BEGIN CATCH SET @RollbackOk = 0; END CATCH;
            IF @RollbackOk = 1
            BEGIN THROW @ErrorNumber, @ErrorMessage, 1; RETURN; END
            SET @ErrorMessage = LEFT(@ErrorMessage + N' (Rollback failed)', 2048);
            THROW 62010, @ErrorMessage, 1; RETURN;
        END
        ELSE IF @XactState = 0
        BEGIN THROW; END
    END CATCH;
END;
GO