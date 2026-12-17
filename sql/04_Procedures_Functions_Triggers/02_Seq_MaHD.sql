-- =====================================================================
-- File: 02_Seq_MaHD.sql
-- Mục tiêu: Tạo sequence dbo.Seq_MaHD để sinh mã hóa đơn an toàn khi nhiều
--          nhân viên lập hóa đơn đồng thời.
-- Database: FitLifeHub (SQL Server 2022)
-- Trạng thái: SOURCE ONLY — chưa deploy; chờ review/phê duyệt.
-- =====================================================================
-- Quy tắc:
--   - START WITH 1, INCREMENT BY 1, MINVALUE 1, MAXVALUE 99999999, NO CYCLE.
--   - MaHD = N'HD' + 8 chữ số (vd: HD00000001), đúng CHAR(10).
--   - Không dùng SELECT MAX(MaHD) + 1 (dễ trùng khi đồng thời).
--   - Sequence không rollback cùng transaction, nên có thể bỏ số khi lỗi;
--     điều này chấp nhận được vì MaHD không cần liên tục, chỉ cần duy nhất.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

IF OBJECT_ID(N'dbo.Seq_MaHD', N'SQ') IS NULL
BEGIN
    CREATE SEQUENCE dbo.Seq_MaHD
        START WITH 1
        INCREMENT BY 1
        MINVALUE 1
        MAXVALUE 99999999
        NO CYCLE
        CACHE 50;

    PRINT N'Đã tạo sequence dbo.Seq_MaHD.';
END
ELSE
BEGIN
    IF EXISTS (
        SELECT 1
        FROM sys.sequences
        WHERE name = N'Seq_MaHD'
          AND (start_value <> 1
               OR increment <> 1
               OR maximum_value <> 99999999
               OR is_cycling <> 0)
    )
        THROW 51020, N'dbo.Seq_MaHD tồn tại nhưng cấu hình không khớp (START 1, INCREMENT 1, MAX 99999999, NO CYCLE). Xử lý riêng.', 1;

    PRINT N'dbo.Seq_MaHD đã tồn tại với cấu hình đúng; giữ nguyên.';
END
GO