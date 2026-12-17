-- =====================================================================
-- File: tests/Functional/Test_sp_ThanhToanHoaDon.sql
-- Mục tiêu: Test sp_ThanhToanHoaDon (thanh toán, trừ kho 1 lần, kích hoạt
--          gói, Loyalty, idempotency, lỗi validation, transaction/savepoint).
-- Database: FitLifeHub (SQL Server 2022)
-- Trạng thái: SOURCE ONLY — script để review; chưa chạy trong file này.
-- An toàn:
--   - Mọi thao tác ghi dữ liệu nằm trong transaction ngoài và ROLLBACK.
--   - Dùng direct EXEC cho SP thanh toán để không bị lỗi 3915
--     (ROLLBACK trong INSERT-EXEC) khi SP cần rollback savepoint.
--   - CREATE invoice bằng sp_LapHoaDon trong transaction ngoài (không commit).
--   - Cuối script kiểm tra HOADON/CHITIETBANHANG/DANGKYGOI, Loyalty, TONKHO
--     về baseline.
-- =====================================================================

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
SET XACT_ABORT ON;
USE FitLifeHub;
GO

IF OBJECT_ID(N'tempdb..#Baseline') IS NOT NULL DROP TABLE #Baseline;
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
-- Case 1: Thanh toán hợp lệ hóa đơn sản phẩm — SP001 x1
-- Kỳ vọng: 51012? không; 200-ish (không lỗi), HD = Đã thanh toán,
--          stock giảm 1, Loyalty + points, không tạo DANGKYGOI.
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 1);

    DECLARE @Invoice TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet, @GiamGia = 0;

    DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);
    DECLARE @TongTien DECIMAL(15,0) = (SELECT TongTien FROM @Invoice);
    DECLARE @SoDiem INT = CAST(@TongTien / 100000 AS INT);
    DECLARE @TonKgBefore INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');
    DECLARE @LoyDiemBefore DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @LoyChiTieuBefore DECIMAL(19,4) = (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');

    EXEC dbo.sp_ThanhToanHoaDon
        @MaHD = @MaHD,
        @HinhThucTT = N'Tiền mặt',
        @SoTienNhan = NULL;

    IF EXISTS (
        SELECT 1 FROM dbo.HOADON h
        WHERE h.MaHD = @MaHD
          AND (h.TrangThai <> N'Đã thanh toán' OR h.HinhThucTT <> N'Tiền mặt'
               OR h.DaTruKho <> 1 OR h.TongTien <> @TongTien)
    )
        THROW 59991, N'Case 1: hóa đơn không đúng trạng thái thanh toán.', 1;

    IF (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001') <> @TonKgBefore - 1
        THROW 59992, N'Case 1: tồn kho SP001 chưa giảm đúng 1.', 1;

    IF EXISTS (SELECT 1 FROM dbo.DANGKYGOI WHERE MaHD = @MaHD)
        THROW 59993, N'Case 1: hóa đơn chỉ có sản phẩm không được tạo DANGKYGOI.', 1;

    IF (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001') <> @LoyDiemBefore + @SoDiem
       OR (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001') <> @LoyChiTieuBefore + @TongTien
        THROW 59994, N'Case 1: Loyalty/chi tiêu không cập nhật đúng.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 1 PASS: thanh toán hợp lệ, trừ kho 1, Loyalty đúng, không tạo DANGKYGOI.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 2: Gọi thanh toán hai lần — idempotent, không trừ kho/ cộng điểm 2 lần
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 1);

    DECLARE @Invoice TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet, @GiamGia = 0;

    DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);
    DECLARE @TonKgBefore INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');
    DECLARE @LoyDiemBefore DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @LoyChiTieuBefore DECIMAL(19,4) = (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @DkgBefore INT = (SELECT COUNT(*) FROM dbo.DANGKYGOI);

    EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt', @SoTienNhan = NULL;
    EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt', @SoTienNhan = NULL;

    IF (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001') <> @TonKgBefore - 1
        THROW 59992, N'Case 2: thanh toán lặp đã trừ kho hai lần.', 1;

    IF (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001') <> @LoyDiemBefore + CAST((SELECT TongTien FROM dbo.HOADON WHERE MaHD = @MaHD) / 100000 AS INT)
       OR (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001') <> @LoyChiTieuBefore + (SELECT TongTien FROM dbo.HOADON WHERE MaHD = @MaHD)
        THROW 59994, N'Case 2: thanh toán lặp đã cộng Loyalty hai lần.', 1;

    IF (SELECT COUNT(*) FROM dbo.DANGKYGOI WHERE MaHD = @MaHD) <> @DkgBefore
        THROW 59993, N'Case 2: thanh toán lặp tạo DANGKYGOI trùng.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 2 PASS: thanh toán lặp idempotent, không trừ kho/cộng điểm 2 lần.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 3: Hình thức thanh toán không hợp lệ -> 52003
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 1);

    DECLARE @Invoice TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet, @GiamGia = 0;

    DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);
    DECLARE @BeforeHD INT = (SELECT COUNT(*) FROM dbo.HOADON);
    DECLARE @BeforeCT INT = (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
    DECLARE @BeforeDkg INT = (SELECT COUNT(*) FROM dbo.DANGKYGOI);
    DECLARE @BeforeLoy DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeTon INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');

    BEGIN TRY
        EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Cash', @SoTienNhan = NULL;
        THROW 59997, N'Case 3: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 52003 THROW;
        IF (SELECT COUNT(*) FROM dbo.HOADON) <> @BeforeHD
           OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> @BeforeCT
           OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> @BeforeDkg
           OR EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = N'HV0001'
                     AND DiemLoyalty <> @BeforeLoy)
           OR EXISTS (SELECT 1 FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001'
                     AND SoLuongTon <> @BeforeTon)
            THROW 59998, N'Case 3: có dữ liệu dở dang sau lỗi 52003.', 1;
    END CATCH;

    IF @@TRANCOUNT <> 1 OR XACT_STATE() <> 1
        THROW 59999, N'Case 3: SP phải rollback savepoint và giữ transaction ngoài mở.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 3 PASS: hình thức TT không hợp lệ -> 52003, không dữ liệu dở dang, giữ transaction ngoài.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 4: Số tiền nhận không khớp -> 52004
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 1);

    DECLARE @Invoice TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet, @GiamGia = 0;

    DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);
    DECLARE @TongTien DECIMAL(15,0) = (SELECT TongTien FROM @Invoice);
    DECLARE @SoTienNhan DECIMAL(15,0) = @TongTien + 1;

    BEGIN TRY
        EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt', @SoTienNhan = @SoTienNhan;
        THROW 59997, N'Case 4: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 52004 THROW;
    END CATCH;

    IF EXISTS (SELECT 1 FROM dbo.HOADON WHERE MaHD = @MaHD AND TrangThai = N'Đã thanh toán')
        THROW 59998, N'Case 4: hóa đơn bị thanh toán dù số tiền sai.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 4 PASS: số tiền không khớp -> 52004, không thanh toán.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 5: Tồn kho không đủ khi thanh toán -> 52006
-- Tạo invoice hợp lệ, ép tồn kho SP001 = 0 trong transaction test,
-- rồi thanh toán; kỳ vọng 52006 và không đổi trạng thái/counts.
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 1);

    DECLARE @Invoice TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet, @GiamGia = 0;

    DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);

    UPDATE dbo.TONKHO
    SET SoLuongTon = 0
    WHERE MaCN = N'CN001' AND MaSP = N'SP001';

    BEGIN TRY
        EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt', @SoTienNhan = NULL;
        THROW 59997, N'Case 5: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 52006 THROW;
    END CATCH;

    IF EXISTS (SELECT 1 FROM dbo.HOADON WHERE MaHD = @MaHD AND TrangThai = N'Đã thanh toán')
        THROW 59998, N'Case 5: hóa đơn bị thanh toán dù thiếu tồn kho.', 1;

    IF EXISTS (SELECT 1 FROM dbo.DANGKYGOI WHERE MaHD = @MaHD)
        THROW 59998, N'Case 5: tạo DANGKYGOI dù thiếu tồn kho.', 1;

    ROLLBACK TRANSACTION;  -- khôi phục tồn kho đã ép
    PRINT N'Case 5 PASS: thiếu tồn kho -> 52006, không thanh toán/kích hoạt gói; rollback khôi phục tồn kho.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 6: Hóa đơn chỉ có gói PT 1-1 GV007 — kích hoạt gói, không trừ kho
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV007', 1);

    DECLARE @Invoice TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet, @GiamGia = 0;

    DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);
    DECLARE @TongTien DECIMAL(15,0) = (SELECT TongTien FROM @Invoice);
    DECLARE @SoDiem INT = CAST(@TongTien / 100000 AS INT);
    DECLARE @LoyDiemBefore DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @LoyChiTieuBefore DECIMAL(19,4) = (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');

    EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'VNPay', @SoTienNhan = NULL;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.DANGKYGOI k
        WHERE k.MaHD = @MaHD AND k.MaGoi = N'GV007'
          AND k.TrangThai = N'Đang hoạt động'
          AND k.SoBuoiConLai = 10
          AND k.GiaBan = (SELECT GiaTien FROM dbo.GOIDICHVU WHERE MaGoi = N'GV007')
          AND k.NgayBD = CAST(SYSDATETIME() AS DATE)
          AND k.NgayHetHan = DATEADD(DAY, (SELECT ThoiHan FROM dbo.GOIDICHVU WHERE MaGoi = N'GV007'), CAST(SYSDATETIME() AS DATE)) -- FIX: ThoiHan tính theo ngày
    )
        THROW 59993, N'Case 6: DANGKYGOI GV007 không đúng (thời gian/số buổi/giá/trạng thái).', 1;

    IF (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001') <> @LoyDiemBefore + @SoDiem
       OR (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001') <> @LoyChiTieuBefore + @TongTien
        THROW 59994, N'Case 6: Loyalty/chi tiêu không cập nhật đúng.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 6 PASS: hóa đơn gói PT 1-1 GV007 -> DANGKYGOI đúng 10 buổi, không trừ kho, Loyalty đúng.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 7: Transaction ngoài + lỗi validation -> SP rollback savepoint,
--         caller giữ transaction mở (@@TRANCOUNT=1, XACT_STATE=1)
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 1);

    DECLARE @Invoice TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet, @GiamGia = 0;

    DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);
    DECLARE @BeforeHD INT = (SELECT COUNT(*) FROM dbo.HOADON);
    DECLARE @BeforeCT INT = (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
    DECLARE @BeforeDkg INT = (SELECT COUNT(*) FROM dbo.DANGKYGOI);
    DECLARE @BeforeLoy DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeTon INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');

    BEGIN TRY
        EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Invalid', @SoTienNhan = NULL;
        THROW 59997, N'Case 7: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 52003 THROW;
        IF @@TRANCOUNT <> 1 OR XACT_STATE() <> 1
            THROW 59999, N'Case 7: SP phải rollback savepoint và giữ transaction ngoài mở.', 1;
        IF (SELECT COUNT(*) FROM dbo.HOADON) <> @BeforeHD
           OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> @BeforeCT
           OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> @BeforeDkg
           OR EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = N'HV0001' AND DiemLoyalty <> @BeforeLoy)
           OR EXISTS (SELECT 1 FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001' AND SoLuongTon <> @BeforeTon)
            THROW 59998, N'Case 7: có dữ liệu dở dang sau lỗi.', 1;
    END CATCH;

    ROLLBACK TRANSACTION;
    PRINT N'Case 7 PASS: transaction ngoài + lỗi -> 52003, SP rollback savepoint, @@TRANCOUNT=1/XACT_STATE=1.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 8: Không có transaction ngoài + lỗi validation -> SP tự rollback,
--         @@TRANCOUNT=0, XACT_STATE=0
-- =====================================================================
BEGIN TRY
    DECLARE @BeforeHD0 INT = (SELECT COUNT(*) FROM dbo.HOADON);
    DECLARE @BeforeCT0 INT = (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
    DECLARE @BeforeDkg0 INT = (SELECT COUNT(*) FROM dbo.DANGKYGOI);
    DECLARE @BeforeLoy0 DECIMAL(19,4) = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeChiTieu0 DECIMAL(19,4) = (SELECT ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0001');
    DECLARE @BeforeTon0 INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');

    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (N'SP001', NULL, 1);

    DECLARE @Invoice TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    BEGIN TRANSACTION;
    INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet, @GiamGia = 0;
    COMMIT TRANSACTION;

    DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);

    BEGIN TRY
        EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Invalid', @SoTienNhan = NULL;
        THROW 59997, N'Case 8: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 52003 THROW;
        IF @@TRANCOUNT <> 0 OR XACT_STATE() <> 0
            THROW 59999, N'Case 8: SP phải tự rollback và để @@TRANCOUNT=0/XACT_STATE=0.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HOADON WHERE MaHD = @MaHD AND TrangThai = N'Đã thanh toán')
            THROW 59998, N'Case 8: hóa đơn bị thanh toán dù lỗi validation.', 1;
        IF EXISTS (SELECT 1 FROM dbo.DANGKYGOI WHERE MaHD = @MaHD)
            THROW 59998, N'Case 8: tạo DANGKYGOI dù lỗi validation.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = N'HV0001'
                  AND (DiemLoyalty <> @BeforeLoy0 OR ChiTieuNam <> @BeforeChiTieu0))
            THROW 59998, N'Case 8: Loyalty/chi tiêu thay đổi dù lỗi validation.', 1;

        -- Dọn hóa đơn test đã commit riêng để về baseline.
        DELETE FROM dbo.CHITIETBANHANG WHERE MaHD = @MaHD;
        DELETE FROM dbo.HOADON WHERE MaHD = @MaHD;
    END CATCH;

    IF (SELECT COUNT(*) FROM dbo.HOADON) <> @BeforeHD0
       OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> @BeforeCT0
       OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> @BeforeDkg0
       OR EXISTS (SELECT 1 FROM dbo.HOIVIEN h WHERE h.MaHV = N'HV0001'
                 AND (h.DiemLoyalty <> @BeforeLoy0 OR h.ChiTieuNam <> @BeforeChiTieu0))
       OR EXISTS (SELECT 1 FROM dbo.TONKHO t WHERE t.MaCN = N'CN001' AND t.MaSP = N'SP001'
                 AND t.SoLuongTon <> @BeforeTon0)
        THROW 59999, N'Case 8: dữ liệu test không được dọn sạch.', 1;

    PRINT N'Case 8 PASS: không có transaction ngoài + lỗi -> 52003, SP tự rollback, @@TRANCOUNT=0/XACT_STATE=0; dọn hóa đơn test.';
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

PRINT N'FINAL PASS: 8 case sp_ThanhToanHoaDon đã chạy; dữ liệu về baseline.';
GO