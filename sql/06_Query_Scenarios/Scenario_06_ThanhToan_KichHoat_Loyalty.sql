-- =====================================================================
-- File: Scenario_06_ThanhToan_KichHoat_Loyalty.sql
-- Scenario ID: UC-06
-- Business Process: Q6 – Thanh toán, kích hoạt gói, tích điểm Loyalty
-- Actor: NV bán hàng, Hội viên, Cổng TT (VNPay)
-- Mục đích: Xác nhận thanh toán, trừ kho, kích hoạt gói, cộng Loyalty
-- =====================================================================
-- Required Tables:
--   HOADON, CHITIETBANHANG, TONKHO, DANGKYGOI, HOIVIEN, GOIDICHVU, GOIPT
-- Relevant SP: sp_ThanhToanHoaDon
-- Relevant RB: RB15, RB18, RB19, RB05, RB06, RB20, RB23, RB10
-- Relevant Indexes: IX_HOADON_TrangThai (filtered), IX_CTBH_HD, IX_TONKHO_MaCN
-- =====================================================================

USE FitLifeHub;
GO

-- =====================================================================
-- 6.1 Chuẩn bị: Tạo hóa đơn PT 1-1 để test thanh toán + kích hoạt gói
-- (Chạy 1 lần trước các case dưới)
-- =====================================================================
DECLARE @ChiTiet_Prep dbo.TTp_ChiTietHoaDon;
INSERT INTO @ChiTiet_Prep (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV007', 1); -- PT 1-1 Cơ bản

DECLARE @Invoice_Prep TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
INSERT INTO @Invoice_Prep
EXEC dbo.sp_LapHoaDon
    @MaHV = N'HV0001',
    @MaNV = N'NV0001',
    @MaCN = N'CN001',
    @ChiTiet = (SELECT * FROM (VALUES (NULL, N'GV007', 1)) AS t(MaSP, MaGoi, SoLuong)),
    @GiamGia = 0;

DECLARE @MaHD_Prep CHAR(10) = (SELECT MaHD FROM @Invoice_Prep);

-- Thanh toán để kích hoạt DKG
EXEC dbo.sp_ThanhToanHoaDon
    @MaHD = @MaHD_Prep,
    @HinhThucTT = N'Tiền mặt',
    @SoTienNhan = NULL;

-- Kiểm tra DKG đã tạo
SELECT * FROM dbo.DANGKYGOI WHERE MaHD = @MaHD_Prep;
GO

-- =====================================================================
-- 6.2 Thanh toán hóa đơn chỉ có sản phẩm (không tạo DKG)
-- Input: MaHD có SP, HinhThucTT = Tiền mặt
-- =====================================================================
-- Giả sử đã có HD chỉ SP (từ Scenario 5.1)
-- Thay MaHD bằng kết quả thực tế
DECLARE @MaHD_SP CHAR(10) = N'HD00000001';

EXEC dbo.sp_ThanhToanHoaDon
    @MaHD = @MaHD_SP,
    @HinhThucTT = N'Tiền mặt',
    @SoTienNhan = NULL;
GO

-- =====================================================================
-- 6.3 Thanh toán bằng VNPay
-- Input: HinhThucTT = VNPay
-- =====================================================================
DECLARE @MaHD_VNPay CHAR(10) = N'HD00000002';

EXEC dbo.sp_ThanhToanHoaDon
    @MaHD = @MaHD_VNPay,
    @HinhThucTT = N'VNPay',
    @SoTienNhan = NULL;
GO

-- =====================================================================
-- 6.4 Thanh toán bằng Thẻ
-- Input: HinhThucTT = Thẻ
-- =====================================================================
DECLARE @MaHD_Card CHAR(10) = N'HD00000003';

EXEC dbo.sp_ThanhToanHoaDon
    @MaHD = @MaHD_Card,
    @HinhThucTT = N'Thẻ',
    @SoTienNhan = NULL;
GO

-- =====================================================================
-- 6.5 Idempotency: Gọi thanh toán 2 lần cùng HD
-- Expected: Lần 2 trả kết quả nhưng KHÔNG trừ kho, KHÔNG cộng Loyalty, KHÔNG tạo DKG mới
-- =====================================================================
DECLARE @MaHD_Idem CHAR(10) = N'HD00000004';

-- Lần 1
EXEC dbo.sp_ThanhToanHoaDon
    @MaHD = @MaHD_Idem,
    @HinhThucTT = N'Tiền mặt',
    @SoTienNhan = NULL;

-- Lần 2 (ngay lập tức)
EXEC dbo.sp_ThanhToanHoaDon
    @MaHD = @MaHD_Idem,
    @HinhThucTT = N'Tiền mặt',
    @SoTienNhan = NULL;
GO

-- =====================================================================
-- 6.6 Kiểm tra Loyalty & ChiTieuNam sau thanh toán
-- Input: MaHV, so sánh trước/sau
-- =====================================================================
DECLARE @MaHV_Check CHAR(10) = N'HV0001';

SELECT
    hv.MaHV,
    hv.HoTen,
    hv.DiemLoyalty,
    hv.ChiTieuNam,
    hv.HangTV
FROM dbo.HOIVIEN hv
WHERE hv.MaHV = @MaHV_Check;
GO

-- =====================================================================
-- 6.7 Kiểm tra tồn kho sau thanh toán (DaTruKho = 1)
-- Input: MaHD, MaCN, MaSP
-- =====================================================================
DECLARE @MaHD_Stock CHAR(10) = N'HD00000001';
DECLARE @MaCN_Stock CHAR(5) = N'CN001';
DECLARE @MaSP_Stock CHAR(10) = N'SP001';

SELECT
    h.MaHD,
    h.MaCN,
    d.MaSP,
    d.SoLuong AS SoLuongBan,
    t.SoLuongTon AS TonSauTT,
    h.DaTruKho
FROM dbo.HOADON h
JOIN dbo.CHITIETBANHANG d ON d.MaHD = h.MaHD
JOIN dbo.TONKHO t ON t.MaCN = h.MaCN AND t.MaSP = d.MaSP
WHERE h.MaHD = @MaHD_Stock
  AND d.MaSP = @MaSP_Stock;
GO

-- =====================================================================
-- Validation Instructions:
-- 1. Chạy từng block riêng biệt (mỗi case là transaction riêng)
-- 2. Verify RB15: Trừ kho đúng 1 lần (DaTruKho flag), idempotent
-- 2. Verify RB18: HinhThucTT ∈ {Tiền mặt, VNPay, Thẻ}
-- 3. Verify RB19: TrangThai 'Chờ thanh toán' -> 'Đã thanh toán', không ngược
-- 4. Verify RB05: 1 điểm / 100,000 VNĐ, floor, không cộng trùng (idempotent)
-- 5. Verify RB06: ChiTieuNam cộng dồn TongTien, HangTV KHÔNG đổi (thiếu ngưỡng)
-- 6. Verify RB20: DonGia giữ giá tại thời điểm bán
-- 7. Verify RB23: Tạo DKG cho mỗi MaGoi, PT 1-1 có SoBuoiConLai = SoBuoiPT
-- 8. Verify RB10: GOIPT chỉ cho PT 1-1
-- 9. sp_ThanhToanHoaDon idempotent: HD đã TT -> early return
-- 10. IX_HOADON_TrangThai (filtered), IX_CTBH_HD, IX_TONKHO_MaCN support queries
-- =====================================================================