-- =====================================================================
-- File: 23_sp_DieuChuyenNV.sql
-- Mục tiêu: SP điều chuyển nhân viên giữa chi nhánh (ghi nhận lịch sử CONGTAC)
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB36, RB37, RB38
-- Trạng thái: SOURCE READY - Chờ deploy
-- =====================================================================
-- Input: @MaNV CHAR(10), @MaCN_Moi CHAR(5), @NgayBD DATE, @LoaiPhanCong NVARCHAR(20)
-- Output: Result set (MaNV, MaCN_Cu, MaCN_Moi, NgayKT_Cu, NgayBD_Moi, LoaiPhanCong)
-- Logic:
--   1. Kết thúc công tác cũ tại CN cũ (UPDATE NgayKT = @NgayBD - 1 WHERE NgayKT IS NULL)
--   2. Thêm dòng CONGTAC mới tại CN mới
--   3. Cập nhật QUANLYCN nếu là quản lý CN
--   4. Kiểm tra RB38: Phân công 'Chính' không trùng [NgayBD, NgayKT]
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DieuChuyenNV
    @MaNV CHAR(10),
    @MaCN_Moi CHAR(5),
    @NgayBD DATE,
    @LoaiPhanCong NVARCHAR(20) = N'Chính'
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
            @MaCN_Cu CHAR(5),
            @NgayKT_Cu DATE;

    BEGIN TRY
        IF @InOuterTran = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnsTransaction = 1;
        END
        ELSE
        BEGIN
            SAVE TRANSACTION sp_DieuChuyenNV_Savepoint;
            SET @SavepointCreated = 1;
        END

        -- Validate LoaiPhanCong
        IF @LoaiPhanCong NOT IN (N'Chính', N'Kiêm nhiệm')
            THROW 64001, N'LoaiPhanCong phải là ''Chính'' hoặc ''Kiêm nhiệm''.', 1;

        -- Kiểm tra NV tồn tại
        IF NOT EXISTS (SELECT 1 FROM dbo.NHANVIEN WHERE MaNV = @MaNV)
            THROW 64002, N'Nhân viên không tồn tại.', 1;

        -- Kiểm tra CN mới tồn tại
        IF NOT EXISTS (SELECT 1 FROM dbo.CHINHANH WHERE MaCN = @MaCN_Moi)
            THROW 64003, N'Chi nhánh mới không tồn tại.', 1;

        -- Kiểm tra CN mới khác CN cũ
        SELECT @MaCN_Cu = MaCN
        FROM dbo.CONGTAC
        WHERE MaNV = @MaNV AND NgayKT IS NULL
          AND LoaiPhanCong = N'Chính';

        IF @MaCN_Cu IS NULL
            THROW 64004, N'Nhân viên không có công tác ''Chính'' hiện tại để chuyển.', 1;

        IF @MaCN_Cu = @MaCN_Moi
            THROW 64005, N'Chi nhánh mới trùng chi nhánh hiện tại.', 1;

        -- RB38: Kiểm tra trùng lịch 'Chính' của cùng NV
        -- Loại trừ công tác 'Chính' hiện tại đang được kết thúc (MaCN = @MaCN_Cu, NgayKT IS NULL)
        IF @LoaiPhanCong = N'Chính' AND EXISTS (
            SELECT 1
            FROM dbo.CONGTAC
            WHERE MaNV = @MaNV
              AND LoaiPhanCong = N'Chính'
              AND NgayKT IS NULL  -- đang công tác
              AND NgayBD <= @NgayBD
              AND NOT (MaCN = @MaCN_Cu AND NgayKT IS NULL)  -- Loại trừ công tác cũ đang được kết thúc
        )
            THROW 64006, N'Nhân viên đã có phân công ''Chính'' đang hiệu lực tại thời điểm này.', 1;

        -- 1. Kết thúc công tác 'Chính' cũ
        SET @NgayKT_Cu = DATEADD(DAY, -1, @NgayBD);
        UPDATE dbo.CONGTAC
        SET NgayKT = @NgayKT_Cu
        WHERE MaNV = @MaNV
          AND MaCN = @MaCN_Cu
          AND LoaiPhanCong = N'Chính'
          AND NgayKT IS NULL;

        IF @@ROWCOUNT = 0
            THROW 64007, N'Không tìm thấy công tác ''Chính'' để kết thúc.', 1;

        -- 2. Thêm công tác mới
        INSERT INTO dbo.CONGTAC (MaNV, MaCN, NgayBD, NgayKT, LoaiPhanCong)
        VALUES (@MaNV, @MaCN_Moi, @NgayBD, NULL, @LoaiPhanCong);

        -- 3. Cập nhật QUANLYCN nếu là quản lý CN
        IF @LoaiPhanCong = N'Chính' AND EXISTS (
            SELECT 1 FROM dbo.QUANLYCN WHERE MaNV = @MaNV
        )
        BEGIN
            UPDATE dbo.QUANLYCN
            SET MaCN = @MaCN_Moi
            WHERE MaNV = @MaNV;
        END

        IF @OwnsTransaction = 1
        BEGIN
            SET XACT_ABORT ON;
            COMMIT TRANSACTION;
        END

        SELECT @MaNV AS MaNV, @MaCN_Cu AS MaCN_Cu, @MaCN_Moi AS MaCN_Moi,
               @NgayKT_Cu AS NgayKT_Cu, @NgayBD AS NgayBD_Moi, @LoaiPhanCong AS LoaiPhanCong;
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
            THROW 64010, @ErrorMessage, 1; RETURN;
        END
        ELSE IF @XactState = 1
        BEGIN
            IF @OwnsTransaction = 1
            BEGIN TRY ROLLBACK TRANSACTION; SET @RollbackOk = 1; END TRY BEGIN CATCH SET @RollbackOk = 0; END CATCH;
            ELSE IF @SavepointCreated = 1
            BEGIN TRY ROLLBACK TRANSACTION sp_DieuChuyenNV_Savepoint; SET @RollbackOk = 1; END TRY BEGIN CATCH SET @RollbackOk = 0; END CATCH;
            IF @RollbackOk = 1
            BEGIN THROW @ErrorNumber, @ErrorMessage, 1; RETURN; END
            SET @ErrorMessage = LEFT(@ErrorMessage + N' (Rollback failed)', 2048);
            THROW 64010, @ErrorMessage, 1; RETURN;
        END
        ELSE IF @XactState = 0
        BEGIN THROW; END
    END CATCH;
END;
GO