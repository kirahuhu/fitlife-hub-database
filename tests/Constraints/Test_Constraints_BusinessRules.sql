-- =====================================================================
-- File: tests/Constraints/Test_Constraints_BusinessRules.sql
-- Mục tiêu: Test PK, FK, UNIQUE, CHECK, DEFAULT constraints + RB01-RB38
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

-- =====================================================================
-- Test Helper: Assert function
-- =====================================================================
CREATE OR ALTER PROCEDURE dbo.test_AssertEqual
    @Actual SQL_VARIANT,
    @Expected SQL_VARIANT,
    @TestName NVARCHAR(200)
AS
BEGIN
    IF @Actual = @Expected
        PRINT N'[PASS] ' + @TestName;
    ELSE
    BEGIN
        DECLARE @Msg NVARCHAR(2048) = N'Test failed: ' + @TestName;
        PRINT N'[FAIL] ' + @TestName + N' - Expected: ' + CAST(@Expected AS NVARCHAR(MAX)) + N', Actual: ' + CAST(@Actual AS NVARCHAR(MAX));
        THROW 50000, @Msg, 1;
    END
END;
GO

-- =====================================================================
-- 1. PK Tests
-- =====================================================================
PRINT N'=== PK Tests ===';

-- 1.1 PK_HOIVIEN duplicate
BEGIN TRY
    INSERT INTO dbo.HOIVIEN (MaHV, HoTen, SoDT, CCCD, NgaySinh, NgayDangKy, TrangThai, MaThe, HangTV, DiemLoyalty, ChiTieuNam)
    VALUES (N'HV0001', N'Test', N'0999999999', N'000000000001', '2000-01-01', GETDATE(), N'Đang hoạt động', N'MT_TEST', N'Silver', 0, 0);
    PRINT N'[FAIL] PK_HOIVIEN duplicate should throw';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 2627 PRINT N'[PASS] PK_HOIVIEN duplicate throws 2627';
    ELSE THROW;
END CATCH;

-- 1.2 PK_TONKHO composite
BEGIN TRY
    INSERT INTO dbo.TONKHO (MaCN, MaSP, SoLuongTon, NguongTonToiThieu, DaCanhBaoTonThap)
    VALUES (N'CN001', N'SP001', 100, 50, 0); -- Duplicate PK
    PRINT N'[FAIL] PK_TONKHO duplicate should throw';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 2627 PRINT N'[PASS] PK_TONKHO duplicate throws 2627';
    ELSE THROW;
END CATCH;

-- =====================================================================
-- 2. FK Tests
-- =====================================================================
PRINT N'=== FK Tests ===';

-- 2.1 FK_DANGKYGOI_HOIVIEN (HV not exist)
BEGIN TRY
    INSERT INTO dbo.DANGKYGOI (MaDKG, MaHV, MaGoi, MaHD, NgayBD, NgayHetHan, SoBuoiConLai, GiaBan, TrangThai)
    VALUES (N'DG99999999', N'HV9999', N'GV001', N'HD99999999', GETDATE(), DATEADD(MONTH, 1, GETDATE()), 10, 500000, N'Đang hoạt động');
    PRINT N'[FAIL] FK_DANGKYGOI_HOIVIEN should throw';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 547 PRINT N'[PASS] FK_DANGKYGOI_HOIVIEN throws 547';
    ELSE THROW;
END CATCH;

-- 2.2 FK_CHECKIN_CHINHANH (CN not exist)
BEGIN TRY
    INSERT INTO dbo.CHECKIN (MaHV, MaCN, TGVao, TGRa, CuaKiemSoat)
    VALUES (N'HV0001', N'CN999', SYSDATETIME(), NULL, N'QR001');
    PRINT N'[FAIL] FK_CHECKIN_CHINHANH should throw';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 547 PRINT N'[PASS] FK_CHECKIN_CHINHANH throws 547';
    ELSE THROW;
