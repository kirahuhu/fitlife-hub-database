-- =====================================================================
-- File: 16_trg_HOADON_DaTruKho.sql
-- Mục tiêu: Trigger đảm bảo trừ kho đúng 1 lần khi HD chuyển sang 'Đã thanh toán'
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB15
-- Trạng thái: OPTIONAL - Bổ sung bảo vệ (SP đã có DaTruKho flag)
-- =====================================================================
-- Lưu ý: Trigger này là lớp bảo vệ thứ 2 cho RB15.
--        Ngăn chặn trừ kho trùng nếu bypass SP hoặc DaTruKho bị reset sai.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER TRIGGER dbo.trg_HOADON_DaTruKho
ON dbo.HOADON
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Chỉ xử lý khi DaTruKho chuyển từ 0 -> 1 VÀ TrangThai = 'Đã thanh toán'
    IF NOT EXISTS (
        SELECT 1
        FROM inserted i
        JOIN deleted d ON d.MaHD = i.MaHD
        WHERE i.DaTruKho = 1
          AND d.DaTruKho = 0
          AND i.TrangThai = N'Đã thanh toán'
    )
        RETURN;

    -- Multi-row support
    DECLARE @MaHD CHAR(10), @MaCN CHAR(5);

    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
    SELECT i.MaHD, i.MaCN
    FROM inserted i
    JOIN deleted d ON d.MaHD = i.MaHD
    WHERE i.DaTruKho = 1
      AND d.DaTruKho = 0
      AND i.TrangThai = N'Đã thanh toán';

    OPEN cur;
    FETCH NEXT FROM cur INTO @MaHD, @MaCN;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRY
            -- Chỉ trừ kho khi thực sự cần (idempotent guard)
            UPDATE t
            SET t.SoLuongTon = t.SoLuongTon - x.SoLuongYeuCau
            FROM dbo.TONKHO t
            JOIN (
                SELECT d.MaSP, SUM(d.SoLuong) AS SoLuongYeuCau
                FROM dbo.CHITIETBANHANG d
                WHERE d.MaHD = @MaHD AND d.MaSP IS NOT NULL
                GROUP BY d.MaSP
            ) x ON x.MaSP = t.MaSP AND t.MaCN = @MaCN;
        END TRY
        BEGIN CATCH
            THROW;
        END CATCH

        FETCH NEXT FROM cur INTO @MaHD, @MaCN;
    END

    CLOSE cur;
    DEALLOCATE cur;
END;
GO