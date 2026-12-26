-- =====================================================================
-- File: demo/VanDe1_GioCaoDiem.sql
-- Vấn đề 1: Giờ cao điểm, nhiều cửa cùng check-in
--
-- Vấn đề   : Nhiều hội viên quẹt thẻ cùng lúc, cửa phải phản hồi ngay và không ghi trùng.
-- Giải pháp: Index cho kiểm tra quyền, CHECKIN partition theo tháng, khóa riêng từng hội viên (sp_CheckIn).
--
-- Cách chạy:
--   Mở file này ở 4 cửa sổ SSMS (mỗi cửa sổ là 1 cửa ra vào).
--   Bấm F5 lần lượt cả 4 cửa sổ trong vòng 20 giây; chúng tự chờ nhau rồi chạy cùng lúc.
--   Mỗi cửa: 25 hội viên x 100 lượt = 2.500 check-in. 4 cửa = 10.000 lượt.
--   Mở 1 cửa sổ vẫn chạy được, khi đó tổng là 2.500 lượt.
-- =====================================================================
USE FitLifeHub_Demo;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
GO
-- 1. Hẹn giờ: cửa sổ đầu tiên hẹn 20 giây sau; các cửa sổ mở kịp trong lúc đó sẽ vào chung lượt
DECLARE @SoCuaSo INT, @BatDau DATETIME2, @Luot INT;
BEGIN TRANSACTION;
EXEC sp_getapplock @Resource = 'FL_VD1', @LockMode = 'Exclusive', @LockOwner = 'Transaction';
IF OBJECT_ID('tempdb.dbo.FL_VD1') IS NULL
    CREATE TABLE tempdb.dbo.FL_VD1 (Luot INT, CuaSo INT, BatDau DATETIME2, XongLuc DATETIME2 NULL, SoLuot INT NULL, SoLoi INT NULL, TongMs DECIMAL(18,3) NULL, MaxMs DECIMAL(18,3) NULL, PRIMARY KEY (Luot, CuaSo));
SELECT TOP (1) @Luot = Luot, @BatDau = BatDau FROM tempdb.dbo.FL_VD1 ORDER BY Luot DESC;
IF @BatDau IS NULL OR @BatDau <= DATEADD(SECOND, 1, SYSDATETIME())
    SELECT @Luot = ISNULL(@Luot, 0) + 1, @BatDau = DATEADD(SECOND, 20, SYSDATETIME());
SELECT @SoCuaSo = COUNT(*) + 1 FROM tempdb.dbo.FL_VD1 WHERE Luot = @Luot;
IF @SoCuaSo > 4
BEGIN
    ROLLBACK TRANSACTION;
    THROW 50001, N'Đã đủ 4 cửa sổ trong lượt này. Chờ lượt này xong rồi chạy lại.', 1;
END;
INSERT INTO tempdb.dbo.FL_VD1 (Luot, CuaSo, BatDau) VALUES (@Luot, @SoCuaSo, @BatDau);
COMMIT TRANSACTION;

-- 2. Chuẩn bị 25 hội viên thử cho cửa này (mã VD1...), mỗi người có 1 gói Gym
DECLARE @MaCN CHAR(5) = 'CN00' + CAST(@SoCuaSo AS CHAR(1)), @i INT = 1, @So VARCHAR(7), @MaHV CHAR(10);
DECLARE @ct dbo.TTp_ChiTietHoaDon, @MaHD CHAR(10);
DECLARE @inv TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
DECLARE @pay TABLE (MaHD CHAR(10), TrangThai NVARCHAR(20), TongTien DECIMAL(15,0), SoDiem INT, SoGoi INT, SoStock INT);
INSERT INTO @ct VALUES (NULL, 'GV001', 1);
WHILE @i <= 25
BEGIN
    SET @So = RIGHT('000000' + CAST((@SoCuaSo - 1) * 25 + @i AS VARCHAR(7)), 7);
    SET @MaHV = 'VD1' + @So;
    IF NOT EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = @MaHV)
        INSERT INTO dbo.HOIVIEN (MaHV, HoTen, SoDT, Email, CCCD, GioiTinh, NgaySinh, NgayDangKy, TrangThai, MaThe, HangTV, DiemLoyalty, ChiTieuNam)
        VALUES (@MaHV, N'Hội viên demo ' + @So, '098' + @So, 'demo' + @So + '@test.local', '00880' + @So, N'Nam', '2000-01-01',
                CAST(SYSDATETIME() AS DATE), N'Đang hoạt động', 'MTDEMO' + @So, 'Silver', 0, 0);
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_KiemTraQuyenCheckIn(@MaHV, @MaCN, SYSDATETIME()) WHERE HasRight = 1)
    BEGIN
        DELETE FROM @inv;
        INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = @MaHV, @MaNV = 'NV0001', @MaCN = @MaCN, @ChiTiet = @ct;
        SELECT @MaHD = MaHD FROM @inv;
        INSERT INTO @pay EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt';
    END;
    SET @i += 1;
