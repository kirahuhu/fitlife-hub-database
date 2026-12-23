-- =====================================================================
-- File: 15d_HangTV_Threshold_Config.sql
-- Mục tiêu: Bảng cấu hình ngưỡng hạng thành viên (RB06)
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB06
-- Trạng thái: ĐÃ CHỐT ngưỡng (D1, 23/12/2026) - có trong deploy_on.sql
-- =====================================================================
-- Mục đích: Cấu hình ngưỡng điểm Silver/Gold/Platinum dựa trên ChiTieuNam
-- Bảng tham chiếu cấu hình (không phải thực thể nghiệp vụ): đổi ngưỡng chỉ cần
-- sửa dữ liệu, không phải sửa code SP.
-- =====================================================================
-- Ngưỡng đã chốt: Silver < 5.000.000 <= Gold < 20.000.000 <= Platinum (VNĐ)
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
        MaxChiTieu   DECIMAL(15,0)   NULL,                 -- Ngưỡng tối đa (inclusive), NULL = vô cực
        MoTa         NVARCHAR(200)   NULL,
        NgayCapNhat  DATETIME2       NOT NULL DEFAULT SYSDATETIME()
    );
END
GO

-- =====================================================================
-- 2. Ngưỡng hạng đã chốt (D1, nhóm chốt 23/12/2026)
--     Silver   : ChiTieuNam < 5.000.000
--     Gold     : 5.000.000 <= ChiTieuNam < 20.000.000
--     Platinum : ChiTieuNam >= 20.000.000
--     MaxChiTieu là cận trên TÍNH CẢ (ChiTieuNam là số nguyên VNĐ, nên
--     <= 4.999.999 tương đương < 5.000.000). Chạy lại sẽ ghi đè về giá trị chốt.
-- =====================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    MERGE dbo.HangTV_Threshold AS t
    USING (VALUES
        (N'Silver',          0,  4999999, N'Silver: chi tiêu 12 tháng dưới 5.000.000 VNĐ'),
        (N'Gold',      5000000, 19999999, N'Gold: chi tiêu 12 tháng từ 5.000.000 đến dưới 20.000.000 VNĐ'),
        (N'Platinum', 20000000,     NULL, N'Platinum: chi tiêu 12 tháng từ 20.000.000 VNĐ trở lên')
    ) AS s (HangTV, MinChiTieu, MaxChiTieu, MoTa)
        ON t.HangTV = s.HangTV
    WHEN MATCHED AND (t.MinChiTieu <> s.MinChiTieu
                      OR ISNULL(t.MaxChiTieu, -1) <> ISNULL(s.MaxChiTieu, -1)
                      OR ISNULL(t.MoTa, N'') <> s.MoTa) THEN
        UPDATE SET MinChiTieu = s.MinChiTieu, MaxChiTieu = s.MaxChiTieu,
                   MoTa = s.MoTa, NgayCapNhat = SYSDATETIME()
    WHEN NOT MATCHED BY TARGET THEN
        INSERT (HangTV, MinChiTieu, MaxChiTieu, MoTa)
        VALUES (s.HangTV, s.MinChiTieu, s.MaxChiTieu, s.MoTa);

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

-- =====================================================================
-- 4. Chuẩn hóa hạng hiện có theo ngưỡng đã chốt (RB03, RB06)
--    Trước 23/12 HangTV không được tự cập nhật nên dữ liệu cũ có thể lệch
--    ngưỡng. Chạy lại không đổi gì nếu đã khớp.
-- =====================================================================
UPDATE hv
SET hv.HangTV = h.HangTV
FROM dbo.HOIVIEN AS hv
CROSS APPLY dbo.fn_GetHangTVByChiTieu(hv.ChiTieuNam) AS h
WHERE hv.HangTV <> h.HangTV;

PRINT CONCAT(N'[OK] 15d_HangTV_Threshold_Config: ngưỡng đã chốt; chuẩn hóa ', @@ROWCOUNT, N' hội viên.');
GO
