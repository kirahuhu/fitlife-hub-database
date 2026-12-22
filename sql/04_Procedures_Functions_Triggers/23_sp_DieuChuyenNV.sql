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

        -- RB37: dòng cũ được ghi NgayKT = @NgayBD - 1, nên @NgayBD phải sau NgayBD của công tác cũ
        --       (nếu không, dòng cũ sẽ có NgayKT < NgayBD).
        SET @NgayKT_Cu = DATEADD(DAY, -1, @NgayBD);
        IF EXISTS (
            SELECT 1
            FROM dbo.CONGTAC
            WHERE MaNV = @MaNV AND MaCN = @MaCN_Cu
              AND LoaiPhanCong = N'Chính' AND NgayKT IS NULL
              AND NgayBD > @NgayKT_Cu
        )
            THROW 64008, N'Ngày bắt đầu mới phải sau ngày bắt đầu của công tác ''Chính'' hiện tại.', 1;

        -- RB38: khoảng mới [@NgayBD, NULL) không được giao với bất kỳ dòng 'Chính' nào khác của NV
        --       (NgayKT = NULL xem như đến hiện tại). Loại trừ dòng 'Chính' hiện tại vì nó sẽ được
        --       kết thúc tại @NgayBD - 1. Dòng 'Kiêm nhiệm' được phép trùng nên không kiểm tra.
        IF @LoaiPhanCong = N'Chính' AND EXISTS (
            SELECT 1
            FROM dbo.CONGTAC
            WHERE MaNV = @MaNV
              AND LoaiPhanCong = N'Chính'
              AND NOT (MaCN = @MaCN_Cu AND NgayKT IS NULL)
              AND (NgayKT IS NULL OR NgayKT >= @NgayBD)
        )
            THROW 64006, N'RB38: Phân công ''Chính'' mới bị chồng lấn với một phân công ''Chính'' khác của nhân viên.', 1;

        -- 1. Kết thúc công tác 'Chính' cũ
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
        -- SP tự mở transaction -> rollback toàn bộ.
        -- Chạy trong transaction ngoài -> chỉ quay về savepoint nếu transaction còn dùng được;
        -- nếu transaction ngoài đã doomed (XACT_STATE = -1) thì để caller ROLLBACK.
        IF @OwnsTransaction = 1 AND @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        ELSE IF @SavepointCreated = 1 AND XACT_STATE() = 1
            ROLLBACK TRANSACTION sp_DieuChuyenNV_Savepoint;

        -- Ném lại lỗi gốc, giữ nguyên mã (640xx, lỗi ràng buộc 547/2627...).
        -- Không dùng THROW @ErrorNumber vì THROW không nhận mã < 50000.
        THROW;
    END CATCH;
END;
GO