-- =====================================================================
-- File: Scenario_02_QuanLyNhanSu.sql
-- Scenario ID: UC-02
-- Business Process: Q2 – Quản lý nhân sự
-- Actor: Quản trị nhân sự, Quản lý chi nhánh
-- Mục đích: Tra cứu, quản lý nhân viên, HLV, quản lý CN, lịch sử công tác
-- =====================================================================
-- Required Tables:
--   NHANVIEN, HLV, QUANLYCN, CONGTAC, CHINHANH
-- Relevant Indexes:
--   PK_NHANVIEN (MaNV), UK_NHANVIEN_SoDT (SoDT)
--   PK_HLV (MaNV), IX_HLV_ChuyenMon (ChuyenMon)
--   PK_QUANLYCN (MaNV), UK_QUANLYCN_MaCN (MaCN)
--   PK_CONGTAC (MaNV, MaCN, NgayBD), IX_CONGTAC_NV_Ngay, IX_CONGTAC_CN_Ngay
-- Relevant RB: RB36, RB37, RB38
-- =====================================================================

USE FitLifeHub;
GO

-- =====================================================================
-- 2.1 Tra cứu nhân viên theo mã
-- Input: @MaNV CHAR(10)
-- Output: Thông tin chi tiết NV + vai trò (HLV/QLCN) nếu có
-- =====================================================================
DECLARE @MaNV CHAR(10) = N'NV0001';

SELECT
    nv.MaNV,
    nv.HoTen,
    nv.SoDT,
    nv.ChucVu,
    nv.LuongCoBan,
    CASE WHEN h.MaNV IS NOT NULL THEN N'HLV' ELSE N'' END AS VaiTroHLV,
    h.ChuyenMon,
    h.TyLeHoaHong,
    CASE WHEN q.MaNV IS NOT NULL THEN N'Quản lý CN' ELSE N'' END AS VaiTroQLCN,
    q.MaCN AS MaCNQuanLy
FROM dbo.NHANVIEN nv
LEFT JOIN dbo.HLV h ON h.MaNV = nv.MaNV
LEFT JOIN dbo.QUANLYCN q ON q.MaNV = nv.MaNV
WHERE nv.MaNV = @MaNV;
GO

-- =====================================================================
-- 2.2 Danh sách nhân viên theo chức vụ / chi nhánh quản lý
-- Input: @ChucVu NVARCHAR(30) = NULL, @MaCN_QLCN CHAR(5) = NULL
-- Output: Danh sách NV có phân trang cơ bản
-- =====================================================================
DECLARE @ChucVu NVARCHAR(30) = N'Huấn luyện viên';
DECLARE @MaCN_QLCN CHAR(5) = N'CN001';

SELECT
    nv.MaNV,
    nv.HoTen,
    nv.SoDT,
    nv.ChucVu,
    nv.LuongCoBan,
    h.ChuyenMon,
    h.TyLeHoaHong,
    q.MaCN AS MaCNQuanLy
FROM dbo.NHANVIEN nv
LEFT JOIN dbo.HLV h ON h.MaNV = nv.MaNV
LEFT JOIN dbo.QUANLYCN q ON q.MaNV = nv.MaNV
WHERE (@ChucVu IS NULL OR nv.ChucVu = @ChucVu)
  AND (@MaCN_QLCN IS NULL OR q.MaCN = @MaCN_QLCN)
ORDER BY nv.HoTen
OFFSET 0 ROWS FETCH NEXT 50 ROWS ONLY;
GO

-- =====================================================================
-- 2.3 Lịch sử công tác của một nhân viên
-- Input: @MaNV CHAR(10)
-- Output: Timeline công tác (CN, ngày BD/KT, loại phân công)
-- =====================================================================
DECLARE @MaNV_CT CHAR(10) = N'NV0001';

SELECT
    ct.MaNV,
    nv.HoTen,
    ct.MaCN,
    cn.TenCN,
    ct.NgayBD,
    ct.NgayKT,
    ct.LoaiPhanCong,
    CASE
        WHEN ct.NgayKT IS NULL THEN N'Đang công tác'
        ELSE N'Đã kết thúc'
    END AS TrangThai
