-- =====================================================================
-- File: 04_Sequences_Extra.sql
-- Mục tiêu: Tạo sequence bổ sung cho mã đăng ký gói (MaDKG) và lịch hẹn PT (MaLH).
-- Database: FitLifeHub (SQL Server 2022)
-- Lưu ý: Đây là sequence công cụ, không phải bảng nghiệp vụ. 16 bảng/RB01-RB38
--        không thay đổi. Sequence không rollback cùng transaction, nên có thể
--        bỏ số khi lỗi; MaDKG/MaLH chỉ cần duy nhất, không cần liên tục.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

IF OBJECT_ID(N'dbo.Seq_MaDKG', N'SQ') IS NULL
BEGIN
    CREATE SEQUENCE dbo.Seq_MaDKG
        START WITH 1
        INCREMENT BY 1
        MINVALUE 1
        MAXVALUE 99999999
        NO CYCLE
        CACHE 50;
    PRINT N'Đã tạo sequence dbo.Seq_MaDKG.';
END
ELSE
BEGIN
    IF EXISTS (
        SELECT 1
        FROM sys.sequences
        WHERE name = N'Seq_MaDKG'
          AND (start_value <> 1
               OR increment <> 1
               OR minimum_value <> 1
               OR maximum_value <> 99999999
               OR is_cycling <> 0)
    )
        THROW 51021, N'dbo.Seq_MaDKG tồn tại nhưng cấu hình không khớp. Xử lý riêng.', 1;
    PRINT N'dbo.Seq_MaDKG đã tồn tại với cấu hình đúng; giữ nguyên.';
END
GO

IF OBJECT_ID(N'dbo.Seq_MaLH', N'SQ') IS NULL
BEGIN
    CREATE SEQUENCE dbo.Seq_MaLH
        START WITH 1
        INCREMENT BY 1
        MINVALUE 1
        MAXVALUE 99999999
        NO CYCLE
        CACHE 50;
    PRINT N'Đã tạo sequence dbo.Seq_MaLH.';
END
ELSE
BEGIN
    IF EXISTS (
        SELECT 1
        FROM sys.sequences
        WHERE name = N'Seq_MaLH'
          AND (start_value <> 1
               OR increment <> 1
               OR minimum_value <> 1
               OR maximum_value <> 99999999
               OR is_cycling <> 0)
    )
        THROW 51022, N'dbo.Seq_MaLH tồn tại nhưng cấu hình không khớp. Xử lý riêng.', 1;
    PRINT N'dbo.Seq_MaLH đã tồn tại với cấu hình đúng; giữ nguyên.';
END
GO