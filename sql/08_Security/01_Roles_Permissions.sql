-- =====================================================================
-- File: 01_Roles_Permissions.sql
-- Mục tiêu: Thiết kế vật lý - Bước 2 "Define Security Measures":
--           người dùng (users), vai trò (roles), phân quyền (access controls).
-- Database: FitLifeHub (SQL Server 2022+)
-- Chạy sau khi đã tạo đủ bảng, view, function, SP. Chạy lại nhiều lần được.
-- =====================================================================
-- Nguyên tắc:
--   1. Quyền tối thiểu: mỗi vai trò chỉ có quyền phục vụ quy trình của mình
--      (Q1-Q10 trong ThietKeMucQuanNiem).
--   2. Ghi dữ liệu chỉ qua stored procedure: không vai trò nào có quyền
--      INSERT/UPDATE/DELETE trực tiếp trên bảng. SP thuộc dbo nên nhờ
--      ownership chaining vẫn ghi được bảng, và mọi RB trong SP luôn được
--      kiểm tra (không ai bỏ qua được bằng lệnh ghi tay).
--   3. Không SP nào dùng SQL động nên ownership chaining áp dụng cho mọi SP.
--
-- Vai trò:
--   r_LeTan      Lễ tân: hồ sơ hội viên, check-in/out, lập + thanh toán hóa đơn,
--                đặt/hủy lịch PT
--   r_HLV        Huấn luyện viên: xem lịch PT, xác nhận hoàn tập
--   r_QuanLyCN   Quản lý chi nhánh: quyền lễ tân + kho, nhân sự, báo cáo
--   r_BanGiamDoc Ban giám đốc: xem toàn bộ, báo cáo, điều chuyển nhân sự
--   r_WebApp     Ứng dụng web (login fitlife_app): đọc mọi bảng, chỉ ghi qua SP
--
-- Giới hạn: chưa lọc theo dòng (quản lý chỉ thấy chi nhánh mình, HLV chỉ thấy
-- lịch của mình). Việc này cần Row-Level Security hoặc lọc ở ứng dụng.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

-- =====================================================================
-- 1. Tạo vai trò
-- =====================================================================
IF DATABASE_PRINCIPAL_ID(N'r_LeTan')      IS NULL CREATE ROLE r_LeTan;
IF DATABASE_PRINCIPAL_ID(N'r_HLV')        IS NULL CREATE ROLE r_HLV;
IF DATABASE_PRINCIPAL_ID(N'r_QuanLyCN')   IS NULL CREATE ROLE r_QuanLyCN;
IF DATABASE_PRINCIPAL_ID(N'r_BanGiamDoc') IS NULL CREATE ROLE r_BanGiamDoc;
IF DATABASE_PRINCIPAL_ID(N'r_WebApp')     IS NULL CREATE ROLE r_WebApp;
GO

-- =====================================================================
-- 2. r_LeTan - Q3, Q5, Q6, Q7 (đặt/hủy lịch), Q8
-- =====================================================================
GRANT SELECT ON dbo.HOIVIEN        TO r_LeTan;
GRANT SELECT ON dbo.CHINHANH       TO r_LeTan;
GRANT SELECT ON dbo.GOIDICHVU      TO r_LeTan;
GRANT SELECT ON dbo.GOIPT          TO r_LeTan;
GRANT SELECT ON dbo.SANPHAM        TO r_LeTan;
GRANT SELECT ON dbo.DANGKYGOI      TO r_LeTan;
GRANT SELECT ON dbo.HOADON         TO r_LeTan;
GRANT SELECT ON dbo.CHITIETBANHANG TO r_LeTan;
GRANT SELECT ON dbo.CHECKIN        TO r_LeTan;
GRANT SELECT ON dbo.LICHHENPT      TO r_LeTan;
GRANT SELECT ON dbo.HLV            TO r_LeTan;
GRANT SELECT ON dbo.vw_HoVien_GoiHieuLich   TO r_LeTan;
GRANT SELECT ON dbo.vw_HoaDon_ThanhToan     TO r_LeTan;
GRANT SELECT ON dbo.fn_KiemTraQuyenCheckIn  TO r_LeTan;

