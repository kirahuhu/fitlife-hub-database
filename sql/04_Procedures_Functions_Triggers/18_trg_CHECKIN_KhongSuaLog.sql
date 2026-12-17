-- =====================================================================
-- File: 18_trg_CHECKIN_KhongSuaLog.sql
-- Mục tiêu: Trigger bảo vệ log CHECKIN không được sửa/xóa MaHV, MaCN, TGVao, CuaKiemSoat
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB35
-- Trạng thái: OPTIONAL - Bảo vệ log bất biến
-- =====================================================================
-- Sửa 2026-12-17: bản cũ chặn mọi UPDATE (kể cả check-out) do kiểm tra sai bảng
--   deleted; bổ sung chặn sửa TGRa lần 2 theo RB35.
-- Lưu ý: Trigger này ngăn chặn UPDATE/DELETE trên các cột nhạy cảm của log check-in.
--        Chỉ cho phép UPDATE TGRa (check-out).
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER TRIGGER dbo.trg_CHECKIN_KhongSuaLog
ON dbo.CHECKIN
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. Ngăn DELETE hoàn toàn (log check-in bất biến)
    -- FIX: với UPDATE, bảng deleted CŨNG có dòng (giá trị cũ). Bản cũ kiểm tra
    --      EXISTS(deleted) nên chặn luôn cả check-out. DELETE = có deleted, không có inserted.
    IF EXISTS (SELECT 1 FROM deleted) AND NOT EXISTS (SELECT 1 FROM inserted)
        THROW 59001, N'Không được xóa log check-in.', 1;

    -- 2. Ngăn UPDATE các cột nhạy cảm (chỉ cho phép TGRa)
    IF UPDATE(MaHV) OR UPDATE(MaCN) OR UPDATE(TGVao) OR UPDATE(CuaKiemSoat)
        THROW 59002, N'Không được sửa MaHV, MaCN, TGVao, CuaKiemSoat của log check-in.', 1;

    -- 3. RB35: TGRa chỉ được ghi MỘT LẦN (NULL -> có giá trị)
    IF EXISTS (
        SELECT 1 FROM inserted i JOIN deleted d ON d.MaCheckIn = i.MaCheckIn
        WHERE d.TGRa IS NOT NULL
          AND (i.TGRa IS NULL OR i.TGRa <> d.TGRa)
    )
        THROW 59003, N'RB35: TGRa đã được ghi khi check-out, không được sửa lại.', 1;
END;
GO