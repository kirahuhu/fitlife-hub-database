-- =====================================================================
-- File: 02_NangCap_SucChua.sql
-- Mục tiêu: Nâng cấp database FitLifeHub ĐÃ CÓ: thêm cột CHINHANH.SucChua để tính
--           tỷ lệ lấp đầy, giữ nguyên dữ liệu.
-- Khi nào dùng: database deploy trước 26/12/2026. Deploy mới bằng deploy_on.sql
--           đã có sẵn cột này, không cần chạy file này.
-- Cách chạy (từ thư mục gốc repo), chạy lại nhiều lần không lỗi:
--   sqlcmd -S localhost -E -C -I -b -f 65001 -i sql/09_Maintenance/02_NangCap_SucChua.sql
--   sqlcmd -S localhost -E -C -I -b -f 65001 -i sql/04_Procedures_Functions_Triggers/26_BaoCao_TongHop.sql
-- Sức chứa là số liệu mẫu: CN001-002: 200, CN003-010: 150, CN011-012: 100 người.
-- =====================================================================
USE FitLifeHub;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
GO
BEGIN TRANSACTION;
IF COL_LENGTH(N'dbo.CHINHANH', N'SucChua') IS NULL
BEGIN
    ALTER TABLE dbo.CHINHANH ADD SucChua INT NULL;
    EXEC (N'UPDATE dbo.CHINHANH
            SET SucChua = CASE WHEN MaCN IN (''CN001'', ''CN002'') THEN 200
                               WHEN MaCN IN (''CN011'', ''CN012'') THEN 100
                               ELSE 150 END;');
    ALTER TABLE dbo.CHINHANH ALTER COLUMN SucChua INT NOT NULL;
END;
IF OBJECT_ID(N'dbo.CK_CHINHANH_SucChua', N'C') IS NULL
    EXEC (N'ALTER TABLE dbo.CHINHANH ADD CONSTRAINT CK_CHINHANH_SucChua CHECK (SucChua > 0);');
COMMIT TRANSACTION;
GO
SELECT MaCN, TenCN, SucChua FROM dbo.CHINHANH ORDER BY MaCN;
PRINT N'[OK] CHINHANH.SucChua đã sẵn sàng. Chạy tiếp 26_BaoCao_TongHop.sql.';
GO