GRANT EXECUTE ON dbo.sp_CheckIn          TO r_LeTan;
GRANT EXECUTE ON dbo.sp_CheckOut         TO r_LeTan;
GRANT EXECUTE ON dbo.sp_LapHoaDon        TO r_LeTan;
GRANT EXECUTE ON dbo.sp_ThanhToanHoaDon  TO r_LeTan;
GRANT EXECUTE ON dbo.sp_DatLichPT        TO r_LeTan;
GRANT EXECUTE ON dbo.sp_HuyLichPT        TO r_LeTan;
-- Q3: đăng ký, cập nhật, ngưng hồ sơ hội viên
GRANT EXECUTE ON dbo.sp_ThemHoiVien      TO r_LeTan;
GRANT EXECUTE ON dbo.sp_CapNhatHoiVien   TO r_LeTan;
GRANT EXECUTE ON dbo.sp_NgungHoiVien     TO r_LeTan;
-- Kiểu bảng dùng làm tham số của sp_LapHoaDon
GRANT EXECUTE ON TYPE::dbo.TTp_ChiTietHoaDon TO r_LeTan;
GO

-- =====================================================================
-- 3. r_HLV - Q7 (thực hiện buổi tập)
-- =====================================================================
GRANT SELECT ON dbo.LICHHENPT  TO r_HLV;
GRANT SELECT ON dbo.DANGKYGOI  TO r_HLV;
GRANT SELECT ON dbo.GOIDICHVU  TO r_HLV;
GRANT SELECT ON dbo.GOIPT      TO r_HLV;
GRANT SELECT ON dbo.HOIVIEN    TO r_HLV;
GRANT SELECT ON dbo.CHINHANH   TO r_HLV;

GRANT EXECUTE ON dbo.sp_XacNhanHoanTap TO r_HLV;
GO

-- =====================================================================
-- 4. r_QuanLyCN - quyền lễ tân + Q1, Q2 (xem), Q9, Q10 cấp chi nhánh
-- =====================================================================
IF NOT EXISTS (SELECT 1 FROM sys.database_role_members
               WHERE role_principal_id = DATABASE_PRINCIPAL_ID(N'r_LeTan')
                 AND member_principal_id = DATABASE_PRINCIPAL_ID(N'r_QuanLyCN'))
    ALTER ROLE r_LeTan ADD MEMBER r_QuanLyCN;

GRANT SELECT ON dbo.TONKHO           TO r_QuanLyCN;
GRANT SELECT ON dbo.CHINHANH_TIENICH TO r_QuanLyCN;
GRANT SELECT ON dbo.NHANVIEN         TO r_QuanLyCN;
GRANT SELECT ON dbo.QUANLYCN         TO r_QuanLyCN;
GRANT SELECT ON dbo.CONGTAC          TO r_QuanLyCN;
GRANT SELECT ON dbo.vw_Checkin_Stats       TO r_QuanLyCN;
GRANT SELECT ON dbo.vw_LichSuCongTac       TO r_QuanLyCN;
GRANT SELECT ON dbo.vw_DoanhThu_CN_Ngay    TO r_QuanLyCN;
GRANT SELECT ON dbo.TONGHOP_CHECKIN_GIO    TO r_QuanLyCN;
GRANT SELECT ON dbo.fn_LayChiNhanhTheoThoiDiem TO r_QuanLyCN;

GRANT EXECUTE ON dbo.sp_XacNhanHoanTap          TO r_QuanLyCN;
GRANT EXECUTE ON dbo.sp_BaoCao_DoanhThu         TO r_QuanLyCN;
GRANT EXECUTE ON dbo.sp_BaoCao_CheckInKhungGio  TO r_QuanLyCN;
GO

-- =====================================================================
-- 5. r_BanGiamDoc - Q2 (điều chuyển), Q10 cấp công ty; chỉ đọc, không ghi tay
-- =====================================================================
GRANT SELECT ON SCHEMA::dbo TO r_BanGiamDoc;

