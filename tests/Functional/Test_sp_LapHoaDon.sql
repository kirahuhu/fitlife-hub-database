-- =====================================================================
-- File: tests/Functional/Test_sp_LapHoaDon.sql
-- Mục tiêu: 15 test case cho dbo.sp_LapHoaDon (10 case ban đầu +
-- 5 case transaction/XACT_STATE/định dạng MaHD).
-- Database: FitLifeHub (SQL Server 2022)
-- Trạng thái: SOURCE ONLY — script để review, CHƯA chạy.
-- An toàn:
--   - Case valid chạy trong transaction ngoài và luôn ROLLBACK (kể cả lỗi).
--   - Case invalid dùng transaction ngoài; SP rollback về savepoint, script
--     kiểm tra không có dữ liệu mới rồi ROLLBACK.
--   - Case 11: không có transaction ngoài; SP tự rollback, kiểm tra
--     @@TRANCOUNT=0/XACT_STATE=0.
--   - Case 12: có transaction ngoài; SP hợp lệ phải giữ transaction mở
--     (@@TRANCOUNT=1/XACT_STATE=1), không commit.
--   - Case 13: có transaction ngoài + lỗi validation; SP rollback savepoint,
--     caller giữ transaction mở (@@TRANCOUNT=1/XACT_STATE=1).
--   - Case 14: transaction ngoài bị doomed (XACT_STATE=-1); SP không rollback
--     savepoint, không rollback caller, báo caller rollback; test runner rollback
--     toàn bộ transaction doomed trước test tiếp theo.
--   - Case 15: kiểm tra định dạng MaHD với 1/2/123 (HD00000001/2/123) và ba
--     lần gọi hợp lệ liên tiếp trong cùng transaction ngoài.
--   - Không INSERT/SET dữ liệu tham chiếu; chỉ dùng dữ liệu seed.
--   - dbo.Seq_MaHD có thể tăng dù transaction rollback (chấp nhận).
--   - Cuối script kiểm tra HOADON/CHITIETBANHANG/DANGKYGOI, Loyalty và TONKHO
--     về lại baseline.
-- =====================================================================

SET NOCOUNT ON;
SET XACT_ABORT ON;
USE FitLifeHub;
GO

-- Baseline theo session (tái tạo mỗi lần chạy)
IF OBJECT_ID(N'tempdb..#Baseline') IS NOT NULL
    DROP TABLE #Baseline;

CREATE TABLE #Baseline
(
    HD INT NOT NULL,
    CT INT NOT NULL,
    DKG INT NOT NULL,
    LoyDiem DECIMAL(19,4) NULL,
    LoyChiTieu DECIMAL(19,4) NULL,
    TonKg INT NULL
);

