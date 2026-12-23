-- =====================================================================
-- File: 10_sp_CheckIn.sql
-- Mục tiêu: Check-in hội viên sau khi kiểm tra quyền qua fn_KiemTraQuyenCheckIn.
-- Database: FitLifeHub (SQL Server 2022)
-- Trạng thái: ĐÃ DEPLOY. Sửa 2026-12-17: gọi fn_KiemTraQuyenCheckIn kèm @MaCN (RB32);
--   lấy MaCheckIn theo (MaHV, TGVao); sp_getapplock theo MaHV chống 2 session
--   cùng lọt qua kiểm tra 54002 (phát hiện bằng tests/Concurrency/Auto CC04).
-- =====================================================================
-- Input: @MaHV, @MaCN, @TGVao = NULL (mặc định SYSDATETIME), @CuaKiemSoat = NULL
-- Output: result set (MaCheckIn, MaHV, MaCN, TGVao, TGRa, CuaKiemSoat)
-- Lỗi: 54001 không có quyền check-in; 54002 đã có check-in chưa ra;
--       54003 không lấy được khóa theo hội viên; 54010 lỗi bọc transaction.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CheckIn
    @MaHV CHAR(10),
    @MaCN CHAR(5),
    @TGVao DATETIME2 = NULL,
    @CuaKiemSoat VARCHAR(10) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT OFF;

    IF @TGVao IS NULL SET @TGVao = SYSDATETIME();

    DECLARE @InOuterTran BIT = CASE WHEN @@TRANCOUNT > 0 THEN 1 ELSE 0 END,
            @OwnsTransaction BIT = 0,
            @SavepointCreated BIT = 0,
            @RollbackOk BIT = 0,
            @ErrorNumber INT,
            @ErrorMessage NVARCHAR(2048),
            @XactState INT,
            @HasRight BIT,
            @MaDKG CHAR(10),
            @MaGoi CHAR(10),
            @LyDo NVARCHAR(200),
            @MaCheckIn BIGINT,
            @LockResult INT,
            @LockResource NVARCHAR(255);

    BEGIN TRY
        IF @InOuterTran = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnsTransaction = 1;
        END
        ELSE
        BEGIN
            SAVE TRANSACTION sp_CheckIn_Savepoint;
            SET @SavepointCreated = 1;
        END

        -- Khóa theo hội viên: hai lượt quẹt thẻ cùng lúc không cùng qua kiểm tra 54002.
        SET @LockResource = N'CHECKIN_' + @MaHV;
        EXEC @LockResult = sp_getapplock
            @Resource = @LockResource,
            @LockMode = 'Exclusive',
            @LockOwner = 'Transaction',
            @LockTimeout = 5000;
        IF @LockResult < 0
            THROW 54003, N'Không lấy được khóa check-in cho hội viên (timeout hoặc deadlock).', 1;

        SELECT @HasRight = HasRight, @MaDKG = MaDKG, @MaGoi = MaGoi, @LyDo = LyDo
        FROM dbo.fn_KiemTraQuyenCheckIn(@MaHV, @MaCN, @TGVao);  -- RB32: kiểm tra cả chi nhánh

        IF @HasRight = 0
            THROW 54001, @LyDo, 1;

        -- Chỉ đọc dòng của chính hội viên (IX_CHECKIN_HV, đã tuần tự hóa bằng applock).
        -- Không để optimizer chọn IX_CHECKIN_ChuaRa (khóa là MaCN): quét index đó đọc cả
        -- lượt đang mở của hội viên khác -> chờ khóa khi nhiều cửa quẹt thẻ cùng lúc.
        IF EXISTS (SELECT 1 FROM dbo.CHECKIN c WITH (INDEX (IX_CHECKIN_HV))
                   WHERE c.MaHV = @MaHV AND c.TGRa IS NULL)
            THROW 54002, N'Hội viên đã có check-in chưa check-out.', 1;

        INSERT INTO dbo.CHECKIN (MaHV, MaCN, TGVao, TGRa, CuaKiemSoat)
        VALUES (@MaHV, @MaCN, @TGVao, NULL, @CuaKiemSoat);

        -- Lấy theo khóa ứng viên (MaHV, TGVao) thay vì SCOPE_IDENTITY():
        -- SCOPE_IDENTITY() trả NULL nếu INSERT đi qua INSTEAD OF trigger (17_trg_CHECKIN_BatDau).
        SELECT @MaCheckIn = MaCheckIn
        FROM dbo.CHECKIN
        WHERE MaHV = @MaHV AND TGVao = @TGVao;

        IF @OwnsTransaction = 1
        BEGIN
            SET XACT_ABORT ON;
            COMMIT TRANSACTION;
        END

        SELECT @MaCheckIn AS MaCheckIn, @MaHV AS MaHV, @MaCN AS MaCN,
               @TGVao AS TGVao, NULL AS TGRa, @CuaKiemSoat AS CuaKiemSoat;
    END TRY
    BEGIN CATCH
        SET @ErrorNumber = ERROR_NUMBER();
        SET @ErrorMessage = ERROR_MESSAGE();
        SET @XactState = XACT_STATE();
        SET @RollbackOk = 0;

        IF @XactState = -1
        BEGIN
            IF @OwnsTransaction = 1
            BEGIN
                BEGIN TRY
                    ROLLBACK TRANSACTION;
                    SET @RollbackOk = 1;
                END TRY
                BEGIN CATCH
                    SET @RollbackOk = 0;
                END CATCH
            END

            IF @OwnsTransaction = 1 AND @RollbackOk = 1
            BEGIN
                IF @ErrorNumber >= 50000 THROW @ErrorNumber, @ErrorMessage, 1; ELSE THROW;
                RETURN;
            END

            SET @ErrorMessage = @ErrorMessage
                + CASE WHEN @OwnsTransaction = 1
                       THEN N' (Procedure thử rollback toàn bộ transaction nhưng rollback thất bại; caller cần kiểm tra transaction.)'
                       ELSE N' (Transaction bị uncommittable: XACT_STATE = -1; caller phải ROLLBACK transaction trước khi tiếp tục.)'
                  END;
            SET @ErrorMessage = LEFT(@ErrorMessage, 2048);
            THROW 54010, @ErrorMessage, 1;
            RETURN;
        END

        ELSE IF @XactState = 1
        BEGIN
            IF @OwnsTransaction = 1
            BEGIN
                BEGIN TRY
                    ROLLBACK TRANSACTION;
                    SET @RollbackOk = 1;
                END TRY
                BEGIN CATCH
                    SET @RollbackOk = 0;
                END CATCH
            END
            ELSE IF @SavepointCreated = 1
            BEGIN
                BEGIN TRY
                    ROLLBACK TRANSACTION sp_CheckIn_Savepoint;
                    SET @RollbackOk = 1;
                END TRY
                BEGIN CATCH
                    SET @RollbackOk = 0;
                END CATCH
            END
            ELSE
            BEGIN
                SET @ErrorMessage = LEFT(@ErrorMessage + N' (Không có savepoint; caller phải xử lý transaction.)', 2048);
                THROW 54010, @ErrorMessage, 1;
                RETURN;
            END

            IF @RollbackOk = 1
            BEGIN
                IF @ErrorNumber >= 50000 THROW @ErrorNumber, @ErrorMessage, 1; ELSE THROW;
                RETURN;
            END

            SET @ErrorMessage = @ErrorMessage
                + N' (Procedure thử rollback nhưng rollback thất bại; caller cần kiểm tra transaction.)';
            SET @ErrorMessage = LEFT(@ErrorMessage, 2048);
            THROW 54010, @ErrorMessage, 1;
            RETURN;
        END

        ELSE IF @XactState = 0
        BEGIN
            THROW;
        END
    END CATCH;
END;
GO