END CATCH;

-- =====================================================================
-- 3. UNIQUE Tests
-- =====================================================================
PRINT N'=== UNIQUE Tests ===';

-- 3.1 UK_HOIVIEN_SoDT
BEGIN TRY
    INSERT INTO dbo.HOIVIEN (MaHV, HoTen, SoDT, CCCD, NgaySinh, NgayDangKy, TrangThai, MaThe, HangTV, DiemLoyalty, ChiTieuNam)
    VALUES (N'HV9999', N'Test', N'0920000001', N'000000000999', '2000-01-01', GETDATE(), N'Đang hoạt động', N'MT_TEST2', N'Silver', 0, 0);
    PRINT N'[FAIL] UK_HOIVIEN_SoDT should throw';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 2627 PRINT N'[PASS] UK_HOIVIEN_SoDT throws 2627';
    ELSE THROW;
END CATCH;

-- 3.2 UK_QUANLYCN_MaCN (1 CN chỉ 1 quản lý)
BEGIN TRY
    INSERT INTO dbo.QUANLYCN (MaNV, MaCN) VALUES (N'NV9999', N'CN001'); -- CN001 đã có NV0001 quản lý
    PRINT N'[FAIL] UK_QUANLYCN_MaCN should throw';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 2627 PRINT N'[PASS] UK_QUANLYCN_MaCN throws 2627';
    ELSE THROW;
END CATCH;

-- =====================================================================
-- 4. CHECK Constraint Tests (RB Mapping)
-- =====================================================================
PRINT N'=== CHECK Constraint Tests (RB Mapping) ===';

-- RB01: HoTen NOT NULL
BEGIN TRY
    INSERT INTO dbo.HOIVIEN (MaHV, HoTen, SoDT, CCCD, NgaySinh, NgayDangKy, TrangThai, MaThe, HangTV, DiemLoyalty, ChiTieuNam)
    VALUES (N'HV9998', N'', N'0999999998', N'000000000998', '2000-01-01', GETDATE(), N'Đang hoạt động', N'MT_TEST3', N'Silver', 0, 0);
    PRINT N'[FAIL] CK_HOIVIEN_HoTen_NotEmpty should throw';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 547 PRINT N'[PASS] RB01 CK_HOIVIEN_HoTen_NotEmpty throws 547';
    ELSE THROW;
END CATCH;

-- RB02: SoDT format 10 digits
BEGIN TRY
    INSERT INTO dbo.HOIVIEN (MaHV, HoTen, SoDT, CCCD, NgaySinh, NgayDangKy, TrangThai, MaThe, HangTV, DiemLoyalty, ChiTieuNam)
    VALUES (N'HV9997', N'Test', N'123', N'000000000997', '2000-01-01', GETDATE(), N'Đang hoạt động', N'MT_TEST4', N'Silver', 0, 0);
    PRINT N'[FAIL] CK_HOIVIEN_SoDT_Format should throw';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 547 PRINT N'[PASS] RB02 CK_HOIVIEN_SoDT_Format throws 547';
    ELSE THROW;
END CATCH;

-- RB03: HangTV domain
BEGIN TRY
    INSERT INTO dbo.HOIVIEN (MaHV, HoTen, SoDT, CCCD, NgaySinh, NgayDangKy, TrangThai, MaThe, HangTV, DiemLoyalty, ChiTieuNam)
    VALUES (N'HV9996', N'Test', N'0999999996', N'000000000996', '2000-01-01', GETDATE(), N'Đang hoạt động', N'MT_TEST5', N'Diamond', 0, 0);
    PRINT N'[FAIL] CK_HOIVIEN_HangTV should throw';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 547 PRINT N'[PASS] RB03 CK_HOIVIEN_HangTV throws 547';
    ELSE THROW;
END CATCH;