FROM dbo.CONGTAC ct
JOIN dbo.NHANVIEN nv ON nv.MaNV = ct.MaNV
JOIN dbo.CHINHANH cn ON cn.MaCN = ct.MaCN
WHERE ct.MaNV = @MaNV_CT
ORDER BY ct.NgayBD DESC;
GO

-- =====================================================================
-- 2.4 Nhân sự đang công tác tại chi nhánh (tại thời điểm)
-- Input: @MaCN CHAR(5), @ThoiDiem DATE = NULL (mặc định hôm nay)
-- Output: Danh sách NV đang công tác tại CN đó
-- =====================================================================
DECLARE @MaCN_CT CHAR(5) = N'CN001';
DECLARE @ThoiDiem_CT DATE = CAST(SYSDATETIME() AS DATE);

SELECT
    ct.MaNV,
    nv.HoTen,
    nv.ChucVu,
    nv.SoDT,
    ct.LoaiPhanCong,
    ct.NgayBD,
    ct.NgayKT
FROM dbo.CONGTAC ct
JOIN dbo.NHANVIEN nv ON nv.MaNV = ct.MaNV
WHERE ct.MaCN = @MaCN_CT
  AND ct.NgayBD <= @ThoiDiem_CT
  AND (ct.NgayKT IS NULL OR ct.NgayKT >= @ThoiDiem_CT)
ORDER BY ct.LoaiPhanCong DESC, nv.HoTen; -- 'Chính' trước 'Kiêm nhiệm'
GO

-- =====================================================================
-- 2.5 Kiểm tra trùng lịch công tác 'Chính' của cùng NV (RB38)
-- Input: @MaNV, @NgayBD, @NgayKT (NULL = vô hạn)
-- Output: 1 nếu trùng, 0 nếu không
-- =====================================================================
DECLARE @MaNV_Check CHAR(10) = N'NV0001';
DECLARE @NgayBD_Check DATE = '2025-01-01';
DECLARE @NgayKT_Check DATE = NULL;

SELECT
    CASE WHEN EXISTS (
        SELECT 1
        FROM dbo.CONGTAC ct
        WHERE ct.MaNV = @MaNV_Check
          AND ct.LoaiPhanCong = N'Chính'
          AND ct.NgayBD <= ISNULL(@NgayKT_Check, '9999-12-31')
          AND ISNULL(ct.NgayKT, '9999-12-31') >= @NgayBD_Check
    ) THEN 1 ELSE 0 END AS CoTrungLich;
GO

-- =====================================================================
-- 2.6 Tra cứu HLV theo chuyên môn
-- Input: @ChuyenMon NVARCHAR(100)
-- Output: Danh sách HLV phù hợp
-- =====================================================================
DECLARE @ChuyenMon NVARCHAR(100) = N'Gym';

SELECT
    h.MaNV,
    nv.HoTen,
    nv.SoDT,
    h.ChuyenMon,
    h.TyLeHoaHong
FROM dbo.HLV h
JOIN dbo.NHANVIEN nv ON nv.MaNV = h.MaNV
WHERE h.ChuyenMon LIKE N'%' + @ChuyenMon + N'%'
ORDER BY h.TyLeHoaHong DESC;
GO

-- =====================================================================
-- Validation Instructions:
-- 1. Chạy từng block riêng biệt
-- 2. Kiểm tra RB36: MaNV unique, SoDT unique, LuongCoBan >= 0, TyLeHoaHong 0-100
-- 2. Kiểm tra RB37: CONGTAC FK đến NHANVIEN/CHINHANH, NgayKT >= NgayBD
-- 3. Kiểm tra RB38: Phân công 'Chính' không trùng [NgayBD, NgayKT]
-- 4. Verify IX_CONGTAC_NV_Ngay, IX_CONGTAC_CN_Ngay support queries
-- =====================================================================