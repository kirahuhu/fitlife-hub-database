-- =====================================================================
-- File: Scenario_01_QuanLyChiNhanh.sql
-- Scenario ID: UC-01
-- Business Process: Q1 – Quản lý chi nhánh
-- Actor: Quản lý hệ thống, Quản lý chi nhánh
-- Mục đích: Tra cứu, lọc, thống kê thông tin chi nhánh và tiện ích
-- =====================================================================
-- Required Tables:
--   CHINHANH, CHINHANH_TIENICH
-- Relevant Indexes:
--   PK_CHINHANH (MaCN), PK_CHINHANH_TIENICH (MaCN, TienIch)
--   IX_GOIDICHVU_TrangThai (filtered) – nếu mở rộng tra gói theo CN
-- Relevant RB: RB07, RB08
-- =====================================================================

USE FitLifeHub;
GO

-- =====================================================================
-- 1.1 Tra cứu chi nhánh theo mã
-- Input: @MaCN CHAR(5)
-- Output: Thông tin chi tiết chi nhánh + danh sách tiện ích đang cung cấp
-- =====================================================================
DECLARE @MaCN CHAR(5) = N'CN001';

SELECT
    c.MaCN,
    c.TenCN,
    c.DiaChi,
    c.SoDT,
    c.GioMo,
    c.GioDong,
    c.TrangThai,
    STRING_AGG(ct.TienIch, N', ') AS DanhSachTienIch
FROM dbo.CHINHANH c
LEFT JOIN dbo.CHINHANH_TIENICH ct
       ON ct.MaCN = c.MaCN
      AND ct.TrangThai = N'Đang cung cấp'
WHERE c.MaCN = @MaCN
GROUP BY c.MaCN, c.TenCN, c.DiaChi, c.SoDT, c.GioMo, c.GioDong, c.TrangThai;
GO

-- =====================================================================
-- 1.2 Danh sách chi nhánh theo trạng thái + số tiện ích
-- Input: @TrangThai NVARCHAR(20) = NULL (tất cả)
-- Output: Danh sách chi nhánh kèm số lượng tiện ích đang cung cấp
-- =====================================================================
DECLARE @TrangThai NVARCHAR(20) = N'Đang hoạt động';

SELECT
    c.MaCN,
    c.TenCN,
    c.DiaChi,
    c.SoDT,
    c.GioMo,
    c.GioDong,
    c.TrangThai,
    COUNT(ct.TienIch) AS SoLuongTienIch
FROM dbo.CHINHANH c
LEFT JOIN dbo.CHINHANH_TIENICH ct
       ON ct.MaCN = c.MaCN
      AND ct.TrangThai = N'Đang cung cấp'
WHERE (@TrangThai IS NULL OR c.TrangThai = @TrangThai)
GROUP BY c.MaCN, c.TenCN, c.DiaChi, c.SoDT, c.GioMo, c.GioDong, c.TrangThai
ORDER BY c.TenCN;
GO

-- =====================================================================
-- 1.3 Thống kê tiện ích phổ biến theo chi nhánh
-- Output: Mỗi tiện ích - số chi nhánh cung cấp, trạng thái cung cấp
-- =====================================================================
SELECT
    ct.TienIch,
    COUNT(DISTINCT ct.MaCN) AS SoChiNhanhCungCap,
    STRING_AGG(c.TenCN, N', ') AS ChiNhanhCungCap
FROM dbo.CHINHANH_TIENICH ct
JOIN dbo.CHINHANH c ON c.MaCN = ct.MaCN
WHERE ct.TrangThai = N'Đang cung cấp'
  AND c.TrangThai = N'Đang hoạt động'
GROUP BY ct.TienIch
ORDER BY SoChiNhanhCungCap DESC;
GO

-- =====================================================================
-- 1.4 Tra cứu chi nhánh theo tiện ích cụ thể
-- Input: @TienIch NVARCHAR(30)
-- Output: Danh sách chi nhánh cung cấp tiện ích đó
-- =====================================================================
DECLARE @TienIch NVARCHAR(30) = N'PT';

SELECT
    c.MaCN,
    c.TenCN,
    c.DiaChi,
    c.SoDT,
    c.GioMo,
    c.GioDong
FROM dbo.CHINHANH c
JOIN dbo.CHINHANH_TIENICH ct ON ct.MaCN = c.MaCN
WHERE ct.TienIch = @TienIch
  AND ct.TrangThai = N'Đang cung cấp'
  AND c.TrangThai = N'Đang hoạt động'
ORDER BY c.TenCN;
GO

-- =====================================================================
-- 1.5 Kiểm tra giờ mở cửa tại thời điểm cụ thể
-- Input: @MaCN CHAR(5), @ThoiDiem DATETIME2
-- Output: Có đang mở cửa không (1/0)
-- =====================================================================
DECLARE @MaCN_Check CHAR(5) = N'CN001';
DECLARE @ThoiDiem_Check DATETIME2 = '2026-12-17 07:30:00';

SELECT
    c.MaCN,
    c.TenCN,
    c.GioMo,
    c.GioDong,
    CASE
        WHEN CAST(@ThoiDiem_Check AS TIME) >= c.GioMo
         AND CAST(@ThoiDiem_Check AS TIME) < c.GioDong
        THEN 1 ELSE 0 END AS DangMoCua
FROM dbo.CHINHANH c
WHERE c.MaCN = @MaCN_Check
  AND c.TrangThai = N'Đang hoạt động';
GO

-- =====================================================================
-- Validation Instructions:
-- 1. Chạy từng block riêng biệt (GO separator)
-- 2. Kiểm tra output khớp với dữ liệu seed (12 CN, 60 tiện ích)
-- 3. Verify RB07: MaCN unique, TenCN/DiaChi/SoDT NOT NULL, GioDong > GioMo
-- 4. Verify RB08: TienIch ∈ {Gym, Yoga, GroupX, PT, Spa/Sauna, Cửa hàng bán lẻ}
-- =====================================================================