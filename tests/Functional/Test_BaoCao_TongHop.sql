-- =====================================================================
-- File: tests/Functional/Test_BaoCao_TongHop.sql
-- Mục tiêu: Test bài toán 3 - indexed view doanh thu, bảng tổng hợp
--           check-in theo giờ và 2 SP báo cáo (26_BaoCao_TongHop.sql)
-- RB Mapping: RB04 (tổng hợp phải khớp giao dịch gốc)
-- An toàn: mỗi case chạy trong transaction riêng và ROLLBACK.
--          So sánh với phép tính trực tiếp trên bảng gốc nên chạy được trên
--          DB có sẵn dữ liệu.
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
-- Case 1: View có clustered index (được lưu sẵn)
-- =====================================================================
IF OBJECTPROPERTY(OBJECT_ID(N'dbo.vw_DoanhThu_CN_Ngay'), 'IsIndexed') = 1
   AND OBJECTPROPERTY(OBJECT_ID(N'dbo.vw_DoanhThu_CN_Ngay'), 'IsSchemaBound') = 1
    INSERT #KetQua VALUES (N'Case 1: vw_DoanhThu_CN_Ngay là indexed view', 'PASS', NULL);
ELSE
    INSERT #KetQua VALUES (N'Case 1: vw_DoanhThu_CN_Ngay là indexed view', 'FAIL', N'View chưa có clustered index');
GO

-- =====================================================================
-- Case 2 + 3: View khớp bảng gốc; chỉ tính hóa đơn 'Đã thanh toán';
--             đổi trạng thái thì view tự cập nhật
-- =====================================================================
DECLARE @Kq TABLE (TenCase NVARCHAR(200), KetQua VARCHAR(4), GhiChu NVARCHAR(400));
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @HomQua DATETIME2 = DATEADD(HOUR, 10, CAST(DATEADD(DAY, -1, CAST(SYSDATETIME() AS DATE)) AS DATETIME2));

    INSERT INTO dbo.HOADON (MaHD, MaHV, MaNV, MaCN, NgayLap, GiamGia, HinhThucTT, TongTien, TrangThai)
    VALUES (N'TSTBC00001', N'HV0003', N'NV0001', N'CN001', @HomQua,                    0, N'Tiền mặt', 1500000, N'Đã thanh toán'),
           (N'TSTBC00002', N'HV0004', N'NV0001', N'CN001', DATEADD(HOUR, 2, @HomQua),  0, N'Thẻ',      2500000, N'Đã thanh toán'),
           (N'TSTBC00003', N'HV0005', N'NV0002', N'CN002', @HomQua,                    0, N'VNPay',     700000, N'Đã thanh toán'),
           (N'TSTBC00004', N'HV0006', N'NV0001', N'CN001', @HomQua,                    0, NULL,        900000, N'Chờ thanh toán'),
           (N'TSTBC00005', N'HV0007', N'NV0001', N'CN001', @HomQua,                    0, NULL,        800000, N'Đã hủy');

    -- Case 2: so toàn bộ view với GROUP BY trên bảng gốc (hai chiều)
    DECLARE @Lech INT;
    WITH Goc AS (
        SELECT MaCN, CAST(NgayLap AS DATE) AS Ngay, SUM(TongTien) AS DoanhThu, COUNT_BIG(*) AS SoHoaDon
        FROM dbo.HOADON WHERE TrangThai = N'Đã thanh toán'
        GROUP BY MaCN, CAST(NgayLap AS DATE)
    ), V AS (
        SELECT MaCN, Ngay, DoanhThu, SoHoaDon FROM dbo.vw_DoanhThu_CN_Ngay WITH (NOEXPAND)
    )
    SELECT @Lech = (SELECT COUNT(*) FROM (SELECT * FROM Goc EXCEPT SELECT * FROM V) a)
                 + (SELECT COUNT(*) FROM (SELECT * FROM V EXCEPT SELECT * FROM Goc) b);

    IF @Lech = 0
        INSERT @Kq VALUES (N'Case 2: indexed view khớp bảng gốc, bỏ hóa đơn chờ/hủy', 'PASS', NULL);
    ELSE
        INSERT @Kq VALUES (N'Case 2: indexed view khớp bảng gốc, bỏ hóa đơn chờ/hủy', 'FAIL', CONCAT(N'Số dòng lệch: ', @Lech));

    -- Case 3: thanh toán hóa đơn đang chờ -> doanh thu CN001 hôm qua tăng 900.000
    DECLARE @Truoc DECIMAL(15,0), @Sau DECIMAL(15,0), @NgayHQ DATE = CAST(@HomQua AS DATE);
    SELECT @Truoc = DoanhThu FROM dbo.vw_DoanhThu_CN_Ngay WITH (NOEXPAND) WHERE MaCN = N'CN001' AND Ngay = @NgayHQ;

    UPDATE dbo.HOADON SET TrangThai = N'Đã thanh toán', HinhThucTT = N'Tiền mặt' WHERE MaHD = N'TSTBC00004';

    SELECT @Sau = DoanhThu FROM dbo.vw_DoanhThu_CN_Ngay WITH (NOEXPAND) WHERE MaCN = N'CN001' AND Ngay = @NgayHQ;

    IF @Sau - @Truoc = 900000
        INSERT @Kq VALUES (N'Case 3: thanh toán xong view tự cập nhật', 'PASS', NULL);
    ELSE
        INSERT @Kq VALUES (N'Case 3: thanh toán xong view tự cập nhật', 'FAIL', CONCAT(N'Trước=', @Truoc, N' Sau=', @Sau));