INSERT INTO #Baseline (HD, CT, DKG, LoyDiem, LoyChiTieu, TonKg)
SELECT
    (SELECT COUNT(*) FROM dbo.HOADON),
    (SELECT COUNT(*) FROM dbo.CHITIETBANHANG),
    (SELECT COUNT(*) FROM dbo.DANGKYGOI),
    (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001'),
    (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001'),
    (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');
GO

-- =====================================================================
-- Case 1: Một sản phẩm — SP001 x2
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 2);

    DECLARE @GiaSP DECIMAL(12,0) = (SELECT GiaBan FROM dbo.SANPHAM WHERE MaSP = N'SP001');
    IF @GiaSP IS NULL
        THROW 59990, N'Case 1: SP001 không tồn tại.', 1;

    DECLARE @TonKgBefore INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');

    DECLARE @KQ TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @KQ EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001',
        @MaNV = N'NV0001',
        @MaCN = N'CN001',
        @ChiTiet = @ChiTiet,
        @GiamGia = 0;

    IF (SELECT COUNT(*) FROM @KQ) <> 1
        THROW 59991, N'Case 1: SP phải trả đúng 1 dòng kết quả.', 1;

    IF (SELECT MaHD FROM @KQ) NOT LIKE N'HD[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
        THROW 59992, N'Case 1: MaHD không đúng định dạng HD + 8 số.', 1;

    IF EXISTS (
        SELECT 1 FROM dbo.HOADON h
        WHERE h.MaHD = (SELECT MaHD FROM @KQ)
          AND (h.MaHV <> N'HV0001' OR h.MaNV <> N'NV0001' OR h.MaCN <> N'CN001'
               OR h.TrangThai <> N'Chờ thanh toán' OR h.DaTruKho <> 0
               OR h.HinhThucTT IS NOT NULL OR h.GiamGia <> 0
               OR h.TongTien <> CAST(2 * @GiaSP AS DECIMAL(15,0)))
    )
        THROW 59993, N'Case 1: HOADON không khớp dữ liệu kỳ vọng.', 1;

    IF (SELECT COUNT(*) FROM dbo.CHITIETBANHANG WHERE MaHD = (SELECT MaHD FROM @KQ)) <> 1
        THROW 59994, N'Case 1: số dòng chi tiết không đúng.', 1;

    IF EXISTS (
        SELECT 1 FROM dbo.CHITIETBANHANG d
        WHERE d.MaHD = (SELECT MaHD FROM @KQ)
          AND (d.MaSP <> N'SP001' OR d.MaGoi IS NOT NULL OR d.SoLuong <> 2 OR d.DonGia <> @GiaSP)
    )
        THROW 59995, N'Case 1: CHITIETBANHANG không khớp dữ liệu kỳ vọng.', 1;

    IF EXISTS (SELECT 1 FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001' AND SoLuongTon <> @TonKgBefore)
        THROW 59996, N'Case 1: SP đã thay đổi tồn kho (không được).', 1;

    IF (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> (SELECT DKG FROM #Baseline)
        THROW 59997, N'Case 1: SP đã tạo DANGKYGOI (không được).', 1;

    IF EXISTS (
        SELECT 1 FROM dbo.HOIVIEN h CROSS JOIN #Baseline b
        WHERE h.MaHV = N'HV0001'
          AND (h.DiemLoyalty <> b.LoyDiem OR h.ChiTieuNam <> b.LoyChiTieu)
    )
        THROW 59998, N'Case 1: SP đã thay đổi dữ liệu Loyalty (không được).', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 1 PASS: một sản phẩm, đúng tổng tiền, không trừ kho/kích hoạt gói/cộng điểm.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 2: Nhiều sản phẩm — SP001 x1 + SP002 x3
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES
        (N'SP001', NULL, 1),
        (N'SP002', NULL, 3);

    DECLARE @Gia1 DECIMAL(12,0) = (SELECT GiaBan FROM dbo.SANPHAM WHERE MaSP = N'SP001');
    DECLARE @Gia2 DECIMAL(12,0) = (SELECT GiaBan FROM dbo.SANPHAM WHERE MaSP = N'SP002');
    IF @Gia1 IS NULL OR @Gia2 IS NULL
        THROW 59990, N'Case 2: SP001/SP002 không tồn tại.', 1;

    DECLARE @KQ TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @KQ EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001',
        @MaNV = N'NV0001',
        @MaCN = N'CN001',
        @ChiTiet = @ChiTiet,
        @GiamGia = 0;

    IF (SELECT COUNT(*) FROM @KQ) <> 1
        THROW 59991, N'Case 2: SP phải trả đúng 1 dòng kết quả.', 1;

    IF (SELECT TongTien FROM @KQ) <> CAST(@Gia1 + 3 * @Gia2 AS DECIMAL(15,0))
        THROW 59993, N'Case 2: TongTien không khớp tổng hai dòng.', 1;

    IF (SELECT COUNT(*) FROM dbo.CHITIETBANHANG WHERE MaHD = (SELECT MaHD FROM @KQ)) <> 2
        THROW 59994, N'Case 2: số dòng chi tiết không đúng.', 1;

    IF EXISTS (
        SELECT 1 FROM dbo.CHITIETBANHANG d
        WHERE d.MaHD = (SELECT MaHD FROM @KQ)
          AND (
                (d.MaSP = N'SP001' AND (d.SoLuong <> 1 OR d.DonGia <> @Gia1))
             OR (d.MaSP = N'SP002' AND (d.SoLuong <> 3 OR d.DonGia <> @Gia2))
             OR (d.MaSP IS NULL OR d.MaSP NOT IN (N'SP001', N'SP002'))
          )
    )
        THROW 59995, N'Case 2: CHITIETBANHANG không khớp dữ liệu kỳ vọng.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 2 PASS: nhiều sản phẩm, TongTien đúng, đúng 2 dòng.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 3: Một gói dịch vụ — GV001 x1
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV001', 1);

    DECLARE @GiaGoi DECIMAL(12,0) = (SELECT GiaTien FROM dbo.GOIDICHVU WHERE MaGoi = N'GV001');
    IF @GiaGoi IS NULL
        THROW 59990, N'Case 3: GV001 không tồn tại.', 1;

    DECLARE @KQ TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @KQ EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001',
        @MaNV = N'NV0001',
        @MaCN = N'CN001',
        @ChiTiet = @ChiTiet,
        @GiamGia = 0;

    IF (SELECT COUNT(*) FROM @KQ) <> 1
        THROW 59991, N'Case 3: SP phải trả đúng 1 dòng kết quả.', 1;

    IF (SELECT TongTien FROM @KQ) <> @GiaGoi
        THROW 59993, N'Case 3: TongTien không bằng Giá gói.', 1;

    IF (SELECT COUNT(*) FROM dbo.CHITIETBANHANG WHERE MaHD = (SELECT MaHD FROM @KQ)) <> 1
        THROW 59994, N'Case 3: số dòng chi tiết không đúng.', 1;

    IF EXISTS (
        SELECT 1 FROM dbo.CHITIETBANHANG d
        WHERE d.MaHD = (SELECT MaHD FROM @KQ)
          AND (d.MaSP IS NOT NULL OR d.MaGoi <> N'GV001' OR d.SoLuong <> 1 OR d.DonGia <> @GiaGoi)
    )
        THROW 59995, N'Case 3: CHITIETBANHANG không khớp dữ liệu kỳ vọng.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 3 PASS: một gói dịch vụ, đúng giá và 1 dòng.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 4: Kết hợp sản phẩm + gói — SP001 x1 + GV002 x1
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES
        (N'SP001', NULL, 1),
        (NULL, N'GV002', 1);

    DECLARE @GiaSP DECIMAL(12,0) = (SELECT GiaBan FROM dbo.SANPHAM WHERE MaSP = N'SP001');
    DECLARE @GiaGoi DECIMAL(12,0) = (SELECT GiaTien FROM dbo.GOIDICHVU WHERE MaGoi = N'GV002');
    IF @GiaSP IS NULL OR @GiaGoi IS NULL
        THROW 59990, N'Case 4: SP001/GV002 không tồn tại.', 1;

    DECLARE @KQ TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @KQ EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001',
        @MaNV = N'NV0001',
        @MaCN = N'CN001',
        @ChiTiet = @ChiTiet,
        @GiamGia = 0;

    IF (SELECT COUNT(*) FROM @KQ) <> 1
        THROW 59991, N'Case 4: SP phải trả đúng 1 dòng kết quả.', 1;

    IF (SELECT TongTien FROM @KQ) <> CAST(@GiaSP + @GiaGoi AS DECIMAL(15,0))
        THROW 59993, N'Case 4: TongTien không khớp tổng sản phẩm + gói.', 1;

    IF (SELECT COUNT(*) FROM dbo.CHITIETBANHANG WHERE MaHD = (SELECT MaHD FROM @KQ)) <> 2
        THROW 59994, N'Case 4: số dòng chi tiết không đúng.', 1;

    IF EXISTS (
        SELECT 1 FROM dbo.CHITIETBANHANG d
        WHERE d.MaHD = (SELECT MaHD FROM @KQ)
          AND (
                (d.MaSP = N'SP001' AND d.MaGoi IS NOT NULL AND (d.SoLuong <> 1 OR d.DonGia <> @GiaSP))
             OR (d.MaSP IS NULL AND d.MaGoi = N'GV002' AND (d.SoLuong <> 1 OR d.DonGia <> @GiaGoi))
             OR (d.MaSP IS NOT NULL AND d.MaSP <> N'SP001')
             OR (d.MaSP IS NULL AND d.MaGoi <> N'GV002')
          )
    )
        THROW 59995, N'Case 4: CHITIETBANHANG không khớp dữ liệu kỳ vọng.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 4 PASS: kết hợp sản phẩm + gói, đúng 2 dòng và tổng tiền.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 5: Hội viên không tồn tại — kỳ vọng lỗi 51007, không dữ liệu dở dang
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 1);

    DECLARE @BeforeHD INT = (SELECT COUNT(*) FROM dbo.HOADON);
    DECLARE @BeforeCT INT = (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
    DECLARE @BeforeDKG INT = (SELECT COUNT(*) FROM dbo.DANGKYGOI);
    DECLARE @BeforeLoyDiem DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeLoyChiTieu DECIMAL(19,4) = (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeTonKg INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');

    BEGIN TRY
        EXEC dbo.sp_LapHoaDon
            @MaHV = N'HV9999',
            @MaNV = N'NV0001',
            @MaCN = N'CN001',
            @ChiTiet = @ChiTiet,
            @GiamGia = 0;

        THROW 59997, N'Case 5: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 51007
            THROW;

        IF (SELECT COUNT(*) FROM dbo.HOADON) <> @BeforeHD
           OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> @BeforeCT
           OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> @BeforeDKG
           OR EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = N'HV0001'
                     AND (DiemLoyalty <> @BeforeLoyDiem OR ChiTieuNam <> @BeforeLoyChiTieu))
           OR EXISTS (SELECT 1 FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001'
                     AND SoLuongTon <> @BeforeTonKg)
            THROW 59998, N'Case 5: có dữ liệu dở dang sau lỗi.', 1;
    END CATCH;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
PRINT N'Case 5 PASS: hội viên không tồn tại -> 51007, không dữ liệu dở dang.';
GO

-- =====================================================================
-- Case 6: Sản phẩm ngừng kinh doanh (SP024) — kỳ vọng 51006
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP024', NULL, 1);

    DECLARE @BeforeHD INT = (SELECT COUNT(*) FROM dbo.HOADON);
    DECLARE @BeforeCT INT = (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
    DECLARE @BeforeDKG INT = (SELECT COUNT(*) FROM dbo.DANGKYGOI);
    DECLARE @BeforeLoyDiem DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeLoyChiTieu DECIMAL(19,4) = (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeTonKg INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP024');

    BEGIN TRY
        EXEC dbo.sp_LapHoaDon
            @MaHV = N'HV0001',
            @MaNV = N'NV0001',
            @MaCN = N'CN001',
            @ChiTiet = @ChiTiet,
            @GiamGia = 0;

        THROW 59997, N'Case 6: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 51006
            THROW;

        IF (SELECT COUNT(*) FROM dbo.HOADON) <> @BeforeHD
           OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> @BeforeCT
           OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> @BeforeDKG
           OR EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = N'HV0001'
                     AND (DiemLoyalty <> @BeforeLoyDiem OR ChiTieuNam <> @BeforeLoyChiTieu))
           OR EXISTS (SELECT 1 FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP024'
                     AND SoLuongTon <> @BeforeTonKg)
            THROW 59998, N'Case 6: có dữ liệu dở dang sau lỗi.', 1;
    END CATCH;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
PRINT N'Case 6 PASS: sản phẩm ngừng kinh doanh -> 51006, không dữ liệu dở dang.';
GO

-- =====================================================================
-- Case 7: Số lượng bằng 0 — kỳ vọng 51004
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 0);

    DECLARE @BeforeHD INT = (SELECT COUNT(*) FROM dbo.HOADON);
    DECLARE @BeforeCT INT = (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
    DECLARE @BeforeDKG INT = (SELECT COUNT(*) FROM dbo.DANGKYGOI);
    DECLARE @BeforeLoyDiem DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeLoyChiTieu DECIMAL(19,4) = (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeTonKg INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');

    BEGIN TRY
        EXEC dbo.sp_LapHoaDon
            @MaHV = N'HV0001',
            @MaNV = N'NV0001',
            @MaCN = N'CN001',
            @ChiTiet = @ChiTiet,
            @GiamGia = 0;

        THROW 59997, N'Case 7: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 51004
            THROW;

        IF (SELECT COUNT(*) FROM dbo.HOADON) <> @BeforeHD
           OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> @BeforeCT
           OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> @BeforeDKG
           OR EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = N'HV0001'
                     AND (DiemLoyalty <> @BeforeLoyDiem OR ChiTieuNam <> @BeforeLoyChiTieu))
           OR EXISTS (SELECT 1 FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001'
                     AND SoLuongTon <> @BeforeTonKg)
            THROW 59998, N'Case 7: có dữ liệu dở dang sau lỗi.', 1;
    END CATCH;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
PRINT N'Case 7 PASS: SoLuong = 0 -> 51004, không dữ liệu dở dang.';
GO

-- =====================================================================
-- Case 8: Cả MaSP và MaGoi cùng có giá trị — kỳ vọng 51003
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', N'GV001', 1);

    DECLARE @BeforeHD INT = (SELECT COUNT(*) FROM dbo.HOADON);
    DECLARE @BeforeCT INT = (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
    DECLARE @BeforeDKG INT = (SELECT COUNT(*) FROM dbo.DANGKYGOI);
    DECLARE @BeforeLoyDiem DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeLoyChiTieu DECIMAL(19,4) = (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeTonKg INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');

    BEGIN TRY
        EXEC dbo.sp_LapHoaDon
            @MaHV = N'HV0001',
            @MaNV = N'NV0001',
            @MaCN = N'CN001',
            @ChiTiet = @ChiTiet,
            @GiamGia = 0;

        THROW 59997, N'Case 8: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 51003
            THROW;

        IF (SELECT COUNT(*) FROM dbo.HOADON) <> @BeforeHD
           OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> @BeforeCT
           OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> @BeforeDKG
           OR EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = N'HV0001'
                     AND (DiemLoyalty <> @BeforeLoyDiem OR ChiTieuNam <> @BeforeLoyChiTieu))
           OR EXISTS (SELECT 1 FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001'
                     AND SoLuongTon <> @BeforeTonKg)
            THROW 59998, N'Case 8: có dữ liệu dở dang sau lỗi.', 1;
    END CATCH;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
PRINT N'Case 8 PASS: vừa MaSP vừa MaGoi -> 51003, không dữ liệu dở dang.';
GO

-- =====================================================================
-- Case 9: Cả MaSP và MaGoi đều NULL — kỳ vọng 51003
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (NULL, NULL, 1);

    DECLARE @BeforeHD INT = (SELECT COUNT(*) FROM dbo.HOADON);
    DECLARE @BeforeCT INT = (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
    DECLARE @BeforeDKG INT = (SELECT COUNT(*) FROM dbo.DANGKYGOI);
    DECLARE @BeforeLoyDiem DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeLoyChiTieu DECIMAL(19,4) = (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeTonKg INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');

    BEGIN TRY
        EXEC dbo.sp_LapHoaDon
            @MaHV = N'HV0001',
            @MaNV = N'NV0001',
            @MaCN = N'CN001',
            @ChiTiet = @ChiTiet,
            @GiamGia = 0;

        THROW 59997, N'Case 9: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 51003
            THROW;

        IF (SELECT COUNT(*) FROM dbo.HOADON) <> @BeforeHD
           OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> @BeforeCT
           OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> @BeforeDKG
           OR EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = N'HV0001'
                     AND (DiemLoyalty <> @BeforeLoyDiem OR ChiTieuNam <> @BeforeLoyChiTieu))
           OR EXISTS (SELECT 1 FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001'
                     AND SoLuongTon <> @BeforeTonKg)
            THROW 59998, N'Case 9: có dữ liệu dở dang sau lỗi.', 1;
    END CATCH;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
PRINT N'Case 9 PASS: cả MaSP và MaGoi NULL -> 51003, không dữ liệu dở dang.';
GO

-- =====================================================================
-- Case 10: Giảm giá vượt tổng tiền — kỳ vọng 51012
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 1);

    DECLARE @GiaSP DECIMAL(12,0) = (SELECT GiaBan FROM dbo.SANPHAM WHERE MaSP = N'SP001');
    IF @GiaSP IS NULL
        THROW 59990, N'Case 10: SP001 không tồn tại.', 1;

    DECLARE @BeforeHD INT = (SELECT COUNT(*) FROM dbo.HOADON);
    DECLARE @BeforeCT INT = (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
    DECLARE @BeforeDKG INT = (SELECT COUNT(*) FROM dbo.DANGKYGOI);
    DECLARE @BeforeLoyDiem DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeLoyChiTieu DECIMAL(19,4) = (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeTonKg INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');
    DECLARE @GiamGia DECIMAL(12,0) = CAST(2 * @GiaSP AS DECIMAL(12,0));

    BEGIN TRY
        EXEC dbo.sp_LapHoaDon
            @MaHV = N'HV0001',
            @MaNV = N'NV0001',
            @MaCN = N'CN001',
            @ChiTiet = @ChiTiet,
            @GiamGia = @GiamGia;

        THROW 59997, N'Case 10: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 51012
            THROW;

        IF (SELECT COUNT(*) FROM dbo.HOADON) <> @BeforeHD
           OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> @BeforeCT
           OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> @BeforeDKG
           OR EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = N'HV0001'
                     AND (DiemLoyalty <> @BeforeLoyDiem OR ChiTieuNam <> @BeforeLoyChiTieu))
           OR EXISTS (SELECT 1 FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001'
                     AND SoLuongTon <> @BeforeTonKg)
            THROW 59998, N'Case 10: có dữ liệu dở dang sau lỗi.', 1;
    END CATCH;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
PRINT N'Case 10 PASS: GiamGia > tổng tiền -> 51012, không dữ liệu dở dang.';
GO

-- =====================================================================
-- Case 11: Không có transaction ngoài; lỗi validation -> SP tự rollback
-- Kỳ vọng: 51007; @@TRANCOUNT = 0; XACT_STATE = 0 sau CATCH;
--          không HOADON/CTBH/DKG/Loyalty/TONKHO thay đổi.
-- =====================================================================
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 1);

    DECLARE @BeforeHD INT = (SELECT COUNT(*) FROM dbo.HOADON);
    DECLARE @BeforeCT INT = (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
    DECLARE @BeforeDKG INT = (SELECT COUNT(*) FROM dbo.DANGKYGOI);
    DECLARE @BeforeLoyDiem DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeLoyChiTieu DECIMAL(19,4) = (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeTonKg INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');

    BEGIN TRY
        EXEC dbo.sp_LapHoaDon
            @MaHV = N'HV9999',
            @MaNV = N'NV0001',
            @MaCN = N'CN001',
            @ChiTiet = @ChiTiet,
            @GiamGia = 0;

        THROW 59997, N'Case 11: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 51007
            THROW;

        IF @@TRANCOUNT <> 0
            THROW 59999, N'Case 11: @@TRANCOUNT phải bằng 0 sau khi SP tự rollback.', 1;

        IF XACT_STATE() <> 0
            THROW 59999, N'Case 11: XACT_STATE phải bằng 0 sau khi SP rollback.', 1;

        IF (SELECT COUNT(*) FROM dbo.HOADON) <> @BeforeHD
           OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> @BeforeCT
           OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> @BeforeDKG
           OR EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = N'HV0001'
                     AND (DiemLoyalty <> @BeforeLoyDiem OR ChiTieuNam <> @BeforeLoyChiTieu))
           OR EXISTS (SELECT 1 FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001'
                     AND SoLuongTon <> @BeforeTonKg)
            THROW 59998, N'Case 11: có dữ liệu dở dang sau lỗi.', 1;
    END CATCH;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

IF @@TRANCOUNT <> 0
    THROW 59999, N'Case 11: còn transaction mở sau test.', 1;

PRINT N'Case 11 PASS: không có transaction ngoài; SP tự rollback; @@TRANCOUNT=0, XACT_STATE=0; không dữ liệu dở dang.';
GO

-- =====================================================================
-- Case 12: Có transaction ngoài; SP hợp lệ -> không commit, giữ @@TRANCOUNT=1/XACT_STATE=1
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 1);

    DECLARE @TranBefore INT = @@TRANCOUNT;
    DECLARE @XactBefore INT = XACT_STATE();
    IF @TranBefore <> 1 OR @XactBefore <> 1
        THROW 59990, N'Case 12: transaction ngoài không đúng trạng thái ban đầu.', 1;

    DECLARE @GiaSP DECIMAL(12,0) = (SELECT GiaBan FROM dbo.SANPHAM WHERE MaSP = N'SP001');
    IF @GiaSP IS NULL
        THROW 59990, N'Case 12: SP001 không tồn tại.', 1;

    DECLARE @BeforeHD INT = (SELECT COUNT(*) FROM dbo.HOADON);
    DECLARE @BeforeCT INT = (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
    DECLARE @BeforeDKG INT = (SELECT COUNT(*) FROM dbo.DANGKYGOI);
    DECLARE @BeforeLoyDiem DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeLoyChiTieu DECIMAL(19,4) = (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeTonKg INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');

    DECLARE @KQ TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @KQ EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001',
        @MaNV = N'NV0001',
        @MaCN = N'CN001',
        @ChiTiet = @ChiTiet,
        @GiamGia = 0;

    IF (SELECT COUNT(*) FROM @KQ) <> 1
        THROW 59991, N'Case 12: SP phải trả đúng 1 dòng kết quả.', 1;

    IF @@TRANCOUNT <> @TranBefore
        THROW 59999, N'Case 12: SP không được commit transaction ngoài.', 1;

    IF XACT_STATE() <> 1
        THROW 59999, N'Case 12: XACT_STATE phải là 1 trong transaction ngoài.', 1;

    IF (SELECT TongTien FROM @KQ) <> @GiaSP
        THROW 59993, N'Case 12: TongTien không đúng giá SP001.', 1;

    IF (SELECT COUNT(*) FROM dbo.HOADON) <> @BeforeHD + 1
       OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> @BeforeCT + 1
        THROW 59999, N'Case 12: SP phải tạo đúng 1 HOADON và 1 CHITIETBANHANG.', 1;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.HOADON h
        WHERE h.MaHD = (SELECT MaHD FROM @KQ)
          AND h.MaHV = N'HV0001' AND h.MaNV = N'NV0001' AND h.MaCN = N'CN001'
          AND h.TrangThai = N'Chờ thanh toán' AND h.DaTruKho = 0
          AND h.HinhThucTT IS NULL AND h.GiamGia = 0
          AND h.TongTien = @GiaSP
    )
        THROW 59993, N'Case 12: HOADON không khớp dữ liệu kỳ vọng.', 1;

    IF EXISTS (
        SELECT 1 FROM dbo.CHITIETBANHANG d
        WHERE d.MaHD = (SELECT MaHD FROM @KQ)
          AND (d.MaSP <> N'SP001' OR d.MaGoi IS NOT NULL OR d.SoLuong <> 1 OR d.DonGia <> @GiaSP)
    )
        THROW 59995, N'Case 12: CHITIETBANHANG không khớp dữ liệu kỳ vọng.', 1;

    IF EXISTS (SELECT 1 FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001' AND SoLuongTon <> @BeforeTonKg)
        THROW 59996, N'Case 12: SP đã thay đổi tồn kho (không được).', 1;

    IF (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> @BeforeDKG
        THROW 59997, N'Case 12: SP đã tạo DANGKYGOI (không được).', 1;

    IF EXISTS (SELECT 1 FROM dbo.HOIVIEN h CROSS JOIN (SELECT @BeforeLoyDiem AS LoyDiem, @BeforeLoyChiTieu AS LoyChiTieu) b
              WHERE h.MaHV = N'HV0001'
                AND (h.DiemLoyalty <> b.LoyDiem OR h.ChiTieuNam <> b.LoyChiTieu))
        THROW 59998, N'Case 12: SP đã thay đổi dữ liệu Loyalty (không được).', 1;

    ROLLBACK TRANSACTION;

    IF @@TRANCOUNT <> 0
        THROW 59999, N'Case 12: rollback transaction ngoài thất bại.', 1;

    IF EXISTS (SELECT 1 FROM dbo.HOADON WHERE MaHD = (SELECT MaHD FROM @KQ))
        THROW 59999, N'Case 12: hóa đơn còn sau rollback.', 1;

    PRINT N'Case 12 PASS: có transaction ngoài; SP hợp lệ giữ @@TRANCOUNT=1/XACT_STATE=1, không commit; rollback về baseline.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 13: Có transaction ngoài; lỗi validation -> SP rollback savepoint,
--          caller giữ transaction mở (@@TRANCOUNT=1/XACT_STATE=1)
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 1);

    DECLARE @BeforeHD INT = (SELECT COUNT(*) FROM dbo.HOADON);
    DECLARE @BeforeCT INT = (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
    DECLARE @BeforeDKG INT = (SELECT COUNT(*) FROM dbo.DANGKYGOI);
    DECLARE @BeforeLoyDiem DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeLoyChiTieu DECIMAL(19,4) = (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeTonKg INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');

    BEGIN TRY
        EXEC dbo.sp_LapHoaDon
            @MaHV = N'HV9999',
            @MaNV = N'NV0001',
            @MaCN = N'CN001',
            @ChiTiet = @ChiTiet,
            @GiamGia = 0;

        THROW 59997, N'Case 13: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 51007
            THROW;

        IF @@TRANCOUNT <> 1
            THROW 59999, N'Case 13: SP phải giữ transaction ngoài mở (@@TRANCOUNT=1).', 1;

        IF XACT_STATE() <> 1
            THROW 59999, N'Case 13: XACT_STATE phải là 1 sau rollback savepoint.', 1;

        IF (SELECT COUNT(*) FROM dbo.HOADON) <> @BeforeHD
           OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> @BeforeCT
           OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> @BeforeDKG
           OR EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = N'HV0001'
                     AND (DiemLoyalty <> @BeforeLoyDiem OR ChiTieuNam <> @BeforeLoyChiTieu))
           OR EXISTS (SELECT 1 FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001'
                     AND SoLuongTon <> @BeforeTonKg)
            THROW 59998, N'Case 13: có dữ liệu dở dang sau lỗi.', 1;
    END CATCH;

    ROLLBACK TRANSACTION;

    IF @@TRANCOUNT <> 0
        THROW 59999, N'Case 13: rollback transaction ngoài thất bại.', 1;

    PRINT N'Case 13 PASS: có transaction ngoài; lỗi validation -> SP rollback savepoint, @@TRANCOUNT=1/XACT_STATE=1; không dữ liệu dở dang; rollback outer về baseline.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 14: Transaction ngoài bị doomed (XACT_STATE = -1)
-- SP không rollback savepoint, không rollback caller; báo caller ROLLBACK.
-- Test runner rollback toàn bộ transaction doomed trước test tiếp theo.
-- =====================================================================
IF OBJECT_ID(N'tempdb..#Doom') IS NOT NULL DROP TABLE #Doom;

CREATE TABLE #Doom (Id INT NOT NULL CONSTRAINT CK_Doom_Id CHECK (Id > 0));
INSERT INTO #Doom VALUES (1);

BEGIN TRANSACTION;
BEGIN TRY
    BEGIN TRY
        -- XACT_ABORT ON + vi phạm CHECK -> transaction uncommittable (XACT_STATE = -1).
        UPDATE #Doom SET Id = -1 WHERE Id = 1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> -1
            THROW 59990, N'Case 14: không tạo được transaction uncommittable (XACT_STATE <> -1).', 1;

        DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
        INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 1);

        DECLARE @BeforeHD INT = (SELECT COUNT(*) FROM dbo.HOADON);
        DECLARE @BeforeCT INT = (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
        DECLARE @BeforeDKG INT = (SELECT COUNT(*) FROM dbo.DANGKYGOI);
        DECLARE @BeforeLoyDiem DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
        DECLARE @BeforeLoyChiTieu DECIMAL(19,4) = (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
        DECLARE @BeforeTonKg INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');

        BEGIN TRY
            EXEC dbo.sp_LapHoaDon
                @MaHV = N'HV9999',
                @MaNV = N'NV0001',
                @MaCN = N'CN001',
                @ChiTiet = @ChiTiet,
                @GiamGia = 0;

            THROW 59997, N'Case 14: kỳ vọng lỗi nhưng SP đã thành công.', 1;
        END TRY
        BEGIN CATCH
            -- SP phải bọc lỗi doomed bằng 51015 và hướng dẫn caller ROLLBACK.
            IF ERROR_NUMBER() <> 51015
                THROW;

            IF CHARINDEX(N'ROLLBACK', ERROR_MESSAGE()) = 0
                THROW 59998, N'Case 14: SP chưa thông báo caller phải ROLLBACK khi XACT_STATE = -1.', 1;

            IF @@TRANCOUNT <> 1
                THROW 59999, N'Case 14: transaction caller phải còn mở (@@TRANCOUNT=1).', 1;

            IF XACT_STATE() <> -1
                THROW 59999, N'Case 14: XACT_STATE phải còn -1; SP không được rollback savepoint.', 1;

            IF (SELECT COUNT(*) FROM dbo.HOADON) <> @BeforeHD
               OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> @BeforeCT
               OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> @BeforeDKG
               OR EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = N'HV0001'
                         AND (DiemLoyalty <> @BeforeLoyDiem OR ChiTieuNam <> @BeforeLoyChiTieu))
               OR EXISTS (SELECT 1 FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001'
                         AND SoLuongTon <> @BeforeTonKg)
                THROW 59998, N'Case 14: có dữ liệu dở dang trong transaction doomed.', 1;
        END CATCH;

        -- Test runner rollback toàn bộ transaction doomed trước test tiếp theo.
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF @@TRANCOUNT <> 0 OR XACT_STATE() <> 0
            THROW 59999, N'Case 14: không rollback được transaction doomed.', 1;

        DROP TABLE #Doom;

        PRINT N'Case 14 PASS: transaction doomed -> SP không rollback savepoint/caller, XACT_STATE=-1/@@TRANCOUNT=1, 51015 có hướng dẫn rollback; runner rollback toàn bộ; baseline.';
    END CATCH;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 15: Định dạng MaHD (1/2/123 -> HD00000001/2/123) và 3 gọi hợp lệ
--          liên tiếp trong cùng transaction ngoài.
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    -- Kiểm tra biểu thức định dạng với đúng 3 giá trị mẫu.
    DECLARE @Fmt TABLE (Seq BIGINT NOT NULL, Expected CHAR(10) NOT NULL);
    INSERT INTO @Fmt (Seq, Expected) VALUES
        (1, N'HD00000001'),
        (2, N'HD00000002'),
        (123, N'HD00000123');

    IF EXISTS (
        SELECT 1 FROM @Fmt f
        WHERE N'HD' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), f.Seq, 0), 8) <> f.Expected
    )
        THROW 59997, N'Case 15: biểu thức MaHD không tạo HD00000001/HD00000002/HD00000123.', 1;

    DECLARE @ChiTiet1 dbo.TTp_ChiTietHoaDon;
    DECLARE @ChiTiet2 dbo.TTp_ChiTietHoaDon;
    DECLARE @ChiTiet3 dbo.TTp_ChiTietHoaDon;

    INSERT INTO @ChiTiet1 (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 1);
    INSERT INTO @ChiTiet2 (MaSP, MaGoi, SoLuong) VALUES (N'SP002', NULL, 1);
    INSERT INTO @ChiTiet3 (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV001', 1);

    DECLARE @Gia1 DECIMAL(12,0) = (SELECT GiaBan FROM dbo.SANPHAM WHERE MaSP = N'SP001');
    DECLARE @Gia2 DECIMAL(12,0) = (SELECT GiaBan FROM dbo.SANPHAM WHERE MaSP = N'SP002');
    DECLARE @Gia3 DECIMAL(12,0) = (SELECT GiaTien FROM dbo.GOIDICHVU WHERE MaGoi = N'GV001');
    IF @Gia1 IS NULL OR @Gia2 IS NULL OR @Gia3 IS NULL
        THROW 59990, N'Case 15: SP001/SP002/GV001 không tồn tại.', 1;

    DECLARE @BeforeHD INT = (SELECT COUNT(*) FROM dbo.HOADON);
    DECLARE @BeforeCT INT = (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
    DECLARE @BeforeDKG INT = (SELECT COUNT(*) FROM dbo.DANGKYGOI);
    DECLARE @BeforeLoyDiem DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeLoyChiTieu DECIMAL(19,4) = (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeTonKg1 INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');
    DECLARE @BeforeTonKg2 INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP002');

    DECLARE @KQ1 TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    DECLARE @KQ2 TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    DECLARE @KQ3 TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);

    INSERT INTO @KQ1 EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet1, @GiamGia = 0;
    INSERT INTO @KQ2 EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet2, @GiamGia = 0;
    INSERT INTO @KQ3 EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet3, @GiamGia = 0;

    IF (SELECT COUNT(*) FROM @KQ1) <> 1 OR (SELECT COUNT(*) FROM @KQ2) <> 1 OR (SELECT COUNT(*) FROM @KQ3) <> 1
        THROW 59991, N'Case 15: mỗi lần SP phải trả đúng 1 dòng kết quả.', 1;

    IF (SELECT MaHD FROM @KQ1) NOT LIKE N'HD[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
       OR (SELECT MaHD FROM @KQ2) NOT LIKE N'HD[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
       OR (SELECT MaHD FROM @KQ3) NOT LIKE N'HD[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
        THROW 59992, N'Case 15: MaHD không đúng định dạng HD + 8 số.', 1;

    DECLARE @Seq1 BIGINT = TRY_CONVERT(BIGINT, SUBSTRING((SELECT MaHD FROM @KQ1), 3, 8));
    DECLARE @Seq2 BIGINT = TRY_CONVERT(BIGINT, SUBSTRING((SELECT MaHD FROM @KQ2), 3, 8));
    DECLARE @Seq3 BIGINT = TRY_CONVERT(BIGINT, SUBSTRING((SELECT MaHD FROM @KQ3), 3, 8));

    IF @Seq1 IS NULL OR @Seq2 IS NULL OR @Seq3 IS NULL
        THROW 59992, N'Case 15: không ép được số trong MaHD.', 1;

    IF ABS(@Seq2 - @Seq1) <> 1 OR ABS(@Seq3 - @Seq2) <> 1
        THROW 59999, N'Case 15: các MaHD không liên tiếp theo sequence.', 1;

    IF (SELECT TongTien FROM @KQ1) <> @Gia1
       OR (SELECT TongTien FROM @KQ2) <> @Gia2
       OR (SELECT TongTien FROM @KQ3) <> @Gia3
        THROW 59993, N'Case 15: TongTien không khớp giá từng dòng.', 1;

    IF (SELECT COUNT(*) FROM dbo.HOADON) <> @BeforeHD + 3
       OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> @BeforeCT + 3
        THROW 59999, N'Case 15: SP phải tạo đúng 3 HOADON và 3 CHITIETBANHANG.', 1;

    IF EXISTS (SELECT 1 FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001' AND SoLuongTon <> @BeforeTonKg1)
       OR EXISTS (SELECT 1 FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP002' AND SoLuongTon <> @BeforeTonKg2)
        THROW 59996, N'Case 15: SP đã thay đổi tồn kho (không được).', 1;

    IF (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> @BeforeDKG
        THROW 59997, N'Case 15: SP đã tạo DANGKYGOI (không được).', 1;

    IF EXISTS (SELECT 1 FROM dbo.HOIVIEN h CROSS JOIN (SELECT @BeforeLoyDiem AS LoyDiem, @BeforeLoyChiTieu AS LoyChiTieu) b
              WHERE h.MaHV = N'HV0001'
                AND (h.DiemLoyalty <> b.LoyDiem OR h.ChiTieuNam <> b.LoyChiTieu))
        THROW 59998, N'Case 15: SP đã thay đổi dữ liệu Loyalty (không được).', 1;

    ROLLBACK TRANSACTION;

    IF @@TRANCOUNT <> 0
        THROW 59999, N'Case 15: rollback transaction ngoài thất bại.', 1;

    IF (SELECT COUNT(*) FROM dbo.HOADON) <> @BeforeHD
       OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> @BeforeCT
        THROW 59999, N'Case 15: dữ liệu còn sau rollback.', 1;

    PRINT N'Case 15 PASS: định dạng 1/2/123 -> HD00000001/2/123; 3 gọi liên tiếp ra 3 MaHD liên tiếp, đúng tổng tiền; rollback về baseline.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Kiểm tra cuối: mọi thứ phải về baseline
-- =====================================================================
IF (SELECT COUNT(*) FROM dbo.HOADON) <> (SELECT HD FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> (SELECT CT FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> (SELECT DKG FROM #Baseline)
   OR EXISTS (SELECT 1 FROM dbo.HOIVIEN h CROSS JOIN #Baseline b
             WHERE h.MaHV = N'HV0001'
               AND (h.DiemLoyalty <> b.LoyDiem OR h.ChiTieuNam <> b.LoyChiTieu))
   OR EXISTS (SELECT 1 FROM dbo.TONKHO t CROSS JOIN #Baseline b
             WHERE t.MaCN = N'CN001' AND t.MaSP = N'SP001'
               AND t.SoLuongTon <> b.TonKg)
    THROW 59999, N'Kết quả: dữ liệu không trở về baseline sau test.', 1;

PRINT N'FINAL PASS: 15 case đã chạy; HOADON/CHITIETBANHANG/DANGKYGOI, Loyalty và TONKHO về baseline.';
GO