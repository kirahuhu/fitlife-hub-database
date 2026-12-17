-- =====================================================================
-- File: 13_views.sql
-- Mục tiêu: View tra cứu/ báo cáo dùng lại: hội viên + gói đang hoạt động,
--          hóa đơn + thanh toán, thống kê check-in, lịch sử công tác.
-- Database: FitLifeHub (SQL Server 2022)
-- Trạng thái: SOURCE ONLY — chưa deploy; chờ review/phê duyệt.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER VIEW dbo.vw_HoVien_GoiHieuLich
AS
SELECT
    h.MaHV,
    h.HoTen,
    h.SoDT,
    h.Email,
    k.MaDKG,
    k.MaGoi,
    g.TenGoi,
    g.LoaiGoi,
    k.NgayBD,
    k.NgayHetHan,
    k.SoBuoiConLai,
    k.GiaBan,
    k.TrangThai
FROM dbo.HOIVIEN h
LEFT JOIN dbo.DANGKYGOI k
       ON k.MaHV = h.MaHV
      AND k.TrangThai = N'Đang hoạt động'
LEFT JOIN dbo.GOIDICHVU g
       ON g.MaGoi = k.MaGoi;
GO

CREATE OR ALTER VIEW dbo.vw_HoaDon_ThanhToan
AS
SELECT
    h.MaHD,
    h.MaHV,
    iv.HoTen AS HoTenHoiVien,
    h.MaNV,
    n.HoTen AS HoTenNhanVien,
    h.MaCN,
    c.TenCN,
    h.NgayLap,
    h.TongTien,
    h.GiamGia,
    h.HinhThucTT,
    h.TrangThai,
    h.DaTruKho
FROM dbo.HOADON h
LEFT JOIN dbo.HOIVIEN iv ON iv.MaHV = h.MaHV
LEFT JOIN dbo.NHANVIEN n ON n.MaNV = h.MaNV
LEFT JOIN dbo.CHINHANH c ON c.MaCN = h.MaCN;
GO

CREATE OR ALTER VIEW dbo.vw_Checkin_Stats
AS
SELECT
    c.MaCN,
    CAST(c.TGVao AS DATE) AS Ngay,
    DATEPART(HOUR, c.TGVao) AS Gio,
    COUNT_BIG(*) AS SoLanVao,
    SUM(CASE WHEN c.TGRa IS NULL THEN 1 ELSE 0 END) AS SoLanDaVaoChuaRa
FROM dbo.CHECKIN c
GROUP BY c.MaCN, CAST(c.TGVao AS DATE), DATEPART(HOUR, c.TGVao);
GO

CREATE OR ALTER VIEW dbo.vw_LichSuCongTac
AS
SELECT
    ct.MaNV,
    nv.HoTen,
    ct.MaCN,
    cn.TenCN,
    ct.NgayBD,
    ct.NgayKT,
    ct.LoaiPhanCong
FROM dbo.CONGTAC ct
JOIN dbo.NHANVIEN nv ON nv.MaNV = ct.MaNV
LEFT JOIN dbo.CHINHANH cn ON cn.MaCN = ct.MaCN;
GO