-- =====================================================================
-- File: Scenario_03_QuanLyHoiVien.sql
-- Scenario ID: UC-03
-- Business Process: Q3 – Quản lý hội viên
-- Actor: Lễ tân, Quản lý CN, Hội viên (self-service)
-- Mục đích: Tra cứu, lọc, quản lý hồ sơ hội viên, gói, điểm, hạng
-- =====================================================================
-- Required Tables:
--   HOIVIEN, DANGKYGOI, GOIDICHVU, GOIPT
-- Relevant Indexes:
--   PK_HOIVIEN (MaHV), UK_HOIVIEN_SoDT, UK_HOIVIEN_CCCD, UK_HOIVIEN_MaThe
--   IX_HOIVIEN_HangTV (HangTV INCLUDE MaHV,DiemLoyalty,ChiTieuNam)
--   PK_DANGKYGOI (MaDKG), IX_DANGKYGOI_HV (MaHV INCLUDE...), IX_DANGKYGOI_TrangThai (filtered)
-- Relevant RB: RB01-RB06, RB23, RB24
-- =====================================================================

USE FitLifeHub;
GO

-- =====================================================================
-- 3.1 Tra cứu hội viên theo định danh (MaHV/SoDT/CCCD/MaThe)
-- Input: Một trong @MaHV/@SoDT/@CCCD/@MaThe
-- Output: Hồ sơ HV + gói đang hoạt động (view)
-- =====================================================================
DECLARE @MaHV CHAR(10) = N'HV0001';
-- DECLARE @SoDT VARCHAR(10) = N'0920000001';
-- DECLARE @CCCD CHAR(12) = N'001000000001';
-- DECLARE @MaThe VARCHAR(20) = N'MT0000000001';

SELECT * FROM dbo.vw_HoVien_GoiHieuLich
WHERE MaHV = @MaHV;
-- WHERE SoDT = @SoDT;
-- WHERE CCCD = @CCCD;
-- WHERE MaThe = @MaThe;
GO

-- =====================================================================
-- 3.2 Danh sách hội viên theo hạng / trạng thái / chi nhánh đăng ký
-- Input: @HangTV, @TrangThaiHV, @MaCN (qua DKG)
-- Output: Danh sách HV có phân trang
-- =====================================================================
DECLARE @HangTV VARCHAR(10) = N'Gold';
DECLARE @TrangThaiHV NVARCHAR(20) = N'Đang hoạt động';

SELECT
    hv.MaHV,
    hv.HoTen,
    hv.SoDT,
    hv.Email,
    hv.HangTV,
    hv.DiemLoyalty,
    hv.ChiTieuNam,
    hv.TrangThai,
    hv.NgayDangKy,
    dk.MaDKG,
    dk.MaGoi,
    g.TenGoi,
    dk.TrangThai AS TrangThaiDKG,
    dk.SoBuoiConLai
FROM dbo.HOIVIEN hv
LEFT JOIN dbo.DANGKYGOI dk
       ON dk.MaHV = hv.MaHV
      AND dk.TrangThai = N'Đang hoạt động'
LEFT JOIN dbo.GOIDICHVU g ON g.MaGoi = dk.MaGoi
WHERE (@HangTV IS NULL OR hv.HangTV = @HangTV)
  AND (@TrangThaiHV IS NULL OR hv.TrangThai = @TrangThaiHV)
ORDER BY hv.HangTV DESC, hv.DiemLoyalty DESC
OFFSET 0 ROWS FETCH NEXT 50 ROWS ONLY;
GO

-- =====================================================================
-- 3.3 Chi tiết gói đang hoạt động của hội viên
-- Input: @MaHV CHAR(10)
-- Output: Tất cả DKG (đang HD/hết hạn) + số buổi PT còn lại
-- =====================================================================
DECLARE @MaHV_Detail CHAR(10) = N'HV0001';

SELECT
    dk.MaDKG,
    dk.MaGoi,
    g.TenGoi,
    g.LoaiGoi,
    g.ThoiHan,
    dk.NgayBD,
    dk.NgayHetHan,
    dk.SoBuoiConLai,
    dk.GiaBan,
    dk.TrangThai,
    CASE
        WHEN g.LoaiGoi = N'PT 1-1' AND dk.SoBuoiConLai IS NOT NULL
        THEN dk.SoBuoiConLai
        ELSE NULL
    END AS BuoiPTConLai
