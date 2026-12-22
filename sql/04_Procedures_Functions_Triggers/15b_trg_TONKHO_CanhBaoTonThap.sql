-- =====================================================================
-- File: 15b_trg_TONKHO_CanhBaoTonThap.sql
-- Mục tiêu: Trigger cảnh báo tồn kho thấp (RB16)
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB16
-- Trạng thái: SOURCE READY - Deploy khi có ngưỡng từ nhóm
-- =====================================================================
-- Logic:
-- 1. AFTER UPDATE trên TONKHO
-- 2. Khi SoLuongTon <= NguongTonToiThieu VÀ DaCanhBaoTonThap = 0 -> set DaCanhBaoTonThap = 1
-- 3. Khi SoLuongTon > NguongTonToiThieu -> set DaCanhBaoTonThap = 0 (reset)
-- 4. Multi-row support (UPDATE nhiều dòng cùng lúc)
-- 5. Chỉ kích hoạt khi SoLuongTon hoặc NguongTonToiThieu thay đổi
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER TRIGGER dbo.trg_TONKHO_CanhBaoTonThap
ON dbo.TONKHO
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Chỉ xử lý khi SoLuongTon hoặc NguongTonToiThieu thay đổi
    IF NOT UPDATE(SoLuongTon) AND NOT UPDATE(NguongTonToiThieu)
        RETURN;

    -- 1. Cảnh báo mới: SoLuongTon <= NguongTonToiThieu VÀ DaCanhBaoTonThap = 0
    UPDATE t
    SET t.DaCanhBaoTonThap = 1
    FROM dbo.TONKHO t
    JOIN inserted i ON i.MaCN = t.MaCN AND i.MaSP = t.MaSP
    JOIN deleted d ON d.MaCN = t.MaCN AND d.MaSP = t.MaSP
    WHERE t.SoLuongTon <= t.NguongTonToiThieu
      AND t.DaCanhBaoTonThap = 0;

    -- 2. Reset cảnh báo: SoLuongTon > NguongTonToiThieu VÀ DaCanhBaoTonThap = 1
    UPDATE t
    SET t.DaCanhBaoTonThap = 0
    FROM dbo.TONKHO t
    JOIN inserted i ON i.MaCN = t.MaCN AND i.MaSP = t.MaSP
    JOIN deleted d ON d.MaCN = t.MaCN AND d.MaSP = t.MaSP
    WHERE t.SoLuongTon > t.NguongTonToiThieu
      AND t.DaCanhBaoTonThap = 1;
END;
GO