-- =====================================================================
-- File: Scenario_10_ThongKe_BaoCao.sql
-- Scenario ID: UC-10
-- Business Process: Q10 – Thống kê và báo cáo
-- Actor: Ban giám đốc, Quản lý CN
-- Mục đích: Doanh thu, hiệu suất PT, hoa hồng, lịch sử công tác, tỷ lệ lấp đầy
-- =====================================================================
-- Required Tables:
--   HOADON, CHITIETBANHANG, SANPHAM, GOIDICHVU, LICHHENPT, HLV, CONGTAC, NHANVIEN, CHINHANH, CHECKIN
-- Relevant Views: vw_HoaDon_ThanhToan, vw_Checkin_Stats, vw_LichSuCongTac
-- Relevant Functions: fn_LayChiNhanhTheoThoiDiem
-- Relevant Indexes: IX_HOADON_NgayLap, IX_HOADON_TrangThai (filtered), IX_CTBH_HD, IX_LICHHENPT_PT, IX_CONGTAC_NV_Ngay, CI_CHECKIN_TGVao (partitioned)
-- Relevant RB: RB05, RB06, RB28, RB30, RB31, RB36, RB37, RB38
-- =====================================================================

USE FitLifeHub;
GO

-- =====================================================================
-- 10.1 Doanh thu theo chi nhánh & tháng (Q10 core)
-- Input: @TuNgay, @DenNgay
-- Output: MaCN, TenCN, Nam, Thang, DoanhThu, SoHoaDon
-- =====================================================================
DECLARE @TuNgay_Rev DATE = '2026-01-01';
DECLARE @DenNgay_Rev DATE = '2026-12-31';

SELECT
    h.MaCN,
    c.TenCN,
    YEAR(h.NgayLap) AS Nam,
    MONTH(h.NgayLap) AS Thang,
    COUNT(*) AS SoHoaDon,
    SUM(h.TongTien) AS DoanhThu
FROM dbo.HOADON h
JOIN dbo.CHINHANH c ON c.MaCN = h.MaCN
WHERE h.NgayLap >= @TuNgay_Rev
  AND h.NgayLap <= @DenNgay_Rev
  AND h.TrangThai = N'Đã thanh toán'
GROUP BY h.MaCN, c.TenCN, YEAR(h.NgayLap), MONTH(h.NgayLap)
ORDER BY Nam, Thang, h.MaCN;
GO

-- =====================================================================
-- 10.2 Doanh thu theo loại gói / sản phẩm
-- Output: Loai, TenGoi/TenSP, SoLuongBan, DoanhThu
-- =====================================================================
SELECT
    g.LoaiGoi AS Loai,
    g.TenGoi AS Ten,
    SUM(d.SoLuong) AS SoLuongBan,
    SUM(d.SoLuong * d.DonGia) AS DoanhThu
FROM dbo.HOADON h
JOIN dbo.CHITIETBANHANG d ON d.MaHD = h.MaHD
JOIN dbo.GOIDICHVU g ON g.MaGoi = d.MaGoi
WHERE h.TrangThai = N'Đã thanh toán'
  AND d.MaGoi IS NOT NULL
GROUP BY g.LoaiGoi, g.TenGoi

UNION ALL

SELECT
    s.LoaiSP AS Loai,
    s.TenSP AS Ten,
    SUM(d.SoLuong) AS SoLuongBan,
    SUM(d.SoLuong * d.DonGia) AS DoanhThu
FROM dbo.HOADON h
JOIN dbo.CHITIETBANHANG d ON d.MaHD = h.MaHD
JOIN dbo.SANPHAM s ON s.MaSP = d.MaSP
WHERE h.TrangThai = N'Đã thanh toán'
  AND d.MaSP IS NOT NULL
GROUP BY s.LoaiSP, s.TenSP
ORDER BY DoanhThu DESC;
GO

-- =====================================================================
-- 10.3 Hiệu suất PT: Số buổi, điểm TB, hoa hồng theo PT
-- Input: @TuNgay, @DenNgay
-- Output: MaPT, TenPT, SoBuoiHoanThanh, DiemTB, TongHoaHong
-- Logic: Hoa hồng tính theo CN thực tế tại thời điểm dạy (CONGTAC)
-- =====================================================================
DECLARE @TuNgay_PT DATE = '2026-01-01';
DECLARE @DenNgay_PT DATE = '2026-12-31';