END TRY
BEGIN CATCH
    INSERT @Kq VALUES (N'Case 2-3', 'FAIL', CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()));
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
-- Kết quả ghi vào table variable để không bị ROLLBACK xóa
INSERT #KetQua (TenCase, KetQua, GhiChu) SELECT TenCase, KetQua, GhiChu FROM @Kq;
GO

-- =====================================================================
-- Case 4: sp_BaoCao_DoanhThu theo THANG / QUY / NAM / toàn hệ thống
--         khớp phép tính trực tiếp trên HOADON
-- =====================================================================
DECLARE @Kq TABLE (TenCase NVARCHAR(200), KetQua VARCHAR(4), GhiChu NVARCHAR(400));
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @HomQua DATETIME2 = DATEADD(HOUR, 9, CAST(DATEADD(DAY, -1, CAST(SYSDATETIME() AS DATE)) AS DATETIME2));
    INSERT INTO dbo.HOADON (MaHD, MaHV, MaNV, MaCN, NgayLap, GiamGia, HinhThucTT, TongTien, TrangThai)
    VALUES (N'TSTBC00011', N'HV0003', N'NV0001', N'CN001', @HomQua, 0, N'Tiền mặt', 1200000, N'Đã thanh toán'),
           (N'TSTBC00012', N'HV0005', N'NV0002', N'CN002', @HomQua, 0, N'Thẻ',      3400000, N'Đã thanh toán');

    DECLARE @Tu DATE = DATEFROMPARTS(YEAR(@HomQua), 1, 1),
            @Den DATE = DATEFROMPARTS(YEAR(@HomQua), 12, 31);

    DECLARE @R TABLE (KyBatDau DATE, MaCN CHAR(5) NULL, TenCN NVARCHAR(100), DoanhThu DECIMAL(38,0), SoHoaDon INT);
    DECLARE @Loi NVARCHAR(400) = N'';

    -- THANG, CN001
    INSERT INTO @R EXEC dbo.sp_BaoCao_DoanhThu @TuNgay = @Tu, @DenNgay = @Den, @Nhom = 'THANG', @MaCN = N'CN001';
    IF EXISTS (
        SELECT KyBatDau, DoanhThu, SoHoaDon FROM @R
        EXCEPT
        SELECT DATEFROMPARTS(YEAR(NgayLap), MONTH(NgayLap), 1), SUM(TongTien), COUNT(*)
        FROM dbo.HOADON
        WHERE MaCN = N'CN001' AND TrangThai = N'Đã thanh toán'
          AND NgayLap >= @Tu AND NgayLap < DATEADD(DAY, 1, CAST(@Den AS DATETIME2))
        GROUP BY DATEFROMPARTS(YEAR(NgayLap), MONTH(NgayLap), 1))
       OR NOT EXISTS (SELECT 1 FROM @R)
        SET @Loi += N'[THANG lệch] ';

    -- QUY, mọi chi nhánh: tổng phải bằng tổng gốc
    DELETE FROM @R;
    INSERT INTO @R EXEC dbo.sp_BaoCao_DoanhThu @TuNgay = @Tu, @DenNgay = @Den, @Nhom = 'QUY';
    IF (SELECT SUM(DoanhThu) FROM @R) <>
       (SELECT SUM(TongTien) FROM dbo.HOADON WHERE TrangThai = N'Đã thanh toán'
          AND NgayLap >= @Tu AND NgayLap < DATEADD(DAY, 1, CAST(@Den AS DATETIME2)))
        SET @Loi += N'[QUY lệch] ';

    -- NAM, toàn hệ thống: đúng 1 dòng, MaCN NULL
    DELETE FROM @R;
    INSERT INTO @R EXEC dbo.sp_BaoCao_DoanhThu @TuNgay = @Tu, @DenNgay = @Den, @Nhom = 'NAM', @GopToanHeThong = 1;
    IF (SELECT COUNT(*) FROM @R) <> 1 OR EXISTS (SELECT 1 FROM @R WHERE MaCN IS NOT NULL)
       OR (SELECT SUM(DoanhThu) FROM @R) <>
          (SELECT SUM(TongTien) FROM dbo.HOADON WHERE TrangThai = N'Đã thanh toán'
             AND NgayLap >= @Tu AND NgayLap < DATEADD(DAY, 1, CAST(@Den AS DATETIME2)))
        SET @Loi += N'[NAM toàn hệ thống lệch] ';

    IF @Loi = N''
        INSERT @Kq VALUES (N'Case 4: sp_BaoCao_DoanhThu THANG/QUY/NAM khớp bảng gốc', 'PASS', NULL);
    ELSE
        INSERT @Kq VALUES (N'Case 4: sp_BaoCao_DoanhThu THANG/QUY/NAM khớp bảng gốc', 'FAIL', @Loi);