FROM dbo.DANGKYGOI dk
JOIN dbo.GOIDICHVU g ON g.MaGoi = dk.MaGoi
WHERE dk.MaHV = @MaHV_Detail
ORDER BY dk.NgayBD DESC;
GO

-- =====================================================================
-- 3.4 Hội viên sắp hết hạn gói (trong 7 ngày)
-- Output: HV, gói, ngày hết hạn, số ngày còn lại
-- =====================================================================
SELECT
    hv.MaHV,
    hv.HoTen,
    hv.SoDT,
    dk.MaDKG,
    g.TenGoi,
    dk.NgayHetHan,
    DATEDIFF(DAY, CAST(SYSDATETIME() AS DATE), dk.NgayHetHan) AS NgayConLai
FROM dbo.HOIVIEN hv
JOIN dbo.DANGKYGOI dk ON dk.MaHV = hv.MaHV
JOIN dbo.GOIDICHVU g ON g.MaGoi = dk.MaGoi
WHERE dk.TrangThai = N'Đang hoạt động'
  AND dk.NgayHetHan BETWEEN CAST(SYSDATETIME() AS DATE) AND DATEADD(DAY, 7, CAST(SYSDATETIME() AS DATE))
  AND hv.TrangThai = N'Đang hoạt động'
ORDER BY dk.NgayHetHan;
GO

-- =====================================================================
-- 3.5 Thống kê hội viên theo hạng thành viên
-- Output: Hạng, số lượng HV, tổng điểm TB, tổng chi tiêu TB
-- =====================================================================
SELECT
    hv.HangTV,
    COUNT(*) AS SoLuongHV,
    AVG(CAST(hv.DiemLoyalty AS FLOAT)) AS DiemTB,
    AVG(CAST(hv.ChiTieuNam AS FLOAT)) AS ChiTieuNamTB
FROM dbo.HOIVIEN hv
WHERE hv.TrangThai = N'Đang hoạt động'
GROUP BY hv.HangTV
ORDER BY
    CASE hv.HangTV WHEN N'Platinum' THEN 3 WHEN N'Gold' THEN 2 ELSE 1 END DESC;
GO

-- =====================================================================
-- 3.6 Tra cứu gói PT 1-1 của HV (để đặt lịch)
-- Input: @MaHV
-- Output: DKG loại PT 1-1 đang HD, còn buổi, MaPT (nếu đã gán)
-- =====================================================================
DECLARE @MaHV_PT CHAR(10) = N'HV0001';

SELECT
    dk.MaDKG,
    dk.MaGoi,
    g.TenGoi,
    dk.SoBuoiConLai,
    gp.SoBuoiPT AS SoBuoiGoi
FROM dbo.DANGKYGOI dk
JOIN dbo.GOIDICHVU g ON g.MaGoi = dk.MaGoi
JOIN dbo.GOIPT gp ON gp.MaGoi = dk.MaGoi
WHERE dk.MaHV = @MaHV_PT
  AND dk.TrangThai = N'Đang hoạt động'
  AND g.LoaiGoi = N'PT 1-1'
  AND dk.NgayHetHan > CAST(SYSDATETIME() AS DATE)
  AND dk.SoBuoiConLai > 0;
GO

-- =====================================================================
-- Validation Instructions:
-- 1. Chạy từng block riêng biệt
-- 2. Verify RB01: MaHV unique, HoTen/SoDT NOT NULL, SoDT 10 digits
-- 2. Verify RB02: SoDT/CCCD/MaThe UNIQUE, NOT NULL
-- 3. Verify RB03: HangTV ∈ {Silver, Gold, Platinum}
-- 4. Verify RB04: DiemLoyalty/ChiTieuNam consistency (via sp_ThanhToanHoaDon)
-- 5. Verify RB06: HangTV threshold (pending approval)
-- 6. Verify RB23: DKG chỉ kích hoạt khi HD Đã TT, NgayHetHan > NgayBD
-- 7. Verify RB24: Gói mới nối tiếp sau gói cũ (pending trigger)
-- 8. IX_HOIVIEN_HangTV should support query 3.5
-- 8. IX_DANGKYGOI_HV, IX_DANGKYGOI_TrangThai should support 3.1-3.4
-- =====================================================================