SELECT
    lh.MaPT,
    pt.HoTen AS TenPT,
    COUNT(*) AS SoBuoiHoanThanh,
    AVG(CAST(lh.DiemDanhGia AS FLOAT)) AS DiemTB,
    SUM(
        lh.DiemDanhGia *  -- Giả sử hoa hồng tính theo điểm * tỷ lệ (demo)
        ISNULL(hl.TyLeHoaHong, 0) / 100.0 *
        ISNULL(gp.SoBuoiPT, 1) *  -- Giả định giá/buổi
        100000  -- Base amount demo
    ) AS TongHoaHong_UocTinh
FROM dbo.LICHHENPT lh
JOIN dbo.NHANVIEN pt ON pt.MaNV = lh.MaPT
JOIN dbo.HLV hl ON hl.MaNV = lh.MaPT
LEFT JOIN dbo.GOIPT gp ON gp.MaGoi = (
    SELECT TOP 1 dk.MaGoi FROM dbo.DANGKYGOI dk WHERE dk.MaDKG = lh.MaDKG
)
WHERE lh.TrangThai = N'Đã hoàn thành'
  AND CAST(lh.NgayGioTap AS DATE) BETWEEN @TuNgay_PT AND @DenNgay_PT
GROUP BY lh.MaPT, pt.HoTen
ORDER BY TongHoaHong_UocTinh DESC;
GO

-- =====================================================================
-- 10.4 Hoa hồng chính xác theo CN tại thời điểm dạy (dùng fn_LayChiNhanhTheoThoiDiem)
-- Mỗi buổi PT: xác định CN công tác của PT tại NgayGioTap -> tính hoa hồng theo CN đó
-- =====================================================================
SELECT
    lh.MaLH,
    lh.MaPT,
    pt.HoTen AS TenPT,
    lh.NgayGioTap,
    ct.MaCN AS MaCN_CongTac,
    cn.TenCN AS TenCN_CongTac,
    ct.LoaiPhanCong,
    hl.TyLeHoaHong,
    -- Tính hoa hồng: Giá gói PT * TyLeHoaHong / 100 / SoBuoiPT (nếu có)
    CASE
        WHEN gp.SoBuoiPT > 0 THEN
            dk.GiaBan * hl.TyLeHoaHong / 100.0 / gp.SoBuoiPT
        ELSE 0
    END AS HoaHong_MoiBuoi
FROM dbo.LICHHENPT lh
JOIN dbo.NHANVIEN pt ON pt.MaNV = lh.MaPT
JOIN dbo.HLV hl ON hl.MaNV = lh.MaPT
JOIN dbo.DANGKYGOI dk ON dk.MaDKG = lh.MaDKG
JOIN dbo.GOIDICHVU g ON g.MaGoi = dk.MaGoi
LEFT JOIN dbo.GOIPT gp ON gp.MaGoi = g.MaGoi
OUTER APPLY dbo.fn_LayChiNhanhTheoThoiDiem(lh.MaPT, CAST(lh.NgayGioTap AS DATE)) ct
LEFT JOIN dbo.CHINHANH cn ON cn.MaCN = ct.MaCN
WHERE lh.TrangThai = N'Đã hoàn thành'
  AND CAST(lh.NgayGioTap AS DATE) BETWEEN '2026-01-01' AND '2026-12-31'
ORDER BY lh.NgayGioTap;
GO

-- =====================================================================
-- 10.5 Lịch sử công tác nhân viên (dùng view)
-- Input: @MaNV hoặc @MaCN
-- =====================================================================
SELECT * FROM dbo.vw_LichSuCongTac
WHERE MaNV = N'NV0001'
ORDER BY NgayBD DESC;
GO

-- =====================================================================
-- 10.6 Lượt check-in và tỷ lệ lấp đầy theo khung giờ hôm nay
-- Tỷ lệ lấp đầy (%) = lượt check-in trong giờ / CHINHANH.SucChua * 100
-- =====================================================================
DECLARE @HomNay DATE = CAST(SYSDATETIME() AS DATE);
EXEC dbo.sp_BaoCao_CheckInKhungGio @TuNgay = @HomNay, @DenNgay = @HomNay;

