-- =====================================================================
-- File: 15c_trg_GOIDICHVU_GoiPT.sql
-- Mục tiêu: Trigger đảm bảo gói PT 1-1 có dòng GOIPT, gói khác không có (RB10)
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB10
-- Trạng thái: SOURCE READY - Deployed
-- =====================================================================
-- RB10: Gói LoaiGoi = 'PT 1-1' bắt buộc có đúng một dòng GOIPT (SoBuoiPT > 0);
--       gói không thuộc loại PT 1-1 không có dòng GOIPT.
--
-- Hai trigger:
--   trg_GOIDICHVU_GoiPT (GOIDICHVU, AFTER UPDATE)
--     65003: đổi LoaiGoi từ PT 1-1 sang loại khác khi vẫn còn GOIPT.
--     65001: gói PT 1-1 chưa có GOIPT mà bị UPDATE.
--     65002: gói không phải PT 1-1 nhưng có GOIPT.
--   trg_GOIPT_ChiGoiPT (GOIPT, AFTER INSERT, UPDATE)
--     65004: thêm/sửa dòng GOIPT cho gói không phải PT 1-1.
--
-- Giới hạn (do FK GOIPT -> GOIDICHVU buộc thêm GOIDICHVU trước):
--   - INSERT GOIDICHVU không bị kiểm tra; vế "gói PT 1-1 phải có GOIPT" khi tạo gói
--     do quy trình tạo gói đảm bảo (thêm GOIDICHVU + GOIPT trong cùng giao dịch).
--   - DELETE GOIPT không bị chặn, để còn đổi PT 1-1 -> loại khác
--     (xóa GOIPT rồi mới UPDATE LoaiGoi).
-- Mã 61xxx đã dùng cho trigger 16, 62xxx cho sp_HuyLichPT -> RB10 dùng 65xxx.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER TRIGGER dbo.trg_GOIDICHVU_GoiPT
ON dbo.GOIDICHVU
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Đổi LoaiGoi từ PT 1-1 sang loại khác khi vẫn còn GOIPT
    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN deleted d ON d.MaGoi = i.MaGoi
        WHERE d.LoaiGoi = N'PT 1-1'
          AND i.LoaiGoi <> N'PT 1-1'
          AND EXISTS (SELECT 1 FROM dbo.GOIPT gp WHERE gp.MaGoi = i.MaGoi)
    )
        THROW 65003, N'RB10: Không đổi LoaiGoi từ PT 1-1 sang loại khác khi vẫn còn GOIPT. Hãy xóa GOIPT trước.', 1;

    -- Gói PT 1-1 phải có dòng GOIPT
    IF EXISTS (
        SELECT 1
        FROM inserted i
        WHERE i.LoaiGoi = N'PT 1-1'
          AND NOT EXISTS (SELECT 1 FROM dbo.GOIPT gp WHERE gp.MaGoi = i.MaGoi)
    )
        THROW 65001, N'RB10: Gói PT 1-1 bắt buộc có dòng trong GOIPT (SoBuoiPT > 0).', 1;

    -- Gói không phải PT 1-1 không được có dòng GOIPT
    IF EXISTS (
        SELECT 1
        FROM inserted i
        WHERE i.LoaiGoi <> N'PT 1-1'
          AND EXISTS (SELECT 1 FROM dbo.GOIPT gp WHERE gp.MaGoi = i.MaGoi)
    )
        THROW 65002, N'RB10: Chỉ gói PT 1-1 mới được có dòng trong GOIPT.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_GOIPT_ChiGoiPT
ON dbo.GOIPT
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- RB10: dòng GOIPT chỉ được thuộc gói có LoaiGoi = 'PT 1-1'
    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.GOIDICHVU g ON g.MaGoi = i.MaGoi
        WHERE g.LoaiGoi <> N'PT 1-1'
    )
        THROW 65004, N'RB10: Chỉ gói PT 1-1 mới được có dòng trong GOIPT.', 1;
END;
GO