GRANT EXECUTE ON dbo.sp_DieuChuyenNV            TO r_BanGiamDoc;
GRANT EXECUTE ON dbo.sp_BaoCao_DoanhThu         TO r_BanGiamDoc;
GRANT EXECUTE ON dbo.sp_BaoCao_CheckInKhungGio  TO r_BanGiamDoc;
GO

-- =====================================================================
-- 6. r_WebApp - ứng dụng web: đọc mọi bảng, gọi mọi SP, cấm ghi trực tiếp
-- =====================================================================
GRANT SELECT  ON SCHEMA::dbo TO r_WebApp;
GRANT EXECUTE ON SCHEMA::dbo TO r_WebApp;
DENY  INSERT, UPDATE, DELETE ON SCHEMA::dbo TO r_WebApp;
GO

-- Login web (tạo theo app/README.md). Nếu đã có user fitlife_app trong DB thì
-- chuyển từ db_owner sang r_WebApp.
IF DATABASE_PRINCIPAL_ID(N'fitlife_app') IS NOT NULL
BEGIN
    IF EXISTS (SELECT 1 FROM sys.database_role_members
               WHERE role_principal_id = DATABASE_PRINCIPAL_ID(N'db_owner')
                 AND member_principal_id = DATABASE_PRINCIPAL_ID(N'fitlife_app'))
        ALTER ROLE db_owner DROP MEMBER fitlife_app;

    IF NOT EXISTS (SELECT 1 FROM sys.database_role_members
                   WHERE role_principal_id = DATABASE_PRINCIPAL_ID(N'r_WebApp')
                     AND member_principal_id = DATABASE_PRINCIPAL_ID(N'fitlife_app'))
        ALTER ROLE r_WebApp ADD MEMBER fitlife_app;
END
GO

-- =====================================================================
-- 7. User demo không có login (để minh họa phân quyền bằng EXECUTE AS)
-- =====================================================================
IF DATABASE_PRINCIPAL_ID(N'u_letan_demo')  IS NULL CREATE USER u_letan_demo  WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'u_hlv_demo')    IS NULL CREATE USER u_hlv_demo    WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'u_quanly_demo') IS NULL CREATE USER u_quanly_demo WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'u_bgd_demo')    IS NULL CREATE USER u_bgd_demo    WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'u_web_demo')    IS NULL CREATE USER u_web_demo    WITHOUT LOGIN;
GO

DECLARE @ThanhVien TABLE (VaiTro SYSNAME, NguoiDung SYSNAME);
INSERT INTO @ThanhVien VALUES
    (N'r_LeTan', N'u_letan_demo'), (N'r_HLV', N'u_hlv_demo'), (N'r_QuanLyCN', N'u_quanly_demo'),
    (N'r_BanGiamDoc', N'u_bgd_demo'), (N'r_WebApp', N'u_web_demo');

DECLARE @VaiTro SYSNAME, @NguoiDung SYSNAME, @Lenh NVARCHAR(300);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT VaiTro, NguoiDung FROM @ThanhVien;
OPEN c;
FETCH NEXT FROM c INTO @VaiTro, @NguoiDung;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF NOT EXISTS (SELECT 1 FROM sys.database_role_members
                   WHERE role_principal_id = DATABASE_PRINCIPAL_ID(@VaiTro)
                     AND member_principal_id = DATABASE_PRINCIPAL_ID(@NguoiDung))
    BEGIN
        SET @Lenh = N'ALTER ROLE ' + QUOTENAME(@VaiTro) + N' ADD MEMBER ' + QUOTENAME(@NguoiDung) + N';';
        EXEC sys.sp_executesql @Lenh;
    END
    FETCH NEXT FROM c INTO @VaiTro, @NguoiDung;
END
CLOSE c;
DEALLOCATE c;
GO

PRINT N'[OK] 01_Roles_Permissions: 5 vai trò, 5 user demo.';
GO