END TRY
BEGIN CATCH
    INSERT @Kq VALUES (N'Case 4', 'FAIL', CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()));
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
-- Kết quả ghi vào table variable để không bị ROLLBACK xóa
INSERT #KetQua (TenCase, KetQua, GhiChu) SELECT TenCase, KetQua, GhiChu FROM @Kq;
GO

-- =====================================================================
-- Case 5 + 6 + 7: tổng hợp check-in hôm qua; chạy lại không bị nhân đôi;
--                 báo cáo ghép phần tổng hợp (hôm qua) + trực tiếp (hôm nay)
-- =====================================================================
DECLARE @Kq TABLE (TenCase NVARCHAR(200), KetQua VARCHAR(4), GhiChu NVARCHAR(400));
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @NgayHQ DATE = DATEADD(DAY, -1, CAST(SYSDATETIME() AS DATE));
    DECLARE @HQ DATETIME2 = CAST(@NgayHQ AS DATETIME2);
    DECLARE @HN DATETIME2 = CAST(CAST(SYSDATETIME() AS DATE) AS DATETIME2);

    -- Hôm qua: HV0003 vào 2 lần (7h, 18h), HV0004 vào 7h; hôm nay: HV0005 vào 0h05
    INSERT INTO dbo.CHECKIN (MaHV, MaCN, TGVao, TGRa, CuaKiemSoat)
    VALUES (N'HV0003', N'CN001', DATEADD(MINUTE,  7*60 + 1, @HQ), DATEADD(MINUTE,  8*60, @HQ), 'C01'),
           (N'HV0004', N'CN001', DATEADD(MINUTE,  7*60 + 2, @HQ), DATEADD(MINUTE,  8*60, @HQ), 'C01'),
           (N'HV0003', N'CN001', DATEADD(MINUTE, 18*60 + 3, @HQ), DATEADD(MINUTE, 19*60, @HQ), 'C02'),
           (N'HV0005', N'CN001', DATEADD(MINUTE, 5, @HN), NULL, 'C01');

    DECLARE @Th TABLE (Ngay DATE, SoDongTongHop INT);
    INSERT INTO @Th EXEC dbo.sp_TongHop_CheckIn @Ngay = @NgayHQ;
    INSERT INTO @Th EXEC dbo.sp_TongHop_CheckIn @Ngay = @NgayHQ;   -- chạy lại lần 2

    -- Case 5: bảng tổng hợp khớp CHECKIN gốc của hôm qua
    DECLARE @Lech INT;
    WITH Goc AS (
        SELECT MaCN, CAST(DATEPART(HOUR, TGVao) AS TINYINT) AS Gio, COUNT(*) AS SoLuotVao, COUNT(DISTINCT MaHV) AS SoHoiVien
        FROM dbo.CHECKIN WHERE TGVao >= @HQ AND TGVao < @HN
        GROUP BY MaCN, DATEPART(HOUR, TGVao)
    ), T AS (
        SELECT MaCN, Gio, SoLuotVao, SoHoiVien FROM dbo.TONGHOP_CHECKIN_GIO WHERE Ngay = @NgayHQ
    )
    SELECT @Lech = (SELECT COUNT(*) FROM (SELECT * FROM Goc EXCEPT SELECT * FROM T) a)
                 + (SELECT COUNT(*) FROM (SELECT * FROM T EXCEPT SELECT * FROM Goc) b);

    IF @Lech = 0 AND EXISTS (SELECT 1 FROM dbo.TONGHOP_CHECKIN_GIO WHERE Ngay = @NgayHQ AND MaCN = N'CN001' AND Gio = 7 AND SoLuotVao >= 2)
        INSERT @Kq VALUES (N'Case 5: TONGHOP_CHECKIN_GIO khớp CHECKIN gốc', 'PASS', NULL);
    ELSE
        INSERT @Kq VALUES (N'Case 5: TONGHOP_CHECKIN_GIO khớp CHECKIN gốc', 'FAIL', CONCAT(N'Số dòng lệch: ', @Lech));

    -- Case 6: chạy 2 lần cho cùng số dòng (xóa rồi tính lại, không cộng dồn)
    IF (SELECT COUNT(DISTINCT SoDongTongHop) FROM @Th) = 1
        INSERT @Kq VALUES (N'Case 6: sp_TongHop_CheckIn chạy lại không nhân đôi', 'PASS', NULL);
    ELSE
        INSERT @Kq VALUES (N'Case 6: sp_TongHop_CheckIn chạy lại không nhân đôi', 'FAIL', NULL);

    -- Case 7: báo cáo hôm qua..hôm nay cho CN001
    DECLARE @R TABLE (Ngay DATE, MaCN CHAR(5), TenCN NVARCHAR(100), Gio TINYINT, SoLuotVao INT, SoHoiVien INT, Nguon VARCHAR(10), SucChua INT, TyLeLapDay DECIMAL(9,2));
    DECLARE @NgayHN DATE = CAST(@HN AS DATE);
    INSERT INTO @R EXEC dbo.sp_BaoCao_CheckInKhungGio @TuNgay = @NgayHQ, @DenNgay = @NgayHN, @MaCN = N'CN001';

    DECLARE @TongBaoCao INT = (SELECT SUM(SoLuotVao) FROM @R),
            @TongGoc INT = (SELECT COUNT(*) FROM dbo.CHECKIN
                            WHERE MaCN = N'CN001' AND TGVao >= @HQ AND TGVao < DATEADD(DAY, 1, @HN));

    IF @TongBaoCao = @TongGoc
       AND NOT EXISTS (SELECT 1 FROM @R WHERE Ngay = @NgayHQ AND Nguon <> 'TONGHOP')
       AND NOT EXISTS (SELECT 1 FROM @R WHERE Ngay = @NgayHN AND Nguon <> 'TRUCTIEP')
       AND EXISTS (SELECT 1 FROM @R WHERE Ngay = @NgayHN)
        INSERT @Kq VALUES (N'Case 7: báo cáo ghép tổng hợp (hôm qua) + trực tiếp (hôm nay)', 'PASS', NULL);
    ELSE
        INSERT @Kq VALUES (N'Case 7: báo cáo ghép tổng hợp (hôm qua) + trực tiếp (hôm nay)', 'FAIL',
                               CONCAT(N'Báo cáo=', @TongBaoCao, N' Gốc=', @TongGoc));

    -- Case 12: tỷ lệ lấp đầy = lượt vào trong giờ / sức chứa * 100, ở cả phần tổng hợp và trực tiếp
    UPDATE dbo.CHINHANH SET SucChua = 40 WHERE MaCN = N'CN001';
    DELETE FROM @R;
    INSERT INTO @R EXEC dbo.sp_BaoCao_CheckInKhungGio @TuNgay = @NgayHQ, @DenNgay = @NgayHN, @MaCN = N'CN001';
    IF (SELECT COUNT(DISTINCT Nguon) FROM @R) = 2
       AND NOT EXISTS (SELECT 1 FROM @R WHERE SucChua <> 40 OR TyLeLapDay IS NULL OR TyLeLapDay <> CAST(SoLuotVao * 2.5 AS DECIMAL(9,2)))
        INSERT @Kq VALUES (N'Case 12: tỷ lệ lấp đầy = lượt vào / sức chứa', 'PASS', NULL);
    ELSE
        INSERT @Kq VALUES (N'Case 12: tỷ lệ lấp đầy = lượt vào / sức chứa', 'FAIL', NULL);
