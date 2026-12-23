-- =====================================================================
-- File: tests/Functional/Test_RB06_XetHang.sql
-- Mục tiêu: Test RB06 theo quyết định D1, D1b (23/12/2026):
--   - Ngưỡng: Silver < 5tr <= Gold < 20tr <= Platinum
--   - Thanh toán -> cộng ChiTieuNam, xét hạng ngay
--   - Job sp_XetHangTheoKy: 12 tháng trượt, có thể hạ hạng, điểm không reset
-- An toàn: mỗi khối chạy trong transaction riêng và ROLLBACK.
-- =====================================================================

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET NOCOUNT ON;
SET XACT_ABORT OFF;
USE FitLifeHub;
GO

IF OBJECT_ID(N'tempdb..#KetQua') IS NOT NULL DROP TABLE #KetQua;
CREATE TABLE #KetQua (STT INT IDENTITY, TenCase NVARCHAR(200), KetQua VARCHAR(4), GhiChu NVARCHAR(400));
GO

-- =====================================================================
-- Case 1: Bảng ngưỡng đúng giá trị đã chốt
-- Case 2: Không còn hội viên nào mang hạng lệch ngưỡng
-- =====================================================================
IF (SELECT COUNT(*) FROM dbo.HangTV_Threshold) = 3
   AND EXISTS (SELECT 1 FROM dbo.HangTV_Threshold WHERE HangTV = 'Silver'   AND MinChiTieu = 0        AND MaxChiTieu = 4999999)
   AND EXISTS (SELECT 1 FROM dbo.HangTV_Threshold WHERE HangTV = 'Gold'     AND MinChiTieu = 5000000  AND MaxChiTieu = 19999999)
   AND EXISTS (SELECT 1 FROM dbo.HangTV_Threshold WHERE HangTV = 'Platinum' AND MinChiTieu = 20000000 AND MaxChiTieu IS NULL)
   AND (SELECT HangTV FROM dbo.fn_GetHangTVByChiTieu(4999999))  = 'Silver'
   AND (SELECT HangTV FROM dbo.fn_GetHangTVByChiTieu(5000000))  = 'Gold'
   AND (SELECT HangTV FROM dbo.fn_GetHangTVByChiTieu(19999999)) = 'Gold'
   AND (SELECT HangTV FROM dbo.fn_GetHangTVByChiTieu(20000000)) = 'Platinum'
    INSERT #KetQua VALUES (N'Case 1: ngưỡng đúng D1 (kể cả giá trị biên)', 'PASS', NULL);
ELSE
    INSERT #KetQua VALUES (N'Case 1: ngưỡng đúng D1 (kể cả giá trị biên)', 'FAIL', NULL);

DECLARE @Lech INT = (SELECT COUNT(*) FROM dbo.HOIVIEN hv
                     CROSS APPLY dbo.fn_GetHangTVByChiTieu(hv.ChiTieuNam) h
                     WHERE hv.HangTV <> h.HangTV);
INSERT #KetQua VALUES (N'Case 2: mọi hội viên mang hạng đúng ngưỡng',
                       CASE WHEN @Lech = 0 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Số hội viên lệch: ', @Lech));
GO

