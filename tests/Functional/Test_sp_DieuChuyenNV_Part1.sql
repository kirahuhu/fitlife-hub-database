-- =====================================================================
-- File: tests/Functional/Test_sp_DieuChuyenNV_Part1.sql
-- Part 1: Setup + Case 1 + Case 2
-- =====================================================================

SET NOCOUNT ON;
SET XACT_ABORT ON;
USE FitLifeHub;
GO

IF OBJECT_ID(N'tempdb..#Baseline') IS NOT NULL DROP TABLE #Baseline;
CREATE TABLE #Baseline
(
    LH INT NOT NULL,
    DKG INT NOT NULL,
    HD INT NOT NULL,
    CT INT NOT NULL,
    QL INT NOT NULL
);
INSERT INTO #Baseline (LH, DKG, HD, CT, QL)
SELECT (SELECT COUNT(*) FROM dbo.LICHHENPT),
       (SELECT COUNT(*) FROM dbo.DANGKYGOI),
       (SELECT COUNT(*) FROM dbo.HOADON),
       (SELECT COUNT(*) FROM dbo.CHITIETBANHANG),
       (SELECT COUNT(*) FROM dbo.QUANLYCN);
GO

-- =====================================================================
-- SETUP: Tạo hóa đơn gói PT 1-1 (GV007) và DANGKYGOI tương ứng.
-- Chạy 1 lần trong transaction ngoài để persist fixture.
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    -- Tạo hóa đơn cho gói PT 1-1 (GV007)
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV007', 1);

    DECLARE @Invoice TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet, @GiamGia = 0;

    DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);
    DECLARE @Gia007 DECIMAL(12,0) = (SELECT GiaTien FROM dbo.GOIDICHVU WHERE MaGoi = N'GV007');
    DECLARE @NgayBD DATE = CAST(SYSDATETIME() AS DATE);

    DECLARE @MaDKG1 CHAR(10) = N'DG' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), NEXT VALUE FOR dbo.Seq_MaDKG, 0), 8);

    SET QUOTED_IDENTIFIER ON;
    SET ANSI_NULLS ON;

    INSERT INTO dbo.DANGKYGOI
        (MaDKG, MaHV, MaGoi, MaHD, NgayBD, NgayHetHan, SoBuoiConLai, GiaBan, TrangThai)
    VALUES
        (@MaDKG1, N'HV0001', N'GV007', @MaHD, @NgayBD, DATEADD(MONTH, 30, @NgayBD), 10, @Gia007, N'Đang hoạt động');

    -- Thanh toán để kích hoạt DKG
    EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt', @SoTienNhan = NULL;

    COMMIT TRANSACTION;
    PRINT N'[SETUP] Fixture created: MaHD=' + @MaHD + N', MaDKG=' + @MaDKG1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 1: Điều chuyển nhân viên hợp lệ (LoaiPhanCong = 'Chính')
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaNV CHAR(10) = N'NV0001';
    DECLARE @MaCN_Cu CHAR(5);
    SELECT @MaCN_Cu = MaCN
    FROM dbo.CONGTAC
    WHERE MaNV = @MaNV AND NgayKT IS NULL AND LoaiPhanCong = N'Chính';

    IF @MaCN_Cu IS NULL
        THROW 59990, N'Case 1: NV0001 khong co cong tac Chinh hien tai.', 1;

    DECLARE @MaCN_Moi CHAR(5) = N'CN002';
    DECLARE @NgayBD DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));

    DECLARE @KQ TABLE (MaNV CHAR(10), MaCN_Cu CHAR(5), MaCN_Moi CHAR(5), NgayKT_Cu DATE, NgayBD_Moi DATE, LoaiPhanCong NVARCHAR(20));
    INSERT INTO @KQ
    EXEC dbo.sp_DieuChuyenNV
        @MaNV = @MaNV, @MaCN_Moi = @MaCN_Moi, @NgayBD = @NgayBD, @LoaiPhanCong = N'Chính';

    -- Kiểm tra kết quả
    IF (SELECT MaCN_Cu FROM @KQ) <> N'CN001'
        THROW 59991, N'Case 1: MaCN_Cu khong phai CN001.', 1;

    IF (SELECT MaCN_Moi FROM @KQ) <> N'CN002'
        THROW 59992, N'Case 1: MaCN_Moi khong phai CN002.', 1;

    IF (SELECT NgayKT_Cu FROM @KQ) <> DATEADD(DAY, -1, @NgayBD)
        THROW 59993, N'Case 1: NgayKT_Cu khong phai ngay truoc NgayBD.', 1;

    IF (SELECT NgayBD_Moi FROM @KQ) <> @NgayBD
        THROW 59994, N'Case 1: NgayBD_Moi khong dung.', 1;

    IF (SELECT LoaiPhanCong FROM @KQ) <> N'Chính'
        THROW 59995, N'Case 1: LoaiPhanCong khong phai Chính.', 1;

    -- Kiểm tra CONGTAC: dòng cũ NgayKT = @NgayBD - 1, dòng mới NgayKT = NULL
    -- NV0001 đã có 1 dòng Kiêm nhiệm (CN005), sau chuyển sẽ có 3 dòng: 1 cũ (kết thúc), 1 mới (Chính), 1 Kiêm nhiệm
    DECLARE @CntCT INT = (SELECT COUNT(*) FROM dbo.CONGTAC WHERE MaNV = N'NV0001');
    IF @CntCT <> 3
        THROW 59996, N'Case 1: So dong CONGTAC khong phai 3 (1 cu kết thúc + 1 mới Chính + 1 Kiêm nhiệm).', 1;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.CONGTAC
        WHERE MaNV = N'NV0001' AND MaCN = N'CN001' AND NgayKT = DATEADD(DAY, -1, @NgayBD) AND LoaiPhanCong = N'Chính'
    )
        THROW 59997, N'Case 1: Dong cu khong co NgayKT = NgayBD - 1.', 1;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.CONGTAC
        WHERE MaNV = N'NV0001' AND MaCN = N'CN002' AND NgayKT IS NULL AND LoaiPhanCong = N'Chính' AND NgayBD = @NgayBD
    )
        THROW 59998, N'Case 1: Dong moi khong dung.', 1;

    -- Kiểm tra QUANLYCN đã cập nhật (NV0001 là quản lý CN)
    IF (SELECT MaCN FROM dbo.QUANLYCN WHERE MaNV = N'NV0001') <> N'CN002'
        THROW 59999, N'Case 1: QUANLYCN khong cap nhat MaCN moi.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 1 PASS: Điều chuyển NV0001 từ CN001 -> CN002 (Chính), QUANLYCN cập nhật, CONGTAC có 3 dòng (1 cũ kết thúc + 1 mới Chính + 1 Kiêm nhiệm).';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 2: Điều chuyển với LoaiPhanCong = 'Kiêm nhiệm'
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaNV2 CHAR(10) = N'NV0002';
    DECLARE @MaCN_Cu2 CHAR(5);
    SELECT @MaCN_Cu2 = MaCN
    FROM dbo.CONGTAC
    WHERE MaNV = @MaNV2 AND NgayKT IS NULL AND LoaiPhanCong = N'Chính';

    IF @MaCN_Cu2 IS NULL
        THROW 59990, N'Case 2: NV0002 khong co công tác Chính hiện tại.', 1;

    DECLARE @MaCN_Moi2 CHAR(5) = N'CN003';
    DECLARE @NgayBD2 DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));

    DECLARE @KQ2 TABLE (MaNV CHAR(10), MaCN_Cu CHAR(5), MaCN_Moi CHAR(5), NgayKT_Cu DATE, NgayBD_Moi DATE, LoaiPhanCong NVARCHAR(20));
    INSERT INTO @KQ2
    EXEC dbo.sp_DieuChuyenNV
        @MaNV = @MaNV2, @MaCN_Moi = @MaCN_Moi2, @NgayBD = @NgayBD2, @LoaiPhanCong = N'Kiêm nhiệm';

    IF (SELECT LoaiPhanCong FROM @KQ2) <> N'Kiêm nhiệm'
        THROW 59991, N'Case 2: LoaiPhanCong khong phai Kiêm nhiệm.', 1;

    -- QUANLYCN KHÔNG được cập nhật vì LoaiPhanCong = 'Kiêm nhiệm'
    IF (SELECT MaCN FROM dbo.QUANLYCN WHERE MaNV = @MaNV2) <> @MaCN_Cu2
        THROW 59992, N'Case 2: QUANLYCN bị cập nhật sai khi Kiêm nhiệm.', 1;

    -- CONGTAC: dòng cũ NgayKT = NgayBD - 1, dòng mới LoaiPhanCong = 'Kiêm nhiệm'
    IF NOT EXISTS (
        SELECT 1 FROM dbo.CONGTAC
        WHERE MaNV = @MaNV2 AND MaCN = @MaCN_Moi2 AND LoaiPhanCong = N'Kiêm nhiệm' AND NgayKT IS NULL
    )
        THROW 59993, N'Case 2: Dòng Kiêm nhiệm mới không tồn tại.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 2 PASS: Điều chuyển NV0002 CN002 -> CN003 (Kiêm nhiệm), QUANLYCN không đổi.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
