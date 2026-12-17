-- =====================================================================
-- File: 18_trg_CHECKIN_KhongSuaLog.sql
-- Mục tiêu: Trigger bảo vệ log CHECKIN không được sửa/xóa MaHV, MaCN, TGVao, CuaKiemSoat
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB35
-- Trạng thái: OPTIONAL - Bảo vệ log bất biến
-- =====================================================================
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
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 59001, N'Không được xóa log check-in.', 1;

    -- 2. Ngăn UPDATE các cột nhạy cảm (chỉ cho phép TGRa)
    IF UPDATE(MaHV) OR UPDATE(MaCN) OR UPDATE(TGVao) OR UPDATE(CuaKiemSoat)
        THROW 59002, N'Không được sửa MaHV, MaCN, TGVao, CuaKiemSoat của log check-in.', 1;

    -- 3. Chỉ cho phép UPDATE TGRa (check-out) - không làm gì thêm
END;
GO