-- RB13: SoLuongTon >= 0
BEGIN TRY
    UPDATE dbo.TONKHO SET SoLuongTon = -1 WHERE MaCN = N'CN001' AND MaSP = N'SP001';
    PRINT N'[FAIL] CK_TONKHO_SoLuongTon should throw';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 547 PRINT N'[PASS] RB13 CK_TONKHO_SoLuongTon throws 547';
    ELSE THROW;
END CATCH;

-- RB16: NguongTonToiThieu >= 0
BEGIN TRY
    UPDATE dbo.TONKHO SET NguongTonToiThieu = -1 WHERE MaCN = N'CN001' AND MaSP = N'SP001';
    PRINT N'[FAIL] CK_TONKHO_Nguong should throw';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 547 PRINT N'[PASS] RB16 CK_TONKHO_Nguong throws 547';
    ELSE THROW;
END CATCH;

-- RB22: CHITIETBANHANG XOR (MaSP XOR MaGoi)
BEGIN TRY
    INSERT INTO dbo.CHITIETBANHANG (MaHD, MaSP, MaGoi, SoLuong, DonGia)
    VALUES (N'HD00000001', N'SP001', N'GV001', 1, 100000); -- Both NOT NULL
    PRINT N'[FAIL] CK_CTBH_XOR both not null should throw';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 547 PRINT N'[PASS] RB22 CK_CTBH_XOR both not null throws 547';
    ELSE THROW;
END CATCH;

BEGIN TRY
    INSERT INTO dbo.CHITIETBANHANG (MaHD, MaSP, MaGoi, SoLuong, DonGia)
    VALUES (N'HD00000001', NULL, NULL, 1, 100000); -- Both NULL
    PRINT N'[FAIL] CK_CTBH_XOR both null should throw';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 547 PRINT N'[PASS] RB22 CK_CTBH_XOR both null throws 547';
    ELSE THROW;
END CATCH;

-- RB28: LICHHENPT TrangThai domain
BEGIN TRY
    INSERT INTO dbo.LICHHENPT (MaLH, MaDKG, MaPT, MaCN, NgayGioTap, TrangThai, DiemDanhGia)
    VALUES (N'LH99999999', N'DG00000001', N'NV0001', N'CN001', SYSDATETIME(), N'InvalidStatus', NULL);
    PRINT N'[FAIL] CK_LICHHENPT_TrangThai should throw';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 547 PRINT N'[PASS] RB28 CK_LICHHENPT_TrangThai throws 547';
    ELSE THROW;
END CATCH;

-- RB31: DiemDanhGia 1-5 & only when HoanThanh
BEGIN TRY
    INSERT INTO dbo.LICHHENPT (MaLH, MaDKG, MaPT, MaCN, NgayGioTap, TrangThai, DiemDanhGia)
    VALUES (N'LH99999998', N'DG00000001', N'NV0001', N'CN001', SYSDATETIME(), N'Đã đặt', 3); -- TrangThai != HoanThanh but DiemDanhGia not null
    PRINT N'[FAIL] CK_LICHHENPT_DiemDanhGia_KhiHoanThanh should throw';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 547 PRINT N'[PASS] RB31 CK_LICHHENPT_DiemDanhGia_KhiHoanThanh throws 547';
    ELSE THROW;
END CATCH;

BEGIN TRY
    INSERT INTO dbo.LICHHENPT (MaLH, MaDKG, MaPT, MaCN, NgayGioTap, TrangThai, DiemDanhGia)
    VALUES (N'LH99999997', N'DG00000001', N'NV0001', N'CN001', SYSDATETIME(), N'Đã hoàn thành', 6); -- DiemDanhGia > 5
    PRINT N'[FAIL] CK_LICHHENPT_DiemDanhGia range should throw';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 547 PRINT N'[PASS] RB31 CK_LICHHENPT_DiemDanhGia range throws 547';
    ELSE THROW;
END CATCH;

-- =====================================================================
-- 5. DEFAULT Tests
-- =====================================================================
PRINT N'=== DEFAULT Tests ===';