-- =====================================================================
-- Kiểm tra cuối: baseline
-- =====================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
-- Dọn dọn SETUP fixture (tìm bằng điều kiện thay vì biến)
DELETE FROM dbo.LICHHENPT WHERE MaDKG IN (SELECT MaDKG FROM dbo.DANGKYGOI WHERE MaHV = N'HV0001' AND MaGoi = N'GV007');
DELETE FROM dbo.DANGKYGOI WHERE MaHV = N'HV0001' AND MaGoi = N'GV007';
DELETE FROM dbo.CHITIETBANHANG WHERE MaHD IN (SELECT MaHD FROM dbo.HOADON WHERE MaHV = N'HV0001');
DELETE FROM dbo.HOADON WHERE MaHV = N'HV0001';

-- Debug: Print actual counts vs baseline
DECLARE @LH INT = (SELECT COUNT(*) FROM dbo.LICHHENPT);
DECLARE @DKG INT = (SELECT COUNT(*) FROM dbo.DANGKYGOI);
DECLARE @HD INT = (SELECT COUNT(*) FROM dbo.HOADON);
DECLARE @CT INT = (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
DECLARE @BL_LH INT = (SELECT LH FROM #Baseline);
DECLARE @BL_DKG INT = (SELECT DKG FROM #Baseline);
DECLARE @BL_HD INT = (SELECT HD FROM #Baseline);
DECLARE @BL_CT INT = (SELECT CT FROM #Baseline);
PRINT N'Actual: LH=' + CAST(@LH AS NVARCHAR) + N', DKG=' + CAST(@DKG AS NVARCHAR) + N', HD=' + CAST(@HD AS NVARCHAR) + N', CT=' + CAST(@CT AS NVARCHAR);
PRINT N'Baseline: LH=' + CAST(@BL_LH AS NVARCHAR) + N', DKG=' + CAST(@BL_DKG AS NVARCHAR) + N', HD=' + CAST(@BL_HD AS NVARCHAR) + N', CT=' + CAST(@BL_CT AS NVARCHAR);

IF (SELECT COUNT(*) FROM dbo.LICHHENPT) <> (SELECT LH FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> (SELECT DKG FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.HOADON) <> (SELECT HD FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> (SELECT CT FROM #Baseline)
    THROW 59999, N'Kết quả: dữ liệu không trở về baseline sau test.', 1;

PRINT N'FINAL PASS: Test sp_DieuChuyenNV Part 1 đã chạy; dữ liệu về baseline.';
GO