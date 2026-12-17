-- =====================================================================
-- File: 16_trg_HOADON_DaTruKho.sql
-- Mục tiêu: Lớp bảo vệ RB15 (trừ kho đúng một lần) và RB19/RB20 cho HOADON.
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB15, RB19, RB20
-- Trạng thái: OPTIONAL - Bổ sung bảo vệ (SP sp_ThanhToanHoaDon là nơi trừ kho)
-- =====================================================================
-- Sửa 2026-12-17:
--   Bản cũ TỰ TRỪ KHO khi DaTruKho 0 -> 1. Nhưng sp_ThanhToanHoaDon trừ kho
--   rồi mới đặt DaTruKho = 1, nên nếu deploy trigger cũ thì kho bị trừ HAI LẦN
--   (vi phạm chính RB15). Bản mới KHÔNG cập nhật TONKHO; chỉ chặn các thay đổi
--   làm hỏng tính "đúng một lần":
--     1. Không cho DaTruKho quay lại 0 sau khi đã = 1 (tránh trừ kho lần 2).
--     2. Không cho DaTruKho = 1 khi hóa đơn chưa 'Đã thanh toán'.
--     3. RB19: không chuyển trạng thái ngược (Đã thanh toán/Đã hủy -> trạng thái khác).
--     4. RB20: hóa đơn Đã thanh toán không được sửa thuộc tính giao dịch.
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

    -- 1. DaTruKho không được reset 1 -> 0
    IF EXISTS (
        SELECT 1 FROM inserted i JOIN deleted d ON d.MaHD = i.MaHD
        WHERE d.DaTruKho = 1 AND i.DaTruKho = 0
    )
        THROW 61001, N'RB15: Không được đặt lại DaTruKho = 0 cho hóa đơn đã trừ kho.', 1;

    -- 2. DaTruKho = 1 chỉ hợp lệ khi hóa đơn Đã thanh toán
    IF EXISTS (
        SELECT 1 FROM inserted i
        WHERE i.DaTruKho = 1 AND i.TrangThai <> N'Đã thanh toán'
    )
        THROW 61002, N'RB15: DaTruKho = 1 chỉ hợp lệ khi hóa đơn ở trạng thái Đã thanh toán.', 1;

    -- 3. RB19: chỉ cho Chờ thanh toán -> Đã thanh toán / Đã hủy, không chuyển ngược
    IF EXISTS (
        SELECT 1 FROM inserted i JOIN deleted d ON d.MaHD = i.MaHD
        WHERE d.TrangThai IN (N'Đã thanh toán', N'Đã hủy')
          AND i.TrangThai <> d.TrangThai
    )
        THROW 61003, N'RB19: Không được chuyển trạng thái của hóa đơn đã thanh toán/đã hủy.', 1;

    -- 4. RB20: hóa đơn đã thanh toán không được sửa thuộc tính giao dịch
    IF EXISTS (
        SELECT 1 FROM inserted i JOIN deleted d ON d.MaHD = i.MaHD
        WHERE d.TrangThai = N'Đã thanh toán'
          AND (   i.MaHV <> d.MaHV OR i.MaNV <> d.MaNV OR i.MaCN <> d.MaCN
               OR i.NgayLap <> d.NgayLap OR i.GiamGia <> d.GiamGia
               OR i.TongTien <> d.TongTien
               OR ISNULL(i.HinhThucTT, N'') <> ISNULL(d.HinhThucTT, N''))
    )
        THROW 61004, N'RB20: Không được sửa hóa đơn đã thanh toán.', 1;
END;
GO
