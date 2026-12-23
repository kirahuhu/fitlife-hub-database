-- =====================================================================
-- File: tests/Security/Test_Roles_Permissions.sql
-- Mục tiêu: Kiểm tra phân quyền của sql/08_Security/01_Roles_Permissions.sql
--           bằng EXECUTE AS USER với các user demo không có login.
-- Kỳ vọng mỗi case:
--   OK        : lệnh chạy được
--   TU_CHOI   : bị SQL Server từ chối quyền (lỗi 229)
--   NGHIEP_VU : có quyền chạy SP, SP từ chối theo RB (mã 50000-69999)
-- An toàn: không ghi dữ liệu; case ghi qua SP chạy trong transaction + ROLLBACK.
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
CREATE TABLE #KetQua (STT INT IDENTITY, TenCase NVARCHAR(200), KyVong VARCHAR(10), MaLoi INT, KetQua VARCHAR(4));
GO

-- Thủ tục tạm để ghi kết quả gọn
IF OBJECT_ID(N'tempdb..#GhiKetQua') IS NOT NULL DROP PROCEDURE #GhiKetQua;
GO
CREATE PROCEDURE #GhiKetQua @TenCase NVARCHAR(200), @KyVong VARCHAR(10), @MaLoi INT
AS
BEGIN
    DECLARE @ThucTe VARCHAR(10) =
        CASE WHEN @MaLoi = 0 THEN 'OK'
             WHEN @MaLoi = 229 THEN 'TU_CHOI'
             WHEN @MaLoi BETWEEN 50000 AND 69999 THEN 'NGHIEP_VU'
             ELSE 'KHAC' END;
    INSERT #KetQua (TenCase, KyVong, MaLoi, KetQua)
    VALUES (@TenCase, @KyVong, @MaLoi, CASE WHEN @ThucTe = @KyVong THEN 'PASS' ELSE 'FAIL' END);
END;
GO

-- =====================================================================
-- Lễ tân
-- =====================================================================
DECLARE @Ma INT, @TG DATETIME2 = SYSDATETIME();

EXECUTE AS USER = N'u_letan_demo';
BEGIN TRY SELECT TOP (1) @Ma = 0 FROM dbo.HOIVIEN; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
EXEC #GhiKetQua N'Lễ tân: xem HOIVIEN', 'OK', @Ma;

EXECUTE AS USER = N'u_letan_demo';
BEGIN TRY EXEC dbo.sp_CheckIn @MaHV = N'HV0002', @MaCN = N'CN001', @TGVao = @TG; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
EXEC #GhiKetQua N'Lễ tân: gọi sp_CheckIn (HV ngưng hoạt động bị RB chặn)', 'NGHIEP_VU', @Ma;

EXECUTE AS USER = N'u_letan_demo';
BEGIN TRY DELETE FROM dbo.CHECKIN WHERE 1 = 0; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
EXEC #GhiKetQua N'Lễ tân: DELETE trực tiếp CHECKIN', 'TU_CHOI', @Ma;

EXECUTE AS USER = N'u_letan_demo';
BEGIN TRY SELECT TOP (1) @Ma = 0 FROM dbo.TONKHO; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
EXEC #GhiKetQua N'Lễ tân: xem TONKHO', 'TU_CHOI', @Ma;

DECLARE @NgayMai DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));
EXECUTE AS USER = N'u_letan_demo';
BEGIN TRY EXEC dbo.sp_DieuChuyenNV @MaNV = N'NV0001', @MaCN_Moi = N'CN002', @NgayBD = @NgayMai; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
EXEC #GhiKetQua N'Lễ tân: gọi sp_DieuChuyenNV', 'TU_CHOI', @Ma;

EXECUTE AS USER = N'u_letan_demo';
BEGIN TRY EXEC dbo.sp_CapNhatHoiVien @MaHV = N'HVKHONGCO', @HoTen = N'X'; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
EXEC #GhiKetQua N'Lễ tân: gọi sp_CapNhatHoiVien (HV không tồn tại)', 'NGHIEP_VU', @Ma;
GO

