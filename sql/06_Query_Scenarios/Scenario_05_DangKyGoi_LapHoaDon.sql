-- =====================================================================
-- File: Scenario_05_DangKyGoi_LapHoaDon.sql
-- Scenario ID: UC-05
-- Business Process: Q5 – Đăng ký gói, mua sản phẩm, lập hóa đơn
-- Actor: NV bán hàng, Hội viên
-- Mục đích: Lập hóa đơn nhiều chi tiết (SP + Gói), áp dụng giảm giá
-- =====================================================================
-- Required Tables:
--   HOIVIEN, NHANVIEN, CHINHANH, SANPHAM, GOIDICHVU, HOADON, CHITIETBANHANG
--   TTp_ChiTietHoaDon (TVP)
-- Relevant SP: sp_LapHoaDon
-- Relevant RB: RB12, RB14, RB17, RB19, RB20, RB21, RB22
-- Relevant Indexes: IX_HOADON_HV, IX_CTBH_HD, IX_CTBH_SP, IX_CTBH_Goi
-- =====================================================================

USE FitLifeHub;
GO

-- =====================================================================
-- 5.1 Lập hóa đơn 1 sản phẩm
-- Input: @MaHV, @MaNV, @MaCN, @ChiTiet (TVP: MaSP, NULL, SoLuong), @GiamGia
-- Output: MaHD, TongTien, SoDong
-- =====================================================================
DECLARE @ChiTiet_5_1 dbo.TTp_ChiTietHoaDon;
INSERT INTO @ChiTiet_5_1 (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 2);

DECLARE @KQ_5_1 TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
INSERT INTO @KQ_5_1
EXEC dbo.sp_LapHoaDon
    @MaHV = N'HV0001',
    @MaNV = N'NV0001',
    @MaCN = N'CN001',
    @ChiTiet = @ChiTiet_5_1,
    @GiamGia = 0;

SELECT * FROM @KQ_5_1;
GO

-- =====================================================================
-- 5.2 Lập hóa đơn nhiều sản phẩm
-- Input: 2 dòng SP khác nhau
-- =====================================================================
DECLARE @ChiTiet_5_2 dbo.TTp_ChiTietHoaDon;
INSERT INTO @ChiTiet_5_2 (MaSP, MaGoi, SoLuong) VALUES
    (N'SP001', NULL, 1),
    (N'SP002', NULL, 3);

DECLARE @KQ_5_2 TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
INSERT INTO @KQ_5_2
EXEC dbo.sp_LapHoaDon
    @MaHV = N'HV0001',
    @MaNV = N'NV0001',
    @MaCN = N'CN001',
    @ChiTiet = @ChiTiet_5_2,
    @GiamGia = 0;

SELECT * FROM @KQ_5_2;
GO

-- =====================================================================
-- 5.3 Lập hóa đơn 1 gói dịch vụ
-- Input: 1 dòng gói (GV001)
-- =====================================================================
DECLARE @ChiTiet_5_3 dbo.TTp_ChiTietHoaDon;
INSERT INTO @ChiTiet_5_3 (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV001', 1);

DECLARE @KQ_5_3 TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
INSERT INTO @KQ_5_3
EXEC dbo.sp_LapHoaDon
    @MaHV = N'HV0001',
    @MaNV = N'NV0001',
    @MaCN = N'CN001',
    @ChiTiet = @ChiTiet_5_3,
    @GiamGia = 0;

SELECT * FROM @KQ_5_3;
GO

-- =====================================================================
-- 5.4 Lập hóa đơn mix Sản phẩm + Gói dịch vụ
-- Input: 1 SP + 1 Gói
-- =====================================================================
DECLARE @ChiTiet_5_4 dbo.TTp_ChiTietHoaDon;
INSERT INTO @ChiTiet_5_4 (MaSP, MaGoi, SoLuong) VALUES
    (N'SP001', NULL, 1),
    (NULL, N'GV001', 1);

DECLARE @KQ_5_4 TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
INSERT INTO @KQ_5_4
EXEC dbo.sp_LapHoaDon
    @MaHV = N'HV0001',
    @MaNV = N'NV0001',
    @MaCN = N'CN001',
    @ChiTiet = @ChiTiet_5_4,
    @GiamGia = 0;

SELECT * FROM @KQ_5_4;
GO

-- =====================================================================
-- 5.5 Lập hóa đơn có giảm giá
-- Input: GiamGia > 0
-- Kiểm tra: TongTien = Σ(SoLuong*DonGia) - GiamGia
-- =====================================================================
DECLARE @ChiTiet_5_5 dbo.TTp_ChiTietHoaDon;
INSERT INTO @ChiTiet_5_5 (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 2);

DECLARE @KQ_5_5 TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
INSERT INTO @KQ_5_5
EXEC dbo.sp_LapHoaDon
    @MaHV = N'HV0001',
    @MaNV = N'NV0001',
    @MaCN = N'CN001',
    @ChiTiet = @ChiTiet_5_5,
    @GiamGia = 500000; -- 500k VNĐ

SELECT * FROM @KQ_5_5;
GO

-- =====================================================================
-- 5.6 Tra cứu hóa đơn vừa tạo (dùng view)
-- Input: MaHD từ kết quả trên
-- =====================================================================
-- Lấy 5 hóa đơn vừa lập ở các case 5.1–5.5 (không ghi cứng MaHD vì Seq_MaHD
-- không quay lại khi rollback, nên số hóa đơn phụ thuộc lịch sử chạy)
SELECT TOP (5) v.*
FROM dbo.vw_HoaDon_ThanhToan v
WHERE v.MaHV = N'HV0001' AND v.MaCN = N'CN001'
ORDER BY v.MaHD DESC;
GO

-- =====================================================================
-- Validation Instructions:
-- 1. Chạy từng block riêng biệt (mỗi case là 1 transaction riêng)
-- 2. Verify RB12: Chỉ cho phép SP/Goi TrangThaiKD = 'Đang kinh doanh'
-- 3. Verify RB14: Kiểm tra tồn kho sớm (không reservation)
-- 4. Verify RB17: MaHD unique, FK HV/NV/CN tồn tại
-- 5. Verify RB19: TrangThai mặc định 'Chờ thanh toán', HinhThucTT NULL, DaTruKho=0
-- 6. Verify RB20: DonGia lấy từ SANPHAM.GiaBan/GOIDICHVU.GiaTien tại thời điểm
-- 7. Verify RB21: TongTien = SUM(SoLuong*DonGia) - GiamGia; GiamGia >= 0 & <= Tong
-- 8. Verify RB22: XOR (MaSP XOR MaGoi), SoLuong > 0, DonGia >= 0
-- 9. sp_LapHoaDon must handle XACT_STATE correctly (savepoint/nested)
-- 10. IX_HOADON_HV, IX_CTBH_HD, IX_CTBH_SP, IX_CTBH_Goi should support queries
-- =====================================================================