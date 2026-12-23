-- =====================================================================
-- File: Scenario_06_ThanhToan_KichHoat_Loyalty.sql
-- Scenario ID: UC-06
-- Business Process: Q6 – Thanh toán, kích hoạt gói, tích điểm Loyalty
-- Actor: NV bán hàng, Hội viên, Cổng TT (VNPay)
-- Mục đích: Xác nhận thanh toán, trừ kho, kích hoạt gói, cộng Loyalty
-- =====================================================================
-- Required Tables:
--   HOADON, CHITIETBANHANG, TONKHO, DANGKYGOI, HOIVIEN, GOIDICHVU, GOIPT
-- Relevant SP: sp_LapHoaDon, sp_ThanhToanHoaDon
-- Relevant RB: RB15, RB18, RB19, RB05, RB06, RB20, RB23, RB24, RB10
-- Relevant Indexes: IX_HOADON_TrangThai (filtered), IX_CTBH_HD, IX_TONKHO_MaCN
-- ---------------------------------------------------------------------
-- Cập nhật 2026-12-17: script tự chạy được từ đầu đến cuối.
--   * Mỗi case tự lập hóa đơn rồi thanh toán (không ghi cứng MaHD, vì
--     Seq_MaHD không quay lại khi rollback).
--   * Dùng HV0003 (HV0001 trong seed là 'Ngưng hoạt động').
--   * MaHD của từng case lưu trong bảng tạm #S6 (biến mất sau GO).
-- Ghi chú: script GHI DỮ LIỆU THẬT (hóa đơn, gói, điểm, tồn kho).
--   Chạy trên DB dev/demo; backup trước nếu cần giữ trạng thái sạch.
-- =====================================================================

USE FitLifeHub;
GO
SET NOCOUNT ON;

IF OBJECT_ID('tempdb..#S6') IS NOT NULL DROP TABLE #S6;
CREATE TABLE #S6 (CaseId VARCHAR(10) PRIMARY KEY, MaHD CHAR(10));

-- Điểm/chi tiêu ban đầu của HV0003 để so sánh ở 6.6
IF OBJECT_ID('tempdb..#S6Base') IS NOT NULL DROP TABLE #S6Base;
SELECT MaHV, HangTV, DiemLoyalty, ChiTieuNam INTO #S6Base FROM dbo.HOIVIEN WHERE MaHV = N'HV0003';
GO

-- =====================================================================
-- 6.1 Thanh toán hóa đơn gói PT 1-1 -> kích hoạt DANGKYGOI (RB23, RB24)
-- Expected: 1 DKG mới, NgayHetHan = NgayBD + ThoiHan (ngày),
--           SoBuoiConLai = GOIPT.SoBuoiPT
-- =====================================================================
DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV007', 1); -- PT 1-1 Cơ bản

DECLARE @HD TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
INSERT INTO @HD EXEC dbo.sp_LapHoaDon
    @MaHV = N'HV0003', @MaNV = N'NV0001', @MaCN = N'CN001',
    @ChiTiet = @ChiTiet, @GiamGia = 0;

DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @HD);
INSERT INTO #S6 VALUES ('6.1', @MaHD);

PRINT N'--- 6.1 Thanh toán HĐ gói PT ' + @MaHD;
EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt', @SoTienNhan = NULL;

SELECT k.MaDKG, k.MaHV, k.MaGoi, k.NgayBD, k.NgayHetHan,
       DATEDIFF(DAY, k.NgayBD, k.NgayHetHan) AS SoNgay, g.ThoiHan,
       k.SoBuoiConLai, p.SoBuoiPT, k.TrangThai
FROM dbo.DANGKYGOI k
JOIN dbo.GOIDICHVU g ON g.MaGoi = k.MaGoi
LEFT JOIN dbo.GOIPT p ON p.MaGoi = k.MaGoi
WHERE k.MaHD = @MaHD;
GO

-- =====================================================================
-- 6.2 Thanh toán hóa đơn chỉ có sản phẩm, Tiền mặt (không tạo DKG, trừ kho)
-- Expected: SoGoi = 0, SoStock = 1, DaTruKho = 1
-- =====================================================================
DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 2);