-- HOIVIEN.DiemLoyalty DEFAULT 0
DECLARE @TestHV CHAR(10) = N'HV_TEST_DEF';
INSERT INTO dbo.HOIVIEN (MaHV, HoTen, SoDT, CCCD, NgaySinh, NgayDangKy, TrangThai, MaThe, HangTV, ChiTieuNam)
VALUES (@TestHV, N'Test Default', N'0999999995', N'000000000995', '2000-01-01', GETDATE(), N'Đang hoạt động', N'MT_TEST_DEF', N'Silver', 0);
IF (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = @TestHV) = 0
    PRINT N'[PASS] HOIVIEN.DiemLoyalty DEFAULT 0';
ELSE
    PRINT N'[FAIL] HOIVIEN.DiemLoyalty DEFAULT 0';
DELETE FROM dbo.HOIVIEN WHERE MaHV = @TestHV;

-- HOADON.TrangThai DEFAULT 'Chờ thanh toán'
DECLARE @TestHD CHAR(10) = N'HD_TEST_DEF';
INSERT INTO dbo.HOADON (MaHD, MaHV, MaNV, MaCN, NgayLap, TongTien, TrangThai, DaTruKho)
VALUES (@TestHD, N'HV0001', N'NV0001', N'CN001', SYSDATETIME(), 100000, DEFAULT, 0);
IF (SELECT TrangThai FROM dbo.HOADON WHERE MaHD = @TestHD) = N'Chờ thanh toán'
    PRINT N'[PASS] HOADON.TrangThai DEFAULT Chờ thanh toán';
ELSE
    PRINT N'[FAIL] HOADON.TrangThai DEFAULT';
DELETE FROM dbo.HOADON WHERE MaHD = @TestHD;

-- =====================================================================
-- 6. Orphan & Data Integrity Checks
-- =====================================================================
PRINT N'=== Orphan & Integrity Checks ===';

-- FK Orphans (should be 0)
DECLARE @OrphanCount INT = 0;
SELECT @OrphanCount = COUNT(*) FROM dbo.DANGKYGOI d LEFT JOIN dbo.HOIVIEN h ON h.MaHV = d.MaHV WHERE h.MaHV IS NULL;
IF @OrphanCount = 0 PRINT N'[PASS] No orphan DANGKYGOI.HV'; ELSE PRINT N'[FAIL] Orphan DANGKYGOI.HV: ' + CAST(@OrphanCount AS VARCHAR);

SELECT @OrphanCount = COUNT(*) FROM dbo.CHITIETBANHANG d LEFT JOIN dbo.HOADON h ON h.MaHD = d.MaHD WHERE h.MaHD IS NULL;
IF @OrphanCount = 0 PRINT N'[PASS] No orphan CHITIETBANHANG.HD'; ELSE PRINT N'[FAIL] Orphan CHITIETBANHANG.HD: ' + CAST(@OrphanCount AS VARCHAR);

-- Negative stock (RB13)
DECLARE @NegStock INT = (SELECT COUNT(*) FROM dbo.TONKHO WHERE SoLuongTon < 0);
IF @NegStock = 0 PRINT N'[PASS] RB13 No negative stock'; ELSE PRINT N'[FAIL] RB13 Negative stock: ' + CAST(@NegStock AS VARCHAR);

-- Duplicate UNIQUE (should be 0)
DECLARE @DupSoDT INT = (SELECT COUNT(*) FROM (SELECT SoDT, COUNT(*) c FROM dbo.HOIVIEN GROUP BY SoDT HAVING COUNT(*) > 1) t);
IF @DupSoDT = 0 PRINT N'[PASS] No duplicate SoDT'; ELSE PRINT N'[FAIL] Duplicate SoDT: ' + CAST(@DupSoDT AS VARCHAR);

PRINT N'=== All Constraint Tests Completed ===';
GO