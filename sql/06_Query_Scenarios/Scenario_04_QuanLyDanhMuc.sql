-- =====================================================================
-- File: Scenario_04_QuanLyDanhMuc.sql
-- Scenario ID: UC-04
-- Business Process: Q4 – Quản lý danh mục
-- Actor: Quản trị danh mục, NV bán hàng
-- Mục đích: Tra cứu, lọc gói dịch vụ & sản phẩm
-- =====================================================================
-- Required Tables:
--   GOIDICHVU, GOIPT, SANPHAM
-- Relevant Indexes:
--   PK_GOIDICHVU (MaGoi), IX_GOIDICHVU_Loai, IX_GOIDICHVU_TrangThai (filtered)
--   PK_GOIPT (MaGoi)
--   PK_SANPHAM (MaSP), IX_SANPHAM_Loai
-- Relevant RB: RB09, RB10, RB11, RB12
-- =====================================================================

USE FitLifeHub;
GO

-- =====================================================================
-- 4.1 Danh sách gói dịch vụ theo loại & trạng thái
-- Input: @LoaiGoi, @TrangThaiKD
-- Output: Danh sách gói có giá, thời hạn, loại PT (nếu có)
-- =====================================================================
DECLARE @LoaiGoi NVARCHAR(20) = N'PT 1-1';
DECLARE @TrangThaiKD NVARCHAR(20) = N'Đang kinh doanh';

SELECT
    g.MaGoi,
    g.TenGoi,
    g.LoaiGoi,
    g.ThoiHan,
    g.GiaTien,
    g.TrangThaiKD,
    gp.SoBuoiPT
FROM dbo.GOIDICHVU g
LEFT JOIN dbo.GOIPT gp ON gp.MaGoi = g.MaGoi
WHERE (@LoaiGoi IS NULL OR g.LoaiGoi = @LoaiGoi)
  AND (@TrangThaiKD IS NULL OR g.TrangThaiKD = @TrangThaiKD)
ORDER BY g.LoaiGoi, g.GiaTien;
GO

-- =====================================================================
-- 4.2 Chỉ lấy gói đang kinh doanh (dùng filtered index)
-- Output: Chỉ gói TrangThaiKD = 'Đang kinh doanh'
-- =====================================================================
SELECT
    MaGoi,
    TenGoi,
    LoaiGoi,
    ThoiHan,
    GiaTien
FROM dbo.GOIDICHVU
WHERE TrangThaiKD = N'Đang kinh doanh'
ORDER BY LoaiGoi, GiaTien;
GO

-- =====================================================================
-- 4.3 Chi tiết gói PT 1-1 (có số buổi)
-- Output: Chỉ gói PT 1-1 đang KD kèm số buổi PT
-- =====================================================================
SELECT
    g.MaGoi,
    g.TenGoi,
    g.ThoiHan,
    g.GiaTien,
    gp.SoBuoiPT
FROM dbo.GOIDICHVU g
JOIN dbo.GOIPT gp ON gp.MaGoi = g.MaGoi
WHERE g.LoaiGoi = N'PT 1-1'
  AND g.TrangThaiKD = N'Đang kinh doanh'
ORDER BY g.GiaTien;
GO

-- =====================================================================
-- 4.4 Danh sách sản phẩm theo loại & trạng thái
-- Input: @LoaiSP, @TrangThaiKD
-- Output: Sản phẩm kèm giá bán
-- =====================================================================
DECLARE @LoaiSP NVARCHAR(50) = N'Thực phẩm bổ sung';
DECLARE @TrangThaiKD_SP NVARCHAR(20) = N'Đang kinh doanh';

SELECT
    MaSP,
    TenSP,
    LoaiSP,
    GiaBan,
    TrangThaiKD
FROM dbo.SANPHAM
WHERE (@LoaiSP IS NULL OR LoaiSP = @LoaiSP)
  AND (@TrangThaiKD_SP IS NULL OR TrangThaiKD = @TrangThaiKD_SP)
ORDER BY LoaiSP, GiaBan;
GO

-- =====================================================================
-- 4.3 Chỉ lấy sản phẩm đang kinh doanh (dùng filtered index logic)
-- Output: Chỉ SP TrangThaiKD = 'Đang kinh doanh'
-- =====================================================================
SELECT
    MaSP,
    TenSP,
    LoaiSP,
    GiaBan
FROM dbo.SANPHAM
WHERE TrangThaiKD = N'Đang kinh doanh'
ORDER BY LoaiSP, GiaBan;
GO

-- =====================================================================
-- 4.4 Thống kê số lượng gói/SP theo loại
-- Output: LoaiGoi/LoaiSP, số lượng, giá TB, min/max
-- =====================================================================
SELECT
    g.LoaiGoi AS Loai,
    COUNT(*) AS SoLuongGoi,
    AVG(g.GiaTien) AS GiaTB,
    MIN(g.GiaTien) AS GiaMin,
    MAX(g.GiaTien) AS GiaMax
FROM dbo.GOIDICHVU g
WHERE g.TrangThaiKD = N'Đang kinh doanh'
GROUP BY g.LoaiGoi

UNION ALL

SELECT
    s.LoaiSP AS Loai,
    COUNT(*) AS SoLuongSP,
    AVG(s.GiaBan) AS GiaTB,
    MIN(s.GiaBan) AS GiaMin,
    MAX(s.GiaBan) AS GiaMax
FROM dbo.SANPHAM s
WHERE s.TrangThaiKD = N'Đang kinh doanh'
GROUP BY s.LoaiSP
ORDER BY Loai;
GO

-- =====================================================================
-- Validation Instructions:
-- 1. Chạy từng block riêng biệt
-- 2. Verify RB09: MaGoi unique, GiaTien >= 0, LoaiGoi valid, ThoiHan > 0
-- 3. Verify RB10: PT 1-1 có dòng GOIPT (SoBuoiPT > 0), gói khác không
-- 4. Verify RB11: MaSP unique, TenSP/LoaiSP NOT NULL, GiaBan >= 0
-- 5. Verify RB12: TrangThaiKD ∈ {Đang kinh doanh, Ngừng kinh doanh}
-- 6. IX_GOIDICHVU_TrangThai (filtered) should support 4.2
-- 7. IX_GOIDICHVU_Loai, IX_SANPHAM_Loai should support 4.1, 4.4
-- =====================================================================