DECLARE @HD TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
INSERT INTO @HD EXEC dbo.sp_LapHoaDon
    @MaHV = N'HV0003', @MaNV = N'NV0001', @MaCN = N'CN001',
    @ChiTiet = @ChiTiet, @GiamGia = 0;

DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @HD);
INSERT INTO #S6 VALUES ('6.2', @MaHD);

SELECT N'Trước TT' AS ThoiDiem, SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001';
PRINT N'--- 6.2 Thanh toán HĐ sản phẩm ' + @MaHD;
EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt', @SoTienNhan = NULL;
SELECT N'Sau TT' AS ThoiDiem, SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001';
GO

-- =====================================================================
-- 6.3 Thanh toán bằng VNPay (gói Gym GV001)
-- Expected: HinhThucTT = VNPay, tạo 1 DKG Gym
-- =====================================================================
DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV001', 1);

DECLARE @HD TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
INSERT INTO @HD EXEC dbo.sp_LapHoaDon
    @MaHV = N'HV0003', @MaNV = N'NV0001', @MaCN = N'CN001',
    @ChiTiet = @ChiTiet, @GiamGia = 0;

DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @HD);
INSERT INTO #S6 VALUES ('6.3', @MaHD);

PRINT N'--- 6.3 Thanh toán VNPay ' + @MaHD;
EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'VNPay', @SoTienNhan = NULL;
GO

-- =====================================================================
-- 6.4 Thanh toán bằng Thẻ, có kiểm tra số tiền nhận (SoTienNhan = TongTien)
-- =====================================================================
DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP002', NULL, 1);

DECLARE @HD TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
INSERT INTO @HD EXEC dbo.sp_LapHoaDon
    @MaHV = N'HV0003', @MaNV = N'NV0001', @MaCN = N'CN001',
    @ChiTiet = @ChiTiet, @GiamGia = 0;

DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @HD);
DECLARE @TongTien DECIMAL(15,0) = (SELECT TongTien FROM @HD);
INSERT INTO #S6 VALUES ('6.4', @MaHD);

PRINT N'--- 6.4 Thanh toán Thẻ ' + @MaHD;
EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Thẻ', @SoTienNhan = @TongTien;
GO

-- =====================================================================
-- 6.4b Hình thức thanh toán không hợp lệ (RB18) -> Expected: 52003
-- =====================================================================
DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP002', NULL, 1);

DECLARE @HD TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
INSERT INTO @HD EXEC dbo.sp_LapHoaDon
    @MaHV = N'HV0003', @MaNV = N'NV0001', @MaCN = N'CN001',
    @ChiTiet = @ChiTiet, @GiamGia = 0;

DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @HD);
INSERT INTO #S6 VALUES ('6.4b', @MaHD);

BEGIN TRY
    EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Momo', @SoTienNhan = NULL;
    PRINT N'UNEXPECTED: 6.4b phải báo lỗi hình thức thanh toán';
END TRY
BEGIN CATCH
    PRINT CONCAT(N'Expected Error 6.4b (', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH
SELECT MaHD, TrangThai, HinhThucTT, DaTruKho FROM dbo.HOADON WHERE MaHD = @MaHD; -- vẫn 'Chờ thanh toán'
GO

-- =====================================================================
-- 6.5 Idempotency: gọi thanh toán 2 lần cùng HD
-- Expected: Lần 2 trả SoDiem = 0, SoGoi = 0, SoStock = 0;
--           tồn kho và điểm Loyalty không đổi sau lần 2
-- =====================================================================
DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 1);

DECLARE @HD TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
INSERT INTO @HD EXEC dbo.sp_LapHoaDon
    @MaHV = N'HV0003', @MaNV = N'NV0001', @MaCN = N'CN001',
    @ChiTiet = @ChiTiet, @GiamGia = 0;

DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @HD);
INSERT INTO #S6 VALUES ('6.5', @MaHD);

PRINT N'--- 6.5 Lần 1 ' + @MaHD;
EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt', @SoTienNhan = NULL;

DECLARE @Ton1 INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');
DECLARE @Diem1 INT = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0003');