-- Số người đang có mặt trong phòng lúc này
SELECT cn.MaCN, cn.TenCN, COUNT(c.MaHV) AS DangTrongPhong, cn.SucChua,
       CAST(COUNT(c.MaHV) * 100.0 / cn.SucChua AS DECIMAL(9,2)) AS TyLeLapDayHienTai
FROM dbo.CHINHANH cn
LEFT JOIN dbo.CHECKIN c ON c.MaCN = cn.MaCN AND c.TGRa IS NULL
GROUP BY cn.MaCN, cn.TenCN, cn.SucChua
ORDER BY cn.MaCN;
GO

-- =====================================================================
-- 10.8 Top 10 sản phẩm/gói bán chạy theo doanh thu
-- =====================================================================
SELECT TOP 10
    CASE WHEN d.MaSP IS NOT NULL THEN s.TenSP ELSE g.TenGoi END AS TenMatHang,
    CASE WHEN d.MaSP IS NOT NULL THEN s.LoaiSP ELSE g.LoaiGoi END AS Loai,
    SUM(d.SoLuong) AS TongSoLuong,
    SUM(d.SoLuong * d.DonGia) AS DoanhThu
FROM dbo.HOADON h
JOIN dbo.CHITIETBANHANG d ON d.MaHD = h.MaHD
LEFT JOIN dbo.SANPHAM s ON s.MaSP = d.MaSP
LEFT JOIN dbo.GOIDICHVU g ON g.MaGoi = d.MaGoi
WHERE h.TrangThai = N'Đã thanh toán'
GROUP BY
    CASE WHEN d.MaSP IS NOT NULL THEN s.TenSP ELSE g.TenGoi END,
    CASE WHEN d.MaSP IS NOT NULL THEN s.LoaiSP ELSE g.LoaiGoi END
ORDER BY DoanhThu DESC;
GO

-- =====================================================================
-- 10.9 Tổng hợp Loyalty: Tổng điểm, chi tiêu, hạng thành viên
-- =====================================================================
SELECT
    hv.HangTV,
    COUNT(*) AS SoLuongHV,
    SUM(hv.DiemLoyalty) AS TongDiem,
    SUM(hv.ChiTieuNam) AS TongChiTieu,
    AVG(CAST(hv.DiemLoyalty AS FLOAT)) AS DiemTB,
    AVG(CAST(hv.ChiTieuNam AS FLOAT)) AS ChiTieuTB
FROM dbo.HOIVIEN hv
WHERE hv.TrangThai = N'Đang hoạt động'
GROUP BY hv.HangTV
ORDER BY
    CASE hv.HangTV WHEN N'Platinum' THEN 3 WHEN N'Gold' THEN 2 ELSE 1 END DESC;
GO

-- =====================================================================
-- Validation Instructions:
-- 1. Chạy từng block riêng biệt
-- 2. Verify RB05: 1 điểm/100k VNĐ (sp_ThanhToanHoaDon)
-- 3. Verify RB06: ChiTieuNam cộng dồn, HangTV threshold (pending)
-- 4. Verify RB28: Không chồng lịch PT (sp_DatLichPT + trigger)
-- 5. Verify RB30: Hoàn thành giảm SoBuoiConLai (pending sp_XacNhanHoanTap)
-- 6. Verify RB31: Điểm đánh giá 1-5 chỉ khi 'Đã hoàn thành'
-- 7. Verify RB36: HLV TyLeHoaHong 0-100
-- 8. Verify RB37: CONGTAC valid, NgayKT >= NgayBD
-- 9. Verify RB38: Phân công 'Chính' không trùng [NgayBD, NgayKT]
-- 10. fn_LayChiNhanhTheoThoiDiem inline TVF inlines into plan
-- 11. vw_HoaDon_ThanhToan, vw_Checkin_Stats, vw_LichSuCongTac pre-joined
-- 12. CI_CHECKIN_TGVao partitioned -> partition elimination on date range
-- 12. IX_HOADON_NgayLap, IX_HOADON_TrangThai (filtered) support revenue queries
-- 13. IX_CTBH_HD covering supports revenue detail
-- 14. PHONGTAP table pending approval for 10.6 capacity calculation
-- =====================================================================