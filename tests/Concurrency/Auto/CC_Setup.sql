-- =====================================================================
-- File: tests/Concurrency/Auto/CC_Setup.sql
-- Mục tiêu: Tạo fixture (COMMIT) cho 1 case concurrency, lưu tham số vào
--           tempdb.dbo.FL_ConcCtx để các session song song đọc.
-- Tham số sqlcmd: -v CASE=CC01|CC02|CC03|CC04
-- Gọi từ Run_Concurrency.ps1 (không chạy tay).
-- CẢNH BÁO: GHI DỮ LIỆU THẬT. Chỉ chạy trên DB dev; backup trước.
-- =====================================================================
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
USE FitLifeHub;
GO

IF OBJECT_ID('tempdb.dbo.FL_ConcCtx') IS NULL
    CREATE TABLE tempdb.dbo.FL_ConcCtx (K VARCHAR(30) PRIMARY KEY, V NVARCHAR(100));
DELETE FROM tempdb.dbo.FL_ConcCtx;
GO

DECLARE @Case VARCHAR(10) = '$(CASE)';
DECLARE @ct dbo.TTp_ChiTietHoaDon;
DECLARE @inv TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
DECLARE @pay TABLE (MaHD CHAR(10), TrangThai NVARCHAR(20), TongTien DECIMAL(15,0), SoDiem INT, SoGoi INT, SoStock INT);
DECLARE @MaHD CHAR(10);

-- ---------------------------------------------------------------------
-- CC01 – PT overbooking: N session cùng đặt 1 PT, 1 khung giờ
-- ---------------------------------------------------------------------
IF @Case = 'CC01'
BEGIN
    DECLARE @MaDKG CHAR(10);
    SELECT TOP (1) @MaDKG = k.MaDKG FROM dbo.DANGKYGOI k JOIN dbo.GOIDICHVU g ON g.MaGoi = k.MaGoi
    WHERE k.MaHV = N'HV0003' AND g.LoaiGoi = N'PT 1-1' AND k.TrangThai = N'Đang hoạt động'
      AND k.SoBuoiConLai > 0 AND k.NgayBD <= CAST(SYSDATETIME() AS DATE)
      AND k.NgayHetHan > DATEADD(DAY, 7, CAST(SYSDATETIME() AS DATE));
    IF @MaDKG IS NULL
    BEGIN
        INSERT INTO @ct VALUES (NULL, N'GV007', 1);
        INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = N'HV0003', @MaNV = N'NV0001', @MaCN = N'CN001', @ChiTiet = @ct;
        SELECT @MaHD = MaHD FROM @inv;
        INSERT INTO @pay EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt';
        SELECT @MaDKG = MaDKG FROM dbo.DANGKYGOI WHERE MaHD = @MaHD;
    END
    -- Khung 09:00 gần nhất (từ mai) NV0001 còn trống
    DECLARE @Ngay DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));
    WHILE EXISTS (SELECT 1 FROM dbo.LICHHENPT WHERE MaPT = N'NV0001' AND TrangThai <> N'Hủy'
                  AND NgayGioTap >= DATEADD(HOUR, 8, CAST(@Ngay AS DATETIME2))
                  AND NgayGioTap <  DATEADD(HOUR, 10, CAST(@Ngay AS DATETIME2)))
        SET @Ngay = DATEADD(DAY, 1, @Ngay);
    INSERT INTO tempdb.dbo.FL_ConcCtx VALUES
        ('MaDKG', @MaDKG),
        ('Slot', CONVERT(NVARCHAR(30), DATEADD(HOUR, 9, CAST(@Ngay AS DATETIME2)), 126));
END

-- ---------------------------------------------------------------------
-- CC02 – Payment double-submit: N session cùng thanh toán 1 hóa đơn
-- ---------------------------------------------------------------------
IF @Case = 'CC02'
BEGIN
    UPDATE dbo.TONKHO SET SoLuongTon = 10 WHERE MaCN = N'CN001' AND MaSP = N'SP001' AND SoLuongTon < 10; -- đủ hàng nếu CC03 chạy trước
    INSERT INTO @ct VALUES (N'SP001', NULL, 1), (NULL, N'GV004', 1); -- SP + gói Yoga
    INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = N'HV0004', @MaNV = N'NV0001', @MaCN = N'CN001', @ChiTiet = @ct;
    SELECT @MaHD = MaHD FROM @inv;
    INSERT INTO tempdb.dbo.FL_ConcCtx
    SELECT 'MaHD', @MaHD
    UNION ALL SELECT 'TonTruoc', CONVERT(NVARCHAR(20), SoLuongTon) FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001'
    UNION ALL SELECT 'DiemTruoc', CONVERT(NVARCHAR(20), DiemLoyalty) FROM dbo.HOIVIEN WHERE MaHV = N'HV0004'
    UNION ALL SELECT 'TongTien', CONVERT(NVARCHAR(20), TongTien) FROM @inv;
END

-- ---------------------------------------------------------------------
-- CC03 – Stock race: tồn CN001/SP001 = 5; N hóa đơn KHÁC NHAU, mỗi HĐ SP001 x5
-- ---------------------------------------------------------------------
IF @Case = 'CC03'
BEGIN
    UPDATE dbo.TONKHO SET SoLuongTon = 5 WHERE MaCN = N'CN001' AND MaSP = N'SP001';
    INSERT INTO @ct VALUES (N'SP001', NULL, 5);
    DECLARE @i INT = 1, @MaHV CHAR(10);
    WHILE @i <= $(N)
    BEGIN
        SET @MaHV = N'HV' + RIGHT(N'0000' + CONVERT(NVARCHAR(4), 4 + @i), 4); -- HV0005..
        DELETE FROM @inv;
        INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = @MaHV, @MaNV = N'NV0001', @MaCN = N'CN001', @ChiTiet = @ct;
        INSERT INTO tempdb.dbo.FL_ConcCtx SELECT 'HD' + CONVERT(VARCHAR(5), @i), MaHD FROM @inv;
        SET @i += 1;
    END
END

-- ---------------------------------------------------------------------
-- CC04 – Check-in duplicate: N session cùng check-in 1 HV tại 1 CN
-- ---------------------------------------------------------------------
IF @Case = 'CC04'
BEGIN
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_KiemTraQuyenCheckIn(N'HV0010', N'CN001', SYSDATETIME()) WHERE HasRight = 1)
    BEGIN
        INSERT INTO @ct VALUES (NULL, N'GV001', 1);
        INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = N'HV0010', @MaNV = N'NV0001', @MaCN = N'CN001', @ChiTiet = @ct;
        SELECT @MaHD = MaHD FROM @inv;
        INSERT INTO @pay EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt';
    END
    UPDATE dbo.CHECKIN SET TGRa = SYSDATETIME() WHERE MaHV = N'HV0010' AND TGRa IS NULL; -- đóng lượt cũ nếu có
    INSERT INTO tempdb.dbo.FL_ConcCtx VALUES ('MaHV', N'HV0010');
END

SELECT 'CTX|' + K + '=' + CONVERT(VARCHAR(100), V) FROM tempdb.dbo.FL_ConcCtx ORDER BY K;
GO