END TRY
BEGIN CATCH
    INSERT @Kq VALUES (N'Case 5-7, 12', 'FAIL', CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()));
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
-- Kết quả ghi vào table variable để không bị ROLLBACK xóa
INSERT #KetQua (TenCase, KetQua, GhiChu) SELECT TenCase, KetQua, GhiChu FROM @Kq;
GO

-- =====================================================================
-- Case 8-11: tham số sai -> đúng mã lỗi
-- =====================================================================
DECLARE @HomNay DATE = CAST(SYSDATETIME() AS DATE);
DECLARE @Ma INT;

SET @Ma = NULL;
BEGIN TRY EXEC dbo.sp_TongHop_CheckIn @Ngay = @HomNay; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
INSERT #KetQua VALUES (N'Case 8: tổng hợp ngày chưa kết thúc -> 66001',
                       CASE WHEN @Ma = 66001 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã nhận: ', @Ma));

DECLARE @Mai DATE = DATEADD(DAY, 1, @HomNay);
SET @Ma = NULL;
BEGIN TRY EXEC dbo.sp_BaoCao_DoanhThu @TuNgay = @Mai, @DenNgay = @HomNay; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
INSERT #KetQua VALUES (N'Case 9: TuNgay > DenNgay -> 66002',
                       CASE WHEN @Ma = 66002 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã nhận: ', @Ma));

