-- =====================================================================
-- File: 19_trg_DANGKYGOI_KiemTraHD.sql
-- Mục tiêu: Trigger đảm bảo MaHV trong DANGKYGOI khớp với MaHV trong HOADON tham chiếu
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB23 (consistency)
-- Trạng thái: OPTIONAL - Bổ sung bảo vệ (SP đã có check, nhưng trigger là lớp 2)
-- =====================================================================
-- Lưu ý: Đảm bảo tính nhất quán MaHV giữa DKG và HD tham chiếu.
--        Cần UNIQUE(MaHD, MaHV) trên HOADON để FK ghép hoạt động (pending approval).
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER TRIGGER dbo.trg_DANGKYGOI_KiemTraHD
ON dbo.DANGKYGOI
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiểm tra MaHV trong DKG khớp với MaHV trong HD tham chiếu
    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.HOADON h ON h.MaHD = i.MaHD
        WHERE i.MaHV <> h.MaHV
    )
        THROW 60001, N'MaHV trong DANGKYGOI không khớp MaHV trong HOADON tham chiếu.', 1;
END;
GO