-- =====================================================================
-- Huấn luyện viên
-- =====================================================================
DECLARE @Ma INT;

EXECUTE AS USER = N'u_hlv_demo';
BEGIN TRY SELECT TOP (1) @Ma = 0 FROM dbo.HOADON; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
EXEC #GhiKetQua N'HLV: xem HOADON', 'TU_CHOI', @Ma;

EXECUTE AS USER = N'u_hlv_demo';
BEGIN TRY EXEC dbo.sp_XacNhanHoanTap @MaLH = N'LHKHONGCO', @DiemDanhGia = 5; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
EXEC #GhiKetQua N'HLV: gọi sp_XacNhanHoanTap (lịch không tồn tại)', 'NGHIEP_VU', @Ma;

EXECUTE AS USER = N'u_hlv_demo';
BEGIN TRY UPDATE dbo.LICHHENPT SET DiemDanhGia = 5 WHERE 1 = 0; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
EXEC #GhiKetQua N'HLV: UPDATE trực tiếp LICHHENPT', 'TU_CHOI', @Ma;

EXECUTE AS USER = N'u_hlv_demo';
BEGIN TRY EXEC dbo.sp_NgungHoiVien @MaHV = N'HVKHONGCO'; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
EXEC #GhiKetQua N'HLV: gọi sp_NgungHoiVien', 'TU_CHOI', @Ma;
GO

-- =====================================================================
-- Quản lý chi nhánh (thừa hưởng quyền lễ tân)
-- =====================================================================
DECLARE @Ma INT, @TG DATETIME2 = SYSDATETIME(), @HomNay DATE = CAST(SYSDATETIME() AS DATE);

EXECUTE AS USER = N'u_quanly_demo';
BEGIN TRY EXEC dbo.sp_CheckIn @MaHV = N'HV0002', @MaCN = N'CN001', @TGVao = @TG; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
EXEC #GhiKetQua N'Quản lý: thừa hưởng quyền sp_CheckIn từ r_LeTan', 'NGHIEP_VU', @Ma;

EXECUTE AS USER = N'u_quanly_demo';
BEGIN TRY SELECT TOP (1) @Ma = 0 FROM dbo.TONKHO; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
EXEC #GhiKetQua N'Quản lý: xem TONKHO', 'OK', @Ma;

DECLARE @R TABLE (KyBatDau DATE, MaCN CHAR(5) NULL, TenCN NVARCHAR(100), DoanhThu DECIMAL(38,0), SoHoaDon INT);
EXECUTE AS USER = N'u_quanly_demo';
BEGIN TRY INSERT INTO @R EXEC dbo.sp_BaoCao_DoanhThu @TuNgay = @HomNay, @DenNgay = @HomNay; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
EXEC #GhiKetQua N'Quản lý: gọi sp_BaoCao_DoanhThu', 'OK', @Ma;

EXECUTE AS USER = N'u_quanly_demo';
BEGIN TRY UPDATE dbo.TONKHO SET SoLuongTon = SoLuongTon WHERE 1 = 0; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
EXEC #GhiKetQua N'Quản lý: UPDATE trực tiếp TONKHO', 'TU_CHOI', @Ma;
GO

-- =====================================================================
-- Ban giám đốc
-- =====================================================================
DECLARE @Ma INT, @TG DATETIME2 = SYSDATETIME();

EXECUTE AS USER = N'u_bgd_demo';
BEGIN TRY SELECT TOP (1) @Ma = 0 FROM dbo.CONGTAC; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
EXEC #GhiKetQua N'Ban giám đốc: xem CONGTAC', 'OK', @Ma;