PRINT N'--- 6.5 Lần 2 (ngay lập tức) ' + @MaHD;
EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt', @SoTienNhan = NULL;

SELECT @Ton1 AS TonSauLan1,
       (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001') AS TonSauLan2,
       @Diem1 AS DiemSauLan1,
       (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0003') AS DiemSauLan2;
GO

-- =====================================================================
-- 6.6 Kiểm tra Loyalty & ChiTieuNam sau thanh toán (RB05, RB06)
-- Expected: DiemTang = Σ FLOOR(TongTien / 100000) các HĐ đã TT trong script;
--           ChiTieuTang = Σ TongTien; HangTV = hạng theo ngưỡng của ChiTieuNam mới
-- =====================================================================
SELECT
    hv.MaHV, hv.HoTen, b.HangTV AS HangTVBanDau, hv.HangTV,
    (SELECT HangTV FROM dbo.fn_GetHangTVByChiTieu(hv.ChiTieuNam)) AS HangTVKyVong,
    b.DiemLoyalty AS DiemBanDau, hv.DiemLoyalty AS DiemHienTai,
    hv.DiemLoyalty - b.DiemLoyalty AS DiemTang,
    x.DiemKyVong,
    hv.ChiTieuNam - b.ChiTieuNam AS ChiTieuTang,
    x.TongTienDaTT
FROM dbo.HOIVIEN hv
JOIN #S6Base b ON b.MaHV = hv.MaHV
CROSS APPLY (
    SELECT SUM(FLOOR(h.TongTien / 100000)) AS DiemKyVong, SUM(h.TongTien) AS TongTienDaTT
    FROM #S6 s JOIN dbo.HOADON h ON h.MaHD = s.MaHD
    WHERE h.TrangThai = N'Đã thanh toán'
) x;
GO

-- =====================================================================
-- 6.7 Kiểm tra tồn kho & cờ DaTruKho của HĐ case 6.2
-- =====================================================================
SELECT
    h.MaHD, h.MaCN, d.MaSP, d.SoLuong AS SoLuongBan, d.DonGia,
    t.SoLuongTon AS TonHienTai, h.TrangThai, h.HinhThucTT, h.DaTruKho
FROM #S6 s
JOIN dbo.HOADON h ON h.MaHD = s.MaHD
JOIN dbo.CHITIETBANHANG d ON d.MaHD = h.MaHD
JOIN dbo.TONKHO t ON t.MaCN = h.MaCN AND t.MaSP = d.MaSP
WHERE s.CaseId = '6.2';

-- Tổng hợp các hóa đơn đã tạo trong script
SELECT s.CaseId, v.MaHD, v.TongTien, v.HinhThucTT, v.TrangThai, v.DaTruKho
FROM #S6 s JOIN dbo.vw_HoaDon_ThanhToan v ON v.MaHD = s.MaHD
ORDER BY s.CaseId;
GO

-- =====================================================================
-- Validation Instructions:
-- 1. Chạy cả file (F5) hoặc từng block theo thứ tự (block đầu tạo #S6)
-- 2. Verify RB15: Trừ kho đúng 1 lần (DaTruKho flag), idempotent (6.5)
-- 3. Verify RB18: HinhThucTT ∈ {Tiền mặt, VNPay, Thẻ} (6.4b -> 52003)
-- 4. Verify RB19: TrangThai 'Chờ thanh toán' -> 'Đã thanh toán', không ngược
-- 5. Verify RB05: 1 điểm / 100,000 VNĐ, floor, không cộng trùng (6.5, 6.6)
-- 6. Verify RB06: ChiTieuNam cộng dồn TongTien, HangTV = HangTVKyVong (ngưỡng D1)
-- 7. Verify RB20: DonGia giữ giá tại thời điểm bán (6.7)
-- 8. Verify RB23: Tạo DKG cho mỗi MaGoi, PT 1-1 có SoBuoiConLai = SoBuoiPT (6.1)
-- 9. Verify RB10: GOIPT chỉ cho PT 1-1
-- 10. IX_HOADON_TrangThai (filtered), IX_CTBH_HD, IX_TONKHO_MaCN support queries
-- =====================================================================
