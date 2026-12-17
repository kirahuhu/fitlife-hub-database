-- =====================================================================
-- File: 12_trg_LICHHENPT_KhongTrungLich.sql
-- Mục tiêu: Trigger bảo vệ chặn lịch PT chồng lấn khi INSERT/UPDATE trực tiếp.
-- Database: FitLifeHub (SQL Server 2022)
-- Lưu ý: Trigger dùng giả định 60 phút/ buổi do LICHHENPT không có cột thời
--        lượng. SP sp_DatLichPT là lớp chính xác theo @ThoiLuongPhut và
--        sp_getapplock; trigger là lớp bảo vệ cho DML trực tiếp.
-- Trạng thái: SOURCE ONLY — chưa deploy; chờ review/phê duyệt.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER TRIGGER dbo.trg_LICHHENPT_KhongTrungLich
ON dbo.LICHHENPT
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.LICHHENPT l
          ON l.MaPT = i.MaPT
         AND l.MaLH <> i.MaLH
         AND l.TrangThai = N'Đã đặt'
         AND l.NgayGioTap < DATEADD(MINUTE, 60, i.NgayGioTap)
         AND i.NgayGioTap < DATEADD(MINUTE, 60, l.NgayGioTap)
    )
        THROW 56001, N'Lich PT bi chong lan (trigger).', 1;
END;
GO