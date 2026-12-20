-- =====================================================================
-- File: 15c_trg_GOIDICHVU_GoiPT.sql
-- Mục tiêu: Trigger đảm bảo gói PT 1-1 có dòng GOIPT, gói khác không có (RB10)
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB10
-- Trạng thái: SOURCE READY - Deployed
-- =====================================================================
-- Logic:
-- 1. Chỉ validate trên UPDATE (INSERT cho phép tạo PT 1-1 trước, SP tạo gói sẽ đảm bảo GOIPT)
-- 2. Gói PT 1-1 PHẢI có dòng trong GOIPT (validate trên UPDATE)
-- 3. Gói KHÔNG phải PT 1-1 KHÔNG được có dòng trong GOIPT
-- 4. Nếu LoaiGoi đổi từ PT 1-1 sang khác -> xóa GOIPT (hoặc THROW tùy policy)
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER TRIGGER dbo.trg_GOIDICHVU_GoiPT
ON dbo.GOIDICHVU
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. Gói PT 1-1 PHẢI có dòng trong GOIPT (kiểm tra trên INSERT và UPDATE)
    IF EXISTS (
        SELECT 1
        FROM inserted i
        WHERE i.LoaiGoi = N'PT 1-1'
          AND NOT EXISTS (
              SELECT 1 FROM dbo.GOIPT gp WHERE gp.MaGoi = i.MaGoi
          )
    )
        THROW 62001, N'Gói PT 1-1 bắt buộc có dòng trong GOIPT (SoBuoiPT > 0).', 1;

    -- 2. Gói KHÔNG phải PT 1-1 KHÔNG được có dòng trong GOIPT
    IF EXISTS (
        SELECT 1
        FROM inserted i
        WHERE i.LoaiGoi <> N'PT 1-1'
          AND EXISTS (
              SELECT 1 FROM dbo.GOIPT gp WHERE gp.MaGoi = i.MaGoi
          )
    )
        THROW 62002, N'Chỉ gói PT 1-1 mới được có dòng trong GOIPT.', 1;

    -- 3. Nếu LoaiGoi đổi từ PT 1-1 sang khác -> xóa GOIPT (hoặc THROW tùy policy)
    --    Đây là UPDATE trên GOIDICHVU, check deleted vs inserted
    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN deleted d ON d.MaGoi = i.MaGoi
        WHERE d.LoaiGoi = N'PT 1-1'
          AND i.LoaiGoi <> N'PT 1-1'
          AND EXISTS (SELECT 1 FROM dbo.GOIPT gp WHERE gp.MaGoi = i.MaGoi)
    )
        THROW 62003, N'Không đổi LoaiGoi từ PT 1-1 sang khác khi vẫn còn GOIPT. Hãy xóa GOIPT trước.', 1;
END;
GO
GO