END;

-- 3. Chờ đến giờ hẹn rồi check-in / check-out liên tục
DECLARE @Cho CHAR(12) = CONVERT(CHAR(12), CAST(@BatDau AS TIME(3)), 114);
IF SYSDATETIME() < @BatDau WAITFOR TIME @Cho;   -- mọi cửa sổ bắt đầu cùng lúc
DECLARE @Lan INT = 1, @T0 DATETIME2, @Tg DATETIME2, @TgTruoc DATETIME2 = '2000-01-01', @Ms DECIMAL(18,3),
        @SoLuot INT = 0, @SoLoi INT = 0, @TongMs DECIMAL(18,3) = 0, @MaxMs DECIMAL(18,3) = 0, @LoiCuoi NVARCHAR(400);
DECLARE @vao TABLE (MaCheckIn BIGINT, MaHV CHAR(10), MaCN CHAR(5), TGVao DATETIME2, TGRa DATETIME2, CuaKiemSoat VARCHAR(50));
DECLARE @ra TABLE (MaCheckIn BIGINT, MaHV CHAR(10), TGVao DATETIME2, TGRa DATETIME2, SoDong INT);
WHILE @Lan <= 100
BEGIN
    SET @i = 1;
    WHILE @i <= 25
    BEGIN
        SET @MaHV = 'VD1' + RIGHT('000000' + CAST((@SoCuaSo - 1) * 25 + @i AS VARCHAR(7)), 7);
        BEGIN TRY
            SET @T0 = SYSDATETIME();
            SET @Tg = IIF(@T0 > @TgTruoc, @T0, DATEADD(MICROSECOND, 1, @TgTruoc));
            INSERT INTO @vao EXEC dbo.sp_CheckIn @MaHV = @MaHV, @MaCN = @MaCN, @TGVao = @Tg, @CuaKiemSoat = 'QR_DEMO';
            SET @Ms = DATEDIFF(MICROSECOND, @T0, SYSDATETIME()) / 1000.0;
            SELECT @SoLuot += 1, @TongMs += @Ms, @MaxMs = IIF(@Ms > @MaxMs, @Ms, @MaxMs), @TgTruoc = @Tg;
            INSERT INTO @ra EXEC dbo.sp_CheckOut @MaHV = @MaHV, @MaCN = @MaCN, @TGRa = @Tg;
        END TRY
        BEGIN CATCH
            SELECT @SoLoi += 1, @LoiCuoi = ERROR_MESSAGE();
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END CATCH;
        SET @i += 1;
    END;
    SET @Lan += 1;
END;
UPDATE tempdb.dbo.FL_VD1 SET XongLuc = SYSDATETIME(), SoLuot = @SoLuot, SoLoi = @SoLoi, TongMs = @TongMs, MaxMs = @MaxMs
WHERE Luot = @Luot AND CuaSo = @SoCuaSo;

-- 4. Chờ các cửa khác xong (tối đa 60 giây) rồi xem kết quả
DECLARE @HetCho DATETIME2 = DATEADD(SECOND, 60, SYSDATETIME());
WHILE SYSDATETIME() < @HetCho AND EXISTS (SELECT 1 FROM tempdb.dbo.FL_VD1 WHERE Luot = @Luot AND XongLuc IS NULL)
    WAITFOR DELAY '00:00:00.200';

SELECT CuaSo AS [Cửa], IIF(CuaSo = @SoCuaSo, N'cửa sổ này', N'') AS [Ghi chú], SoLuot AS [Check-in thành công], SoLoi AS [Lỗi],
       CAST(TongMs / NULLIF(SoLuot, 0) AS DECIMAL(10,2)) AS [Trung bình (ms)], CAST(MaxMs AS DECIMAL(10,2)) AS [Chậm nhất (ms)]
FROM tempdb.dbo.FL_VD1 WHERE Luot = @Luot ORDER BY CuaSo;

SELECT COUNT(*) AS [Số cửa chạy cùng lúc], SUM(SoLuot) AS [Tổng check-in thành công], COUNT(*) * 2500 AS [Kỳ vọng], SUM(SoLoi) AS [Tổng lỗi],
       CAST(DATEDIFF(MILLISECOND, MIN(BatDau), MAX(XongLuc)) / 1000.0 AS DECIMAL(10,1)) AS [Thời gian (giây)],
       (SELECT COUNT(*) FROM dbo.CHECKIN WHERE MaHV LIKE 'VD1%' AND TGRa IS NULL) AS [Lượt chưa check-out],
       IIF(SUM(SoLuot) = COUNT(*) * 2500 AND SUM(SoLoi) = 0 AND COUNT(XongLuc) = COUNT(*), N'ĐẠT', N'KHÔNG ĐẠT') AS [Kết luận]
FROM tempdb.dbo.FL_VD1 WHERE Luot = @Luot;
IF @LoiCuoi IS NOT NULL SELECT @LoiCuoi AS [Lỗi gần nhất];
GO
