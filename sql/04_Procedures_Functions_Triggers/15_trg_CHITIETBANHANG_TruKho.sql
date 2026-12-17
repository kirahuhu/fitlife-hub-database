-- =====================================================================
-- File: 15_trg_CHITIETBANHANG_TruKho.sql
-- Mục tiêu: Trigger kiểm tra tồn kho trước INSERT/UPDATE CHITIETBANHANG
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB13, RB14
-- Trạng thái: OPTIONAL - Bổ sung lớp bảo vệ thêm (SP đã có early check)
-- =====================================================================
-- Lưu ý: Trigger này là lớp bảo vệ thứ 2 (SP sp_LapHoaDon đã có early check).
--        Trigger xử lý multi-row INSERT/UPDATE.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER TRIGGER dbo.trg_CHITIETBANHANG_TruKho
ON dbo.CHITIETBANHANG
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Chỉ kiểm tra khi có dòng sản phẩm (MaSP NOT NULL)
    IF NOT EXISTS (SELECT 1 FROM inserted WHERE MaSP IS NOT NULL)
        RETURN;

    -- Kiểm tra tồn kho cho từng sản phẩm trong inserted
    -- Cần join với HOADON để lấy MaCN
    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.HOADON h ON h.MaHD = i.MaHD
        WHERE i.MaSP IS NOT NULL
          AND NOT EXISTS (
              SELECT 1
              FROM dbo.TONKHO t
              WHERE t.MaCN = h.MaCN
                AND t.MaSP = i.MaSP
                AND t.SoLuongTon >= i.SoLuong
          )
    )
        THROW 57001, N'Tồn kho không đủ cho sản phẩm khi thêm/sửa chi tiết hóa đơn.', 1;
END;
GO