EXECUTE AS USER = N'u_bgd_demo';
BEGIN TRY UPDATE dbo.HOIVIEN SET HangTV = HangTV WHERE 1 = 0; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
EXEC #GhiKetQua N'Ban giám đốc: UPDATE trực tiếp HOIVIEN', 'TU_CHOI', @Ma;

EXECUTE AS USER = N'u_bgd_demo';
BEGIN TRY EXEC dbo.sp_CheckIn @MaHV = N'HV0002', @MaCN = N'CN001', @TGVao = @TG; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
EXEC #GhiKetQua N'Ban giám đốc: gọi sp_CheckIn', 'TU_CHOI', @Ma;
GO

-- =====================================================================
-- Ứng dụng web
-- =====================================================================
DECLARE @Ma INT, @HomQua DATE = DATEADD(DAY, -1, CAST(SYSDATETIME() AS DATE));

EXECUTE AS USER = N'u_web_demo';
BEGIN TRY SELECT TOP (1) @Ma = 0 FROM dbo.CHECKIN; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
EXEC #GhiKetQua N'Web: xem CHECKIN', 'OK', @Ma;

EXECUTE AS USER = N'u_web_demo';
BEGIN TRY INSERT INTO dbo.CHINHANH_TIENICH (MaCN, TienIch, TrangThai) SELECT TOP (0) MaCN, TienIch, TrangThai FROM dbo.CHINHANH_TIENICH; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
EXEC #GhiKetQua N'Web: INSERT trực tiếp CHINHANH_TIENICH', 'TU_CHOI', @Ma;

-- TVP rỗng: có quyền dùng kiểu bảng + gọi SP, SP báo lỗi nghiệp vụ 51xxx
EXECUTE AS USER = N'u_web_demo';
BEGIN TRY
    DECLARE @CT dbo.TTp_ChiTietHoaDon;
    EXEC dbo.sp_LapHoaDon @MaHV = N'HV0003', @MaNV = N'NV0001', @MaCN = N'CN001', @ChiTiet = @CT;
    SET @Ma = 0;
END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
EXEC #GhiKetQua N'Web: gọi sp_LapHoaDon với TVP rỗng', 'NGHIEP_VU', @Ma;

-- Ownership chaining: bị DENY ghi trực tiếp nhưng ghi qua SP vẫn được
DECLARE @Th TABLE (Ngay DATE, SoDongTongHop INT);
BEGIN TRANSACTION;
EXECUTE AS USER = N'u_web_demo';
BEGIN TRY INSERT INTO @Th EXEC dbo.sp_TongHop_CheckIn @Ngay = @HomQua; SET @Ma = 0; END TRY BEGIN CATCH SET @Ma = ERROR_NUMBER(); END CATCH;
REVERT;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
EXEC #GhiKetQua N'Web: ghi bảng qua SP (ownership chaining)', 'OK', @Ma;
GO

-- =====================================================================
-- Tổng kết
-- =====================================================================
SELECT STT, KetQua, KyVong, MaLoi, TenCase FROM #KetQua ORDER BY STT;

DECLARE @Fail INT = (SELECT COUNT(*) FROM #KetQua WHERE KetQua = 'FAIL'),
        @Tong INT = (SELECT COUNT(*) FROM #KetQua),
        @SoCaseCanCo INT = 21;
IF @Tong <> @SoCaseCanCo
BEGIN
    PRINT CONCAT(N'=== Test_Roles_Permissions: FAIL - chỉ ghi nhận ', @Tong, N'/', @SoCaseCanCo, N' case ===');
    THROW 59902, N'Test_Roles_Permissions thiếu case.', 1;
END
IF @Fail = 0
    PRINT CONCAT(N'=== Test_Roles_Permissions: PASS ', @Tong, N'/', @Tong, N' ===');
ELSE
BEGIN
    PRINT CONCAT(N'=== Test_Roles_Permissions: FAIL ', @Fail, N'/', @Tong, N' ===');
    THROW 59900, N'Test_Roles_Permissions có case FAIL.', 1;
END
GO
