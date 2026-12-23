-- =====================================================================
-- File: 11_sp_CheckOut.sql
-- Mục tiêu: Check-out cho check-in chưa ra mới nhất của hội viên.
-- Database: FitLifeHub (SQL Server 2022)
-- Trạng thái: SOURCE ONLY — chưa deploy; chờ review/phê duyệt.
-- =====================================================================
-- Input: @MaHV, @MaCN = NULL (mặc định tất cả chi nhánh), @TGRa = NULL
--        (mặc định SYSDATETIME)
-- Output: result set (MaCheckIn, MaHV, TGVao, TGRa, SoDong)
-- Lỗi: 55001 không có check-in chưa ra; 55002 TGRa < TGVao;
--       55003 cập nhật thất bại; 55010 lỗi bọc transaction.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CheckOut
    @MaHV CHAR(10),
    @MaCN CHAR(5) = NULL,
    @TGRa DATETIME2 = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT OFF;

    IF @TGRa IS NULL SET @TGRa = SYSDATETIME();

    DECLARE @InOuterTran BIT = CASE WHEN @@TRANCOUNT > 0 THEN 1 ELSE 0 END,
            @OwnsTransaction BIT = 0,
            @SavepointCreated BIT = 0,
            @RollbackOk BIT = 0,
            @ErrorNumber INT,
            @ErrorMessage NVARCHAR(2048),
            @XactState INT,
            @MaCheckIn BIGINT,
            @TGVao DATETIME2,
            @SoDong INT = 0;

    BEGIN TRY
        IF @InOuterTran = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnsTransaction = 1;
        END
        ELSE
        BEGIN
            SAVE TRANSACTION sp_CheckOut_Savepoint;
            SET @SavepointCreated = 1;
        END

        -- Tìm theo hội viên qua IX_CHECKIN_HV, không quét IX_CHECKIN_ChuaRa (khóa MaCN)
        -- vì index đó chứa lượt đang mở của hội viên khác -> chờ khóa khi tải cao.
        SELECT TOP (1)
            @MaCheckIn = c.MaCheckIn,
            @TGVao = c.TGVao
        FROM dbo.CHECKIN c WITH (INDEX (IX_CHECKIN_HV))
        WHERE c.MaHV = @MaHV
          AND (@MaCN IS NULL OR c.MaCN = @MaCN)
          AND c.TGRa IS NULL
        ORDER BY c.TGVao DESC, c.MaCheckIn DESC;

        IF @@ROWCOUNT = 0
            THROW 55001, N'Không có check-in chưa check-out cho hội viên.', 1;

        IF @TGRa < @TGVao
            THROW 55002, N'TGRa không được nhỏ hơn TGVao.', 1;

        -- Lọc thêm TGVao: PK (MaCheckIn, TGVao) aligned -> chỉ seek đúng 1 partition.
        UPDATE dbo.CHECKIN
        SET TGRa = @TGRa
        WHERE MaCheckIn = @MaCheckIn
          AND TGVao = @TGVao
          AND TGRa IS NULL;

        SET @SoDong = @@ROWCOUNT;
        IF @SoDong = 0
            THROW 55003, N'Cập nhật check-out thất bại.', 1;

        IF @OwnsTransaction = 1
        BEGIN
            SET XACT_ABORT ON;
            COMMIT TRANSACTION;
        END

        SELECT @MaCheckIn AS MaCheckIn, @MaHV AS MaHV,
               @TGVao AS TGVao, @TGRa AS TGRa, @SoDong AS SoDong;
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
            THROW 55010, @ErrorMessage, 1;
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
                    ROLLBACK TRANSACTION sp_CheckOut_Savepoint;
                    SET @RollbackOk = 1;
                END TRY
                BEGIN CATCH
                    SET @RollbackOk = 0;
                END CATCH
            END
            ELSE
            BEGIN
                SET @ErrorMessage = LEFT(@ErrorMessage + N' (Không có savepoint; caller phải xử lý transaction.)', 2048);
                THROW 55010, @ErrorMessage, 1;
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
            THROW 55010, @ErrorMessage, 1;
            RETURN;
        END

        ELSE IF @XactState = 0
        BEGIN
            THROW;
        END
    END CATCH;
END;
GO