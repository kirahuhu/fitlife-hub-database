-- =====================================================================
-- File: tests/Functional/Test_sp_HoiVien_CRUD.sql
-- Mục tiêu: Test sp_ThemHoiVien, sp_CapNhatHoiVien, sp_NgungHoiVien
--           (RB01, RB02, RB03, RB04; mã lỗi 67001-67008)
-- An toàn: chạy trong 1 transaction và ROLLBACK (sequence không lùi).
-- Dữ liệu mẫu: HV0003 có SoDT 0920000003, CCCD 001000000003, MaThe MT0000000003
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

DECLARE @Kq TABLE (STT INT IDENTITY, TenCase NVARCHAR(200), KetQua VARCHAR(4), GhiChu NVARCHAR(400));
DECLARE @R TABLE (MaHV CHAR(10), HoTen NVARCHAR(100), SoDT VARCHAR(10), Email VARCHAR(100), CCCD CHAR(12),
                  GioiTinh NVARCHAR(5), NgaySinh DATE, NgayDangKy DATE, TrangThai NVARCHAR(20), MaThe VARCHAR(20),
                  HangTV VARCHAR(10), DiemLoyalty INT, ChiTieuNam DECIMAL(15,0));
DECLARE @N TABLE (MaHV CHAR(10), TrangThai NVARCHAR(20), DaNgungTruocDo BIT);
DECLARE @Ma INT, @HomNay DATE = CAST(SYSDATETIME() AS DATE),
        @MaHV1 CHAR(10), @MaHV2 CHAR(10), @MaHV3 CHAR(10), @So INT, @ChuaDung INT;

