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

CREATE OR ALTER FUNCTION dbo.fn_KiemTraQuyenCheckIn
(
    @MaHV CHAR(10),
    @ThoiDiem DATETIME2
)
RETURNS TABLE
AS
RETURN
SELECT
    CASE WHEN EXISTS (
        SELECT 1
        FROM dbo.DANGKYGOI k
        JOIN dbo.GOIDICHVU p ON p.MaGoi = k.MaGoi
        WHERE k.MaHV = @MaHV
          AND k.TrangThai = N'Đang hoạt động'
          AND k.NgayBD <= CAST(@ThoiDiem AS DATE)
          AND k.NgayHetHan > CAST(@ThoiDiem AS DATE)
          AND p.TrangThaiKD = N'Đang kinh doanh'
    ) THEN 1 ELSE 0 END AS HasRight,
    (SELECT TOP 1 k.MaDKG
     FROM dbo.DANGKYGOI k
     JOIN dbo.GOIDICHVU p ON p.MaGoi = k.MaGoi
     WHERE k.MaHV = @MaHV
       AND k.TrangThai = N'Đang hoạt động'
       AND k.NgayBD <= CAST(@ThoiDiem AS DATE)
       AND k.NgayHetHan > CAST(@ThoiDiem AS DATE)
       AND p.TrangThaiKD = N'Đang kinh doanh'
     ORDER BY k.NgayBD DESC, k.MaDKG) AS MaDKG,
    (SELECT TOP 1 k.MaGoi
     FROM dbo.DANGKYGOI k
     JOIN dbo.GOIDICHVU p ON p.MaGoi = k.MaGoi
     WHERE k.MaHV = @MaHV
       AND k.TrangThai = N'Đang hoạt động'
       AND k.NgayBD <= CAST(@ThoiDiem AS DATE)
       AND k.NgayHetHan > CAST(@ThoiDiem AS DATE)
       AND p.TrangThaiKD = N'Đang kinh doanh'
     ORDER BY k.NgayBD DESC, k.MaDKG) AS MaGoi,
    CASE WHEN EXISTS (
        SELECT 1
        FROM dbo.DANGKYGOI k
        JOIN dbo.GOIDICHVU p ON p.MaGoi = k.MaGoi
        WHERE k.MaHV = @MaHV
          AND k.TrangThai = N'Đang hoạt động'
          AND k.NgayBD <= CAST(@ThoiDiem AS DATE)
          AND k.NgayHetHan > CAST(@ThoiDiem AS DATE)
          AND p.TrangThaiKD = N'Đang kinh doanh'
    ) THEN N'OK' ELSE N'Không có gói đang hoạt động' END AS LyDo;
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