SET @Ma = NULL;
BEGIN TRY EXEC dbo.sp_BaoCao_DoanhThu @TuNgay = @HomNay, @DenNgay = @HomNay, @Nhom = 'TUAN'; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
INSERT #KetQua VALUES (N'Case 10: kiểu nhóm sai -> 66003',
                       CASE WHEN @Ma = 66003 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã nhận: ', @Ma));

SET @Ma = NULL;
BEGIN TRY EXEC dbo.sp_BaoCao_CheckInKhungGio @TuNgay = @HomNay, @DenNgay = @HomNay, @MaCN = 'CN999'; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
INSERT #KetQua VALUES (N'Case 11: chi nhánh không tồn tại -> 66004',
                       CASE WHEN @Ma = 66004 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã nhận: ', @Ma));

SET @Ma = NULL;
BEGIN TRY UPDATE dbo.CHINHANH SET SucChua = 0 WHERE MaCN = 'CN001'; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
INSERT #KetQua VALUES (N'Case 13: sức chứa phải lớn hơn 0 -> 547',
                       CASE WHEN @Ma = 547 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã nhận: ', @Ma));
GO

-- =====================================================================
-- Tổng kết
-- =====================================================================
SELECT STT, KetQua, TenCase, GhiChu FROM #KetQua ORDER BY STT;

DECLARE @Fail INT = (SELECT COUNT(*) FROM #KetQua WHERE KetQua = 'FAIL'),
        @Tong INT = (SELECT COUNT(*) FROM #KetQua),
        @SoCaseCanCo INT = 13;
IF @Tong <> @SoCaseCanCo
BEGIN
    PRINT CONCAT(N'=== Test_BaoCao_TongHop: FAIL - chỉ ghi nhận ', @Tong, N'/', @SoCaseCanCo, N' case ===');
    THROW 59901, N'Test_BaoCao_TongHop thiếu case.', 1;
END
IF @Fail = 0
    PRINT CONCAT(N'=== Test_BaoCao_TongHop: PASS ', @Tong, N'/', @Tong, N' ===');
ELSE
BEGIN
    PRINT CONCAT(N'=== Test_BaoCao_TongHop: FAIL ', @Fail, N'/', @Tong, N' ===');
    THROW 59900, N'Test_BaoCao_TongHop có case FAIL.', 1;
END
GO