BEGIN TRANSACTION;
BEGIN TRY
    -- -----------------------------------------------------------------
    -- Case 1: thêm hợp lệ, hệ thống cấp mã thẻ; RB04 điểm/chi tiêu = 0
    -- -----------------------------------------------------------------
    INSERT INTO @R EXEC dbo.sp_ThemHoiVien
        @HoTen = N'  Trần Văn Test  ', @SoDT = '0981234567', @CCCD = '079123456789',
        @NgaySinh = '1999-05-20', @Email = 'test1@example.com', @GioiTinh = N'Nam';
    SELECT @MaHV1 = MaHV FROM @R;
    SET @So = TRY_CAST(SUBSTRING(@MaHV1, 3, 8) AS INT);

    INSERT @Kq SELECT N'Case 1: thêm hợp lệ, cấp MaHV/MaThe, Silver, điểm 0',
        CASE WHEN MaHV LIKE 'HV[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
              AND MaThe = 'MT' + RIGHT('0000000000' + CAST(@So AS VARCHAR(10)), 10)
              AND HoTen = N'Trần Văn Test' AND HangTV = 'Silver'
              AND DiemLoyalty = 0 AND ChiTieuNam = 0
              AND NgayDangKy = @HomNay AND TrangThai = N'Đang hoạt động'
             THEN 'PASS' ELSE 'FAIL' END,
        CONCAT(MaHV, N' / ', MaThe, N' / ', HangTV)
    FROM @R;

    -- -----------------------------------------------------------------
    -- Case 2: thêm có mã thẻ RFID riêng, không email/giới tính
    -- -----------------------------------------------------------------
    DELETE FROM @R;
    INSERT INTO @R EXEC dbo.sp_ThemHoiVien
        @HoTen = N'Lê Thị Test', @SoDT = '0981234568', @CCCD = '079123456788',
        @NgaySinh = '2001-01-01', @MaThe = 'RFID-TEST-0001';
    SELECT @MaHV2 = MaHV FROM @R;
    INSERT @Kq SELECT N'Case 2: thêm với mã thẻ RFID riêng',
        CASE WHEN MaThe = 'RFID-TEST-0001' AND Email IS NULL AND GioiTinh IS NULL AND MaHV <> @MaHV1
             THEN 'PASS' ELSE 'FAIL' END,
        CONCAT(MaHV, N' / ', MaThe)
    FROM @R;

    -- -----------------------------------------------------------------
    -- Case 3-9: dữ liệu sai
    -- -----------------------------------------------------------------
    SET @Ma = NULL;
    BEGIN TRY EXEC dbo.sp_ThemHoiVien @HoTen = N'   ', @SoDT = '0981111111', @CCCD = '079111111111', @NgaySinh = '2000-01-01'; END TRY
    BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
    INSERT @Kq VALUES (N'Case 3: họ tên trống -> 67001 (RB01)', CASE WHEN @Ma = 67001 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã: ', @Ma));

    SET @Ma = NULL;
    BEGIN TRY EXEC dbo.sp_ThemHoiVien @HoTen = N'A', @SoDT = '0981111111', @CCCD = NULL, @NgaySinh = '2000-01-01'; END TRY
    BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
    INSERT @Kq VALUES (N'Case 4: thiếu CCCD -> 67002', CASE WHEN @Ma = 67002 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã: ', @Ma));

    SET @Ma = NULL;
    BEGIN TRY EXEC dbo.sp_ThemHoiVien @HoTen = N'A', @SoDT = '098111111', @CCCD = '079111111111', @NgaySinh = '2000-01-01'; END TRY
    BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
    INSERT @Kq VALUES (N'Case 5: SĐT 9 số -> 67003', CASE WHEN @Ma = 67003 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã: ', @Ma));

    SET @Ma = NULL;
    BEGIN TRY EXEC dbo.sp_ThemHoiVien @HoTen = N'A', @SoDT = '0981111111', @CCCD = '079111111111', @NgaySinh = @HomNay; END TRY
    BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
    INSERT @Kq VALUES (N'Case 6: ngày sinh = ngày đăng ký -> 67003', CASE WHEN @Ma = 67003 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã: ', @Ma));

    SET @Ma = NULL;
    BEGIN TRY EXEC dbo.sp_ThemHoiVien @HoTen = N'A', @SoDT = '0920000003', @CCCD = '079111111111', @NgaySinh = '2000-01-01'; END TRY
    BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
    INSERT @Kq VALUES (N'Case 7: trùng SĐT của HV0003 -> 67004 (RB02)', CASE WHEN @Ma = 67004 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã: ', @Ma));

    SET @Ma = NULL;
    BEGIN TRY EXEC dbo.sp_ThemHoiVien @HoTen = N'A', @SoDT = '0981111111', @CCCD = '001000000003', @NgaySinh = '2000-01-01'; END TRY
    BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
    INSERT @Kq VALUES (N'Case 8: trùng CCCD của HV0003 -> 67005 (RB02)', CASE WHEN @Ma = 67005 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã: ', @Ma));

    SET @Ma = NULL;
    BEGIN TRY EXEC dbo.sp_ThemHoiVien @HoTen = N'A', @SoDT = '0981111111', @CCCD = '079111111111', @NgaySinh = '2000-01-01', @MaThe = 'MT0000000003'; END TRY
    BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
    INSERT @Kq VALUES (N'Case 9: trùng mã thẻ của HV0003 -> 67006 (RB02)', CASE WHEN @Ma = 67006 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã: ', @Ma));

    -- -----------------------------------------------------------------
    -- Case 10: số kế tiếp đã bị chiếm (nhập tay) -> SP bỏ qua, cấp số sau
    -- -----------------------------------------------------------------
    SET @So = NEXT VALUE FOR dbo.Seq_MaHV;
    SET @ChuaDung = @So + 1;
    INSERT INTO dbo.HOIVIEN (MaHV, HoTen, SoDT, CCCD, NgaySinh, NgayDangKy, TrangThai, MaThe, HangTV)
    VALUES ('HV' + RIGHT('00000000' + CAST(@ChuaDung AS VARCHAR(8)), 8), N'Chiếm số', '0981234569', '079123456787',
            '2000-01-01', @HomNay, N'Đang hoạt động', 'MT' + RIGHT('0000000000' + CAST(@ChuaDung AS VARCHAR(10)), 10), 'Silver');
    DELETE FROM @R;
    INSERT INTO @R EXEC dbo.sp_ThemHoiVien
        @HoTen = N'Phạm Test', @SoDT = '0981234570', @CCCD = '079123456786', @NgaySinh = '1995-03-03';
    SELECT @MaHV3 = MaHV FROM @R;
    INSERT @Kq VALUES (N'Case 10: mã kế tiếp đã có -> cấp mã chưa dùng',
        CASE WHEN TRY_CAST(SUBSTRING(@MaHV3, 3, 8) AS INT) > @ChuaDung THEN 'PASS' ELSE 'FAIL' END,
        CONCAT(N'Số bị chiếm ', @ChuaDung, N', cấp ', @MaHV3));

    -- -----------------------------------------------------------------
    -- Case 11: cập nhật SĐT + xóa email; không đụng dữ liệu tổng hợp
    -- -----------------------------------------------------------------
    UPDATE dbo.HOIVIEN SET DiemLoyalty = 15, ChiTieuNam = 6000000, HangTV = 'Gold' WHERE MaHV = @MaHV1;
    DELETE FROM @R;
    INSERT INTO @R EXEC dbo.sp_CapNhatHoiVien @MaHV = @MaHV1, @SoDT = '0987654321', @Email = '';
    INSERT @Kq SELECT N'Case 11: cập nhật SĐT, xóa email, giữ hạng/điểm/chi tiêu',
        CASE WHEN SoDT = '0987654321' AND Email IS NULL AND HoTen = N'Trần Văn Test'
              AND GioiTinh = N'Nam' AND CCCD = '079123456789'
              AND DiemLoyalty = 15 AND ChiTieuNam = 6000000 AND HangTV = 'Gold'
             THEN 'PASS' ELSE 'FAIL' END,
        CONCAT(SoDT, N' / ', ISNULL(Email, N'NULL'), N' / ', HangTV)
    FROM @R;

    -- -----------------------------------------------------------------
    -- Case 12-15: cập nhật sai
    -- -----------------------------------------------------------------
    SET @Ma = NULL;
    BEGIN TRY EXEC dbo.sp_CapNhatHoiVien @MaHV = @MaHV1, @SoDT = '0920000003'; END TRY
    BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
    INSERT @Kq VALUES (N'Case 12: đổi SĐT thành SĐT của HV0003 -> 67004 (RB02)', CASE WHEN @Ma = 67004 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã: ', @Ma));

    SET @Ma = NULL;
    BEGIN TRY EXEC dbo.sp_CapNhatHoiVien @MaHV = @MaHV1, @HoTen = N''; END TRY
    BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
    INSERT @Kq VALUES (N'Case 13: xóa trống họ tên -> 67001 (RB01)', CASE WHEN @Ma = 67001 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã: ', @Ma));

    SET @Ma = NULL;
    BEGIN TRY EXEC dbo.sp_CapNhatHoiVien @MaHV = 'HVKHONGCO', @HoTen = N'X'; END TRY
    BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
    INSERT @Kq VALUES (N'Case 14: hội viên không tồn tại -> 67007', CASE WHEN @Ma = 67007 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã: ', @Ma));

    SET @Ma = NULL;
    BEGIN TRY EXEC dbo.sp_CapNhatHoiVien @MaHV = @MaHV1, @TrangThai = N'Tạm khóa'; END TRY
    BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
    INSERT @Kq VALUES (N'Case 15: trạng thái ngoài miền -> 67003', CASE WHEN @Ma = 67003 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã: ', @Ma));

    -- -----------------------------------------------------------------
    -- Case 16-17: ngưng (xóa mềm), gọi lại không lỗi
    -- -----------------------------------------------------------------
    INSERT INTO @N EXEC dbo.sp_NgungHoiVien @MaHV = @MaHV2;
    INSERT INTO @N EXEC dbo.sp_NgungHoiVien @MaHV = @MaHV2;
    INSERT @Kq VALUES (N'Case 16: ngưng hội viên = đổi trạng thái, không xóa dòng; gọi lại không lỗi',
        CASE WHEN (SELECT COUNT(*) FROM @N WHERE TrangThai = N'Ngưng hoạt động') = 2
              AND (SELECT COUNT(*) FROM @N WHERE DaNgungTruocDo = 0) = 1
              AND (SELECT COUNT(*) FROM @N WHERE DaNgungTruocDo = 1) = 1
              AND EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = @MaHV2)
             THEN 'PASS' ELSE 'FAIL' END, NULL);

    SET @Ma = NULL;
    BEGIN TRY EXEC dbo.sp_NgungHoiVien @MaHV = 'HVKHONGCO'; END TRY
    BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
    INSERT @Kq VALUES (N'Case 17: ngưng hội viên không tồn tại -> 67007', CASE WHEN @Ma = 67007 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Mã: ', @Ma));

    -- Case 18: lỗi nghiệp vụ không làm hỏng transaction của bên gọi
    INSERT @Kq VALUES (N'Case 18: sau các lỗi 67xxx transaction vẫn dùng tiếp được',
        CASE WHEN XACT_STATE() = 1 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'XACT_STATE = ', XACT_STATE()));
END TRY
BEGIN CATCH
    INSERT @Kq VALUES (N'Lỗi ngoài dự kiến', 'FAIL', CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()));
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #KetQua (TenCase, KetQua, GhiChu) SELECT TenCase, KetQua, GhiChu FROM @Kq ORDER BY STT;
GO

-- =====================================================================
-- Tổng kết
-- =====================================================================
SELECT STT, KetQua, TenCase, GhiChu FROM #KetQua ORDER BY STT;

DECLARE @Fail INT = (SELECT COUNT(*) FROM #KetQua WHERE KetQua = 'FAIL'),
        @Tong INT = (SELECT COUNT(*) FROM #KetQua),
        @SoCaseCanCo INT = 18;
IF @Tong <> @SoCaseCanCo
BEGIN
    PRINT CONCAT(N'=== Test_sp_HoiVien_CRUD: FAIL - chỉ ghi nhận ', @Tong, N'/', @SoCaseCanCo, N' case ===');
    THROW 59901, N'Test_sp_HoiVien_CRUD thiếu case.', 1;
END
IF @Fail = 0
    PRINT CONCAT(N'=== Test_sp_HoiVien_CRUD: PASS ', @Tong, N'/', @Tong, N' ===');
ELSE
BEGIN
    PRINT CONCAT(N'=== Test_sp_HoiVien_CRUD: FAIL ', @Fail, N'/', @Tong, N' ===');
    THROW 59900, N'Test_sp_HoiVien_CRUD có case FAIL.', 1;
END
GO
