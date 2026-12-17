-- =====================================================================
-- File: 09_functions.sql
-- Mục tiêu: Function trả quyền check-in và chi nhánh công tác theo thời điểm.
-- Database: FitLifeHub (SQL Server 2022)
-- Trạng thái: SOURCE ONLY — chưa deploy; chờ review/phê duyệt.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

-- fn_KiemTraQuyenCheckIn — RB32
-- Sửa 2026-12-17: bổ sung tham số @MaCN. RB32 yêu cầu "chi nhánh MaCN đang cung cấp
--   dịch vụ của gói đó" (CHINHANH_TIENICH), bản cũ không kiểm tra chi nhánh.
--   Ánh xạ miền: LoaiGoi 'PT 1-1' <-> TienIch 'PT'; các loại khác trùng tên.
--   @MaCN = NULL: bỏ qua kiểm tra chi nhánh (tra cứu quyền chung, không dùng khi check-in).
--   Thay 4 subquery lặp bằng 1 OUTER APPLY TOP(1) (seek IX_DANGKYGOI_*).
CREATE OR ALTER FUNCTION dbo.fn_KiemTraQuyenCheckIn
(
    @MaHV CHAR(10),
    @MaCN CHAR(5),
    @ThoiDiem DATETIME2
)
RETURNS TABLE
AS
RETURN
SELECT
    CASE WHEN g.MaDKG IS NOT NULL THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END AS HasRight,
    g.MaDKG,
    g.MaGoi,
    CASE WHEN g.MaDKG IS NOT NULL THEN N'OK'
         WHEN @MaCN IS NULL THEN N'Không có gói đang hoạt động'
         ELSE N'Không có gói đang hoạt động dùng được tại chi nhánh này' END AS LyDo
FROM (SELECT 1 AS x) AS one
OUTER APPLY (
    SELECT TOP (1) k.MaDKG, k.MaGoi
    FROM dbo.DANGKYGOI k
    JOIN dbo.GOIDICHVU p ON p.MaGoi = k.MaGoi
    WHERE k.MaHV = @MaHV
      AND k.TrangThai = N'Đang hoạt động'
      AND k.NgayBD <= CAST(@ThoiDiem AS DATE)
      AND k.NgayHetHan >= CAST(@ThoiDiem AS DATE)  -- RB32: NgayBD <= TGVao <= NgayHetHan
      AND p.TrangThaiKD = N'Đang kinh doanh'
      AND (@MaCN IS NULL OR EXISTS (
            SELECT 1 FROM dbo.CHINHANH_TIENICH ct
            WHERE ct.MaCN = @MaCN
              AND ct.TienIch = CASE WHEN p.LoaiGoi = N'PT 1-1' THEN N'PT' ELSE p.LoaiGoi END
              AND ct.TrangThai = N'Đang cung cấp'))
    ORDER BY k.NgayBD DESC, k.MaDKG
) AS g;
GO

CREATE OR ALTER FUNCTION dbo.fn_LayChiNhanhTheoThoiDiem
(
    @MaNV CHAR(10),
    @ThoiDiem DATE
)
RETURNS TABLE
AS
RETURN
SELECT TOP (1)
    c.MaCN,
    c.NgayBD,
    c.NgayKT,
    c.LoaiPhanCong
FROM dbo.CONGTAC c
WHERE c.MaNV = @MaNV
  AND c.NgayBD <= @ThoiDiem
  AND (c.NgayKT IS NULL OR c.NgayKT >= @ThoiDiem)
ORDER BY CASE WHEN c.LoaiPhanCong = N'Chính' THEN 0 ELSE 1 END,
         c.NgayBD DESC;
GO