-- =====================================================================
-- Case 3-5: thanh toán -> cập nhật hạng ngay
-- =====================================================================
DECLARE @Kq TABLE (TenCase NVARCHAR(200), KetQua VARCHAR(4), GhiChu NVARCHAR(400));
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @Nay DATETIME2 = SYSDATETIME();
    DECLARE @TT TABLE (MaHD CHAR(10), TrangThai NVARCHAR(20), TongTien DECIMAL(15,0), SoDiem INT, SoGoi INT, SoStock INT);
    DECLARE @Hang VARCHAR(10), @ChiTieu DECIMAL(15,0), @Diem INT, @DiemTruoc INT;

    -- Đưa HV0003 về sát ngưỡng Gold
    UPDATE dbo.HOIVIEN SET ChiTieuNam = 4900000, HangTV = 'Silver' WHERE MaHV = N'HV0003';
    SELECT @DiemTruoc = DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0003';

    INSERT INTO dbo.HOADON (MaHD, MaHV, MaNV, MaCN, NgayLap, GiamGia, TongTien, TrangThai)
    VALUES (N'TSTRB00001', N'HV0003', N'NV0001', N'CN001', @Nay, 0,   200000, N'Chờ thanh toán'),
           (N'TSTRB00002', N'HV0003', N'NV0001', N'CN001', @Nay, 0, 15000000, N'Chờ thanh toán'),
           (N'TSTRB00003', N'HV0003', N'NV0001', N'CN001', DATEADD(MONTH, -13, @Nay), 0, 3000000, N'Chờ thanh toán');

    -- Case 3: 4.900.000 + 200.000 = 5.100.000 -> Gold
    INSERT INTO @TT EXEC dbo.sp_ThanhToanHoaDon @MaHD = N'TSTRB00001', @HinhThucTT = N'Tiền mặt';
    SELECT @Hang = HangTV, @ChiTieu = ChiTieuNam, @Diem = DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0003';
    INSERT @Kq VALUES (N'Case 3: thanh toán vượt 5tr -> nâng Gold ngay',
        CASE WHEN @Hang = 'Gold' AND @ChiTieu = 5100000 AND @Diem = @DiemTruoc + 2 THEN 'PASS' ELSE 'FAIL' END,
        CONCAT(N'Hạng=', @Hang, N' ChiTieu=', @ChiTieu, N' Điểm +', @Diem - @DiemTruoc));

    -- Case 4: + 15.000.000 = 20.100.000 -> Platinum
    INSERT INTO @TT EXEC dbo.sp_ThanhToanHoaDon @MaHD = N'TSTRB00002', @HinhThucTT = N'Thẻ';
    SELECT @Hang = HangTV, @ChiTieu = ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV = N'HV0003';
    INSERT @Kq VALUES (N'Case 4: thanh toán vượt 20tr -> nâng Platinum ngay',
        CASE WHEN @Hang = 'Platinum' AND @ChiTieu = 20100000 THEN 'PASS' ELSE 'FAIL' END,
        CONCAT(N'Hạng=', @Hang, N' ChiTieu=', @ChiTieu));

    -- Case 5: hóa đơn lập 13 tháng trước -> vẫn cộng điểm, không cộng chi tiêu kỳ này
    SELECT @DiemTruoc = DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0003';
    INSERT INTO @TT EXEC dbo.sp_ThanhToanHoaDon @MaHD = N'TSTRB00003', @HinhThucTT = N'VNPay';
    SELECT @ChiTieu = ChiTieuNam, @Diem = DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0003';
    INSERT @Kq VALUES (N'Case 5: hóa đơn ngoài kỳ 12 tháng không cộng chi tiêu, vẫn cộng điểm',
        CASE WHEN @ChiTieu = 20100000 AND @Diem = @DiemTruoc + 30 THEN 'PASS' ELSE 'FAIL' END,
        CONCAT(N'ChiTieu=', @ChiTieu, N' Điểm +', @Diem - @DiemTruoc));
END TRY
BEGIN CATCH
    INSERT @Kq VALUES (N'Case 3-5', 'FAIL', CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()));
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #KetQua (TenCase, KetQua, GhiChu) SELECT TenCase, KetQua, GhiChu FROM @Kq;
GO

-- =====================================================================
-- Case 6-8: job đêm - 12 tháng trượt, hạ hạng, chạy lại không đổi,
--           điểm loyalty không reset
-- =====================================================================
DECLARE @Kq TABLE (TenCase NVARCHAR(200), KetQua VARCHAR(4), GhiChu NVARCHAR(400));
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @HomNay DATE = CAST(SYSDATETIME() AS DATE);
    DECLARE @MocKy DATETIME2 = CAST(DATEADD(MONTH, -12, @HomNay) AS DATETIME2);
    DECLARE @R TABLE (NgayXet DATE, TinhTuNgay DATE, SoHoiVienXet INT, SoHoiVienThayDoi INT);
    DECLARE @Hang VARCHAR(10), @ChiTieu DECIMAL(15,0), @Diem INT, @DiemTruoc INT;

    -- HV0005: 1 hóa đơn 6tr vừa rơi khỏi kỳ (2 ngày trước mốc) + 1 hóa đơn 1tr trong kỳ
    INSERT INTO dbo.HOADON (MaHD, MaHV, MaNV, MaCN, NgayLap, GiamGia, HinhThucTT, TongTien, TrangThai)
    VALUES (N'TSTRB00011', N'HV0005', N'NV0001', N'CN001', DATEADD(DAY, -2, @MocKy), 0, N'Tiền mặt', 6000000, N'Đã thanh toán'),
           (N'TSTRB00012', N'HV0005', N'NV0001', N'CN001', DATEADD(DAY, -10, CAST(@HomNay AS DATETIME2)), 0, N'Thẻ', 1000000, N'Đã thanh toán');
    UPDATE dbo.HOIVIEN SET ChiTieuNam = 7000000, HangTV = 'Gold' WHERE MaHV = N'HV0005';
    SELECT @DiemTruoc = DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0005';

    INSERT INTO @R EXEC dbo.sp_XetHangTheoKy @Ngay = @HomNay;
    SELECT @Hang = HangTV, @ChiTieu = ChiTieuNam, @Diem = DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0005';

    INSERT @Kq VALUES (N'Case 6: hóa đơn rơi khỏi 12 tháng -> trừ chi tiêu, hạ Gold xuống Silver',
        CASE WHEN @Hang = 'Silver' AND @ChiTieu = 1000000 THEN 'PASS' ELSE 'FAIL' END,
        CONCAT(N'Hạng=', @Hang, N' ChiTieu=', @ChiTieu));
    INSERT @Kq VALUES (N'Case 7: job không reset điểm loyalty',
        CASE WHEN @Diem = @DiemTruoc THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Trước=', @DiemTruoc, N' Sau=', @Diem));

    DELETE FROM @R;
    INSERT INTO @R EXEC dbo.sp_XetHangTheoKy @Ngay = @HomNay;
    INSERT @Kq VALUES (N'Case 8: chạy lại job không đổi thêm dòng nào',
        CASE WHEN (SELECT SoHoiVienThayDoi FROM @R) = 0 THEN 'PASS' ELSE 'FAIL' END,
        CONCAT(N'Thay đổi: ', (SELECT SoHoiVienThayDoi FROM @R)));
END TRY
BEGIN CATCH
    INSERT @Kq VALUES (N'Case 6-8', 'FAIL', CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()));
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #KetQua (TenCase, KetQua, GhiChu) SELECT TenCase, KetQua, GhiChu FROM @Kq;
GO

