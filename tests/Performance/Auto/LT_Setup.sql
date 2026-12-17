-- =====================================================================
-- File: tests/Performance/Auto/LT_Setup.sql
-- Mục tiêu: Fixture cho load test check-in (TC-LOAD-01):
--   $(WORKERS) hội viên test HVL00001.. có gói Gym GV001 đang hoạt động
--   (lập + thanh toán HĐ qua SP), chi nhánh xoay vòng CN001..CN012.
--   Tạo bảng log tempdb.dbo.FL_LoadLog để worker ghi độ trễ.
-- Tham số sqlcmd: -v WORKERS=<số worker>
-- CẢNH BÁO: GHI DỮ LIỆU THẬT. Chỉ chạy trên DB dev; dọn bằng LT_Cleanup.sql
--   hoặc restore backup.
-- =====================================================================
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
USE FitLifeHub;
GO

IF OBJECT_ID('tempdb.dbo.FL_LoadLog') IS NOT NULL DROP TABLE tempdb.dbo.FL_LoadLog;
CREATE TABLE tempdb.dbo.FL_LoadLog (
    Sid INT, Iter INT, Op VARCHAR(10), StartAt DATETIME2, Ms DECIMAL(10,3), Ok BIT, ErrNo INT NULL, ErrMsg NVARCHAR(400) NULL
);
GO

DECLARE @i INT = 1, @MaHV CHAR(10), @MaCN CHAR(5), @MaHD CHAR(10);
DECLARE @ct dbo.TTp_ChiTietHoaDon;
INSERT INTO @ct VALUES (NULL, N'GV001', 1);
DECLARE @inv TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
DECLARE @pay TABLE (MaHD CHAR(10), TrangThai NVARCHAR(20), TongTien DECIMAL(15,0), SoDiem INT, SoGoi INT, SoStock INT);

WHILE @i <= $(WORKERS)
BEGIN
    SET @MaHV = 'HVL' + RIGHT('00000' + CAST(@i AS VARCHAR(5)), 5);
    SET @MaCN = 'CN' + RIGHT('000' + CAST((@i - 1) % 12 + 1 AS VARCHAR(3)), 3);

    IF NOT EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = @MaHV)
        INSERT INTO dbo.HOIVIEN (MaHV, HoTen, SoDT, Email, CCCD, GioiTinh, NgaySinh, NgayDangKy, TrangThai, MaThe, HangTV, DiemLoyalty, ChiTieuNam)
        VALUES (@MaHV, N'HV Load Test ' + CAST(@i AS NVARCHAR(5)),
                '0990' + RIGHT('000000' + CAST(@i AS VARCHAR(6)), 6),
                'hvload' + CAST(@i AS VARCHAR(6)) + '@test.local',
                '009900' + RIGHT('000000' + CAST(@i AS VARCHAR(6)), 6),
                N'Nam', '2000-01-01', CAST(SYSDATETIME() AS DATE), N'Đang hoạt động',
                'MTLOAD' + RIGHT('000000' + CAST(@i AS VARCHAR(6)), 6), 'Silver', 0, 0);

    IF NOT EXISTS (SELECT 1 FROM dbo.fn_KiemTraQuyenCheckIn(@MaHV, @MaCN, SYSDATETIME()) WHERE HasRight = 1)
    BEGIN
        DELETE FROM @inv; DELETE FROM @pay;
        INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = @MaHV, @MaNV = N'NV0001', @MaCN = @MaCN, @ChiTiet = @ct;
        SELECT @MaHD = MaHD FROM @inv;
        INSERT INTO @pay EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt';
    END

    UPDATE dbo.CHECKIN SET TGRa = SYSDATETIME() WHERE MaHV = @MaHV AND TGRa IS NULL;
    SET @i += 1;
END

SELECT CONCAT(N'SETUP|', COUNT(*), N' HV test có quyền check-in') FROM dbo.HOIVIEN h
WHERE h.MaHV LIKE 'HVL%'
  AND EXISTS (SELECT 1 FROM dbo.fn_KiemTraQuyenCheckIn(h.MaHV, 'CN' + RIGHT('000' + CAST((CAST(RIGHT(RTRIM(h.MaHV), 5) AS INT) - 1) % 12 + 1 AS VARCHAR(3)), 3), SYSDATETIME()) f WHERE f.HasRight = 1);
GO
