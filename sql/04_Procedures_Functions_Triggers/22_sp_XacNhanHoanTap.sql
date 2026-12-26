-- =====================================================================
-- File: 22_sp_XacNhanHoanTap.sql
-- Mục tiêu: SP xác nhận hoàn thành buổi PT (giảm SoBuoiConLai, ghi điểm đánh giá)
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB30, RB31
-- Trạng thái: SOURCE READY - Chờ deploy
-- =====================================================================
-- Input: @MaLH CHAR(10), @DiemDanhGia TINYINT (1-5)
-- Output: Result set (MaLH, MaDKG, SoBuoiConLaiMoi, DiemDanhGia)
-- Logic: Chỉ chuyển 'Đã đặt' -> 'Đã hoàn thành', và chỉ khi buổi tập đã diễn ra (RB30)
--        Giảm SoBuoiConLai 1 (nếu PT 1-1)
--        Ghi DiemDanhGia (1-5)
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_XacNhanHoanTap
    @MaLH CHAR(10),
    @DiemDanhGia TINYINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT OFF;

    DECLARE @InOuterTran BIT = CASE WHEN @@TRANCOUNT > 0 THEN 1 ELSE 0 END,
            @OwnsTransaction BIT = 0,
            @SavepointCreated BIT = 0,
            @TrangThaiCu NVARCHAR(20),
            @MaDKG CHAR(10),
            @MaPT CHAR(10),
            @NgayGioTap DATETIME2,
            @SoBuoiConLaiMoi INT;

    BEGIN TRY
        IF @InOuterTran = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnsTransaction = 1;
        END
        ELSE
        BEGIN
            SAVE TRANSACTION sp_XacNhanHoanTap_Savepoint;
            SET @SavepointCreated = 1;
        END

        -- Validate điểm đánh giá
        IF @DiemDanhGia < 1 OR @DiemDanhGia > 5
            THROW 63001, N'Điểm đánh giá phải từ 1 đến 5.', 1;

        -- Lấy thông tin lịch hẹn
        SELECT @TrangThaiCu = TrangThai, @MaDKG = MaDKG, @MaPT = MaPT, @NgayGioTap = NgayGioTap
        FROM dbo.LICHHENPT
        WHERE MaLH = @MaLH;

        IF @@ROWCOUNT = 0
            THROW 63002, N'Lịch hẹn PT không tồn tại.', 1;

        IF @TrangThaiCu <> N'Đã đặt'
            THROW 63003, N'Chỉ xác nhận hoàn thành lịch ở trạng thái ''Đã đặt''.', 1;

        -- RB30: chỉ xác nhận khi buổi tập đã diễn ra
        IF @NgayGioTap > SYSDATETIME()
            THROW 63005, N'Buổi tập chưa diễn ra, chưa thể xác nhận hoàn thành.', 1;

        -- Cập nhật LICHHENPT
        UPDATE dbo.LICHHENPT
        SET TrangThai = N'Đã hoàn thành',
            DiemDanhGia = @DiemDanhGia
        WHERE MaLH = @MaLH
          AND TrangThai = N'Đã đặt';

        IF @@ROWCOUNT = 0
            THROW 63004, N'Cập nhật lịch hẹn thất bại.', 1;

        -- Giảm SoBuoiConLai của DKG (nếu PT 1-1)
        UPDATE dk
        SET dk.SoBuoiConLai = dk.SoBuoiConLai - 1
        FROM dbo.DANGKYGOI dk
        JOIN dbo.LICHHENPT lh ON lh.MaDKG = dk.MaDKG
        JOIN dbo.GOIDICHVU g ON g.MaGoi = dk.MaGoi
        WHERE lh.MaLH = @MaLH
          AND g.LoaiGoi = N'PT 1-1'
          AND ISNULL(dk.SoBuoiConLai, 0) > 0; -- Guard không âm, handle NULL

        -- Lấy SoBuoiConLai mới để trả về
        SELECT @SoBuoiConLaiMoi = SoBuoiConLai
        FROM dbo.DANGKYGOI
        WHERE MaDKG = @MaDKG;

        IF @OwnsTransaction = 1
        BEGIN
            SET XACT_ABORT ON;
            COMMIT TRANSACTION;
        END

        SELECT @MaLH AS MaLH, @MaDKG AS MaDKG, @SoBuoiConLaiMoi AS SoBuoiConLaiMoi, @DiemDanhGia AS DiemDanhGia;
    END TRY
    BEGIN CATCH
        -- SP tự mở transaction -> rollback toàn bộ.
        -- Chạy trong transaction ngoài -> chỉ quay về savepoint nếu transaction còn dùng được;
        -- nếu transaction ngoài đã doomed (XACT_STATE = -1) thì để caller ROLLBACK.
        IF @OwnsTransaction = 1 AND @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        ELSE IF @SavepointCreated = 1 AND XACT_STATE() = 1
            ROLLBACK TRANSACTION sp_XacNhanHoanTap_Savepoint;

        -- Ném lại lỗi gốc, giữ nguyên mã (63001..63005, lỗi ràng buộc, lỗi trigger...).
        THROW;
    END CATCH;
END;
GO