-- =====================================================================
-- Case 9: đối soát toàn bộ -> ChiTieuNam = tổng hóa đơn trong kỳ (RB04)
-- =====================================================================
DECLARE @Kq TABLE (TenCase NVARCHAR(200), KetQua VARCHAR(4), GhiChu NVARCHAR(400));
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @HomNay DATE = CAST(SYSDATETIME() AS DATE);
    DECLARE @MocKy DATETIME2 = CAST(DATEADD(MONTH, -12, @HomNay) AS DATETIME2);
    DECLARE @R TABLE (NgayXet DATE, TinhTuNgay DATE, SoHoiVienXet INT, SoHoiVienThayDoi INT);

    INSERT INTO @R EXEC dbo.sp_XetHangTheoKy @Ngay = @HomNay, @TinhLaiToanBo = 1;

    DECLARE @SaiLech INT = (
        SELECT COUNT(*)
        FROM dbo.HOIVIEN hv
        CROSS APPLY (SELECT ISNULL(SUM(TongTien), 0) AS Tong FROM dbo.HOADON x
                     WHERE x.MaHV = hv.MaHV AND x.TrangThai = N'Đã thanh toán' AND x.NgayLap >= @MocKy) s
        CROSS APPLY dbo.fn_GetHangTVByChiTieu(s.Tong) h
        WHERE hv.ChiTieuNam <> s.Tong OR hv.HangTV <> h.HangTV);

    INSERT @Kq VALUES (N'Case 9: đối soát toàn bộ khớp hóa đơn trong kỳ',
        CASE WHEN @SaiLech = 0 AND (SELECT SoHoiVienXet FROM @R) = (SELECT COUNT(*) FROM dbo.HOIVIEN) THEN 'PASS' ELSE 'FAIL' END,
        CONCAT(N'Sai lệch: ', @SaiLech));
END TRY
BEGIN CATCH
    INSERT @Kq VALUES (N'Case 9', 'FAIL', CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()));
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #KetQua (TenCase, KetQua, GhiChu) SELECT TenCase, KetQua, GhiChu FROM @Kq;
GO

-- =====================================================================
-- Case 10-11: tham số sai
-- =====================================================================
DECLARE @Ma INT, @Mai DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));

SET @Ma = NULL;
BEGIN TRY EXEC dbo.sp_XetHangTheoKy @SoNgayBu = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
INSERT #KetQua VALUES (N'Case 10: SoNgayBu ngoài 1..366 -> 68001', CASE WHEN @Ma = 68001 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã nhận: ', @Ma));

SET @Ma = NULL;
BEGIN TRY EXEC dbo.sp_XetHangTheoKy @Ngay = @Mai; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
INSERT #KetQua VALUES (N'Case 11: ngày tương lai -> 68002', CASE WHEN @Ma = 68002 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã nhận: ', @Ma));
GO

-- =====================================================================
-- Tổng kết
-- =====================================================================
SELECT STT, KetQua, TenCase, GhiChu FROM #KetQua ORDER BY STT;

DECLARE @Fail INT = (SELECT COUNT(*) FROM #KetQua WHERE KetQua = 'FAIL'),
        @Tong INT = (SELECT COUNT(*) FROM #KetQua),
        @SoCaseCanCo INT = 11;
IF @Tong <> @SoCaseCanCo
BEGIN
    PRINT CONCAT(N'=== Test_RB06_XetHang: FAIL - chỉ ghi nhận ', @Tong, N'/', @SoCaseCanCo, N' case ===');
    THROW 59901, N'Test_RB06_XetHang thiếu case.', 1;
END
IF @Fail = 0
    PRINT CONCAT(N'=== Test_RB06_XetHang: PASS ', @Tong, N'/', @Tong, N' ===');
ELSE
BEGIN
    PRINT CONCAT(N'=== Test_RB06_XetHang: FAIL ', @Fail, N'/', @Tong, N' ===');
    THROW 59900, N'Test_RB06_XetHang có case FAIL.', 1;
END
GO
