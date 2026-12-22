-- =====================================================================
-- File: 15d_HangTV_Threshold_Config.sql
-- Mục tiêu: Bảng cấu hình ngưỡng hạng thành viên (RB06)
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB06
-- Trạng thái: SOURCE READY - Configurable thresholds with safe defaults
-- =====================================================================
-- Mục đích: Cấu hình ngưỡng điểm Silver/Gold/Platinum dựa trên ChiTieuNam
-- An toàn: Default an toàn, CẦN NHÓM XÁC NHẬN ngưỡng chính thức trước production
-- =====================================================================
-- Mặc định AN TOÀN (CHƯA CHỐT):
--     Silver:    0 - 4,999,999 VNĐ
--     Gold:      5,000,000 - 19,999,999 VNĐ
--     Platinum:  >= 20,000,000 VNĐ
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

-- =====================================================================
-- 1. Bảng cấu hình ngưỡng hạng thành viên
-- =====================================================================
IF OBJECT_ID(N'dbo.HangTV_Threshold', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.HangTV_Threshold (
        HangTV       VARCHAR(10)     NOT NULL PRIMARY KEY, -- Silver, Gold, Platinum
        MinChiTieu   DECIMAL(15,0)   NOT NULL,             -- Ngưỡng tối thiểu (inclusive)
        MaxChiTieu   DECIMAL(15,0)   NULL,                 -- Ngưỡng tối đa (exclusive), NULL = vô cực
        MoTa         NVARCHAR(200)   NULL,
        NgayCapNhat  DATETIME2       NOT NULL DEFAULT SYSDATETIME()
    );
END
GO

-- =====================================================================
-- 2. Seed dữ liệu mặc định (An toàn: Silver < Gold < Platinum)
--     Mặc định: Silver 0-4,999,999 | Gold 5,000,000-19,999,999 | Platinum >= 20,000,000
--     CẢNH BÁO: Đây là giá trị mặc định AN TOÀN, CẦN NHÓM XÁC NHẬN ngưỡng chính thức!
-- =====================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    -- Silver: 0 - 4,999,999
    IF NOT EXISTS (SELECT 1 FROM dbo.HangTV_Threshold WHERE HangTV = N'Silver')
    BEGIN
        INSERT INTO dbo.HangTV_Threshold (HangTV, MinChiTieu, MaxChiTieu, MoTa)
        VALUES (N'Silver', 0, 4999999, N'Hạng Silver mặc định (0 - 4.999.999 VNĐ) - CẦN XÁC NHẬN');
    END

    -- Gold: 5.000.000 - 19.999.999
    IF NOT EXISTS (SELECT 1 FROM dbo.HangTV_Threshold WHERE HangTV = N'Gold')
    BEGIN
        INSERT INTO dbo.HangTV_Threshold (HangTV, MinChiTieu, MaxChiTieu, MoTa)
        VALUES (N'Gold', 5000000, 19999999, N'Hạng Gold mặc định (5.000.000 - 19.999.999 VNĐ) - CẦN XÁC NHẬN');
    END

    -- Platinum: >= 20.000.000
    IF NOT EXISTS (SELECT 1 FROM dbo.HangTV_Threshold WHERE HangTV = N'Platinum')
    BEGIN
        INSERT INTO dbo.HangTV_Threshold (HangTV, MinChiTieu, MaxChiTieu, MoTa)
        VALUES (N'Platinum', 20000000, NULL, N'Hạng Platinum mặc định (>= 20.000.000 VNĐ) - CẦN XÁC NHẬN');
    END

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- 3. Function xác định hạng thành viên dựa trên ChiTieuNam
-- =====================================================================
CREATE OR ALTER FUNCTION dbo.fn_GetHangTVByChiTieu
(
    @ChiTieuNam DECIMAL(15,0)
)
RETURNS TABLE
AS RETURN
SELECT TOP (1) HangTV
FROM dbo.HangTV_Threshold
WHERE @ChiTieuNam >= MinChiTieu
  AND (MaxChiTieu IS NULL OR @ChiTieuNam <= MaxChiTieu)
ORDER BY MinChiTieu;
GO