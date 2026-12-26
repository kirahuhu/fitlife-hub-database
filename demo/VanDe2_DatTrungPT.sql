-- =====================================================================
-- File: demo/VanDe2_DatTrungPT.sql
-- Vấn đề 2: Nhiều hội viên cùng đặt 1 PT, cùng 1 giờ
--
-- Vấn đề   : Nếu các phiên cùng thấy PT còn trống thì PT bị đặt trùng lịch.
-- Giải pháp: sp_DatLichPT khóa theo từng PT (sp_getapplock) rồi mới kiểm tra và ghi, trong 1 transaction.
--
-- Cách chạy:
--   Mở file này ở 2 cửa sổ SSMS trở lên (tối đa 20). Mỗi cửa sổ là 1 hội viên khác nhau.
--   Bấm F5 lần lượt các cửa sổ trong vòng 15 giây; chúng tự chờ nhau rồi cùng đặt.
--   Kết quả: 1 cửa sổ "Đặt được", các cửa sổ còn lại "Bị từ chối" (mã 53008).
--   Chạy lại được nhiều lần, mỗi lượt tự chọn ngày PT còn trống.
-- =====================================================================
USE FitLifeHub_Demo;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
GO
-- 1. Hẹn giờ: cửa sổ đầu tiên hẹn 15 giây sau; các cửa sổ mở kịp trong lúc đó sẽ vào chung lượt
DECLARE @SoCuaSo INT, @BatDau DATETIME2, @Luot INT;
BEGIN TRANSACTION;
EXEC sp_getapplock @Resource = 'FL_VD2', @LockMode = 'Exclusive', @LockOwner = 'Transaction';
IF OBJECT_ID('tempdb.dbo.FL_VD2') IS NULL
    CREATE TABLE tempdb.dbo.FL_VD2 (Luot INT, CuaSo INT, BatDau DATETIME2, MaHV CHAR(10) NULL, Gio DATETIME2 NULL, KetQua NVARCHAR(20) NULL, MaLoi INT NULL, ThongBao NVARCHAR(400) NULL, PRIMARY KEY (Luot, CuaSo));
SELECT TOP (1) @Luot = Luot, @BatDau = BatDau FROM tempdb.dbo.FL_VD2 ORDER BY Luot DESC;
IF @BatDau IS NULL OR @BatDau <= DATEADD(SECOND, 1, SYSDATETIME())
    SELECT @Luot = ISNULL(@Luot, 0) + 1, @BatDau = DATEADD(SECOND, 15, SYSDATETIME());
SELECT @SoCuaSo = COUNT(*) + 1 FROM tempdb.dbo.FL_VD2 WHERE Luot = @Luot;
IF @SoCuaSo > 20
BEGIN
    ROLLBACK TRANSACTION;
    THROW 50001, N'Đã đủ 20 cửa sổ trong lượt này. Chờ lượt này xong rồi chạy lại.', 1;
END;
INSERT INTO tempdb.dbo.FL_VD2 (Luot, CuaSo, BatDau) VALUES (@Luot, @SoCuaSo, @BatDau);
COMMIT TRANSACTION;

-- 2. Mỗi cửa sổ là 1 hội viên (HV0003, HV0004, ...) có gói PT; giờ tập chung là 09:00 ngày gần nhất PT NV0001 còn trống
DECLARE @MaHV CHAR(10) = 'HV' + RIGHT('0000' + CAST(@SoCuaSo + 2 AS VARCHAR(4)), 4), @MaDKG CHAR(10), @Gio DATETIME2;
DECLARE @Ngay DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));
WHILE EXISTS (SELECT 1 FROM dbo.LICHHENPT WHERE MaPT = 'NV0001' AND TrangThai <> N'Hủy'
              AND NgayGioTap >= DATEADD(HOUR, 8, CAST(@Ngay AS DATETIME2)) AND NgayGioTap < DATEADD(HOUR, 10, CAST(@Ngay AS DATETIME2)))
    SET @Ngay = DATEADD(DAY, 1, @Ngay);
SET @Gio = DATEADD(HOUR, 9, CAST(@Ngay AS DATETIME2));

SELECT TOP (1) @MaDKG = MaDKG FROM dbo.DANGKYGOI
WHERE MaHV = @MaHV AND MaGoi = 'GV007' AND TrangThai = N'Đang hoạt động' AND SoBuoiConLai > 0 AND NgayBD <= @Ngay AND NgayHetHan >= @Ngay;
IF @MaDKG IS NULL
BEGIN
    DECLARE @ct dbo.TTp_ChiTietHoaDon, @MaHD CHAR(10);
    DECLARE @inv TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
    DECLARE @pay TABLE (MaHD CHAR(10), TrangThai NVARCHAR(20), TongTien DECIMAL(15,0), SoDiem INT, SoGoi INT, SoStock INT);
    INSERT INTO @ct VALUES (NULL, 'GV007', 1);
    INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = @MaHV, @MaNV = 'NV0001', @MaCN = 'CN001', @ChiTiet = @ct;
    SELECT @MaHD = MaHD FROM @inv;
    INSERT INTO @pay EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt';
    SELECT @MaDKG = MaDKG FROM dbo.DANGKYGOI WHERE MaHD = @MaHD;
END;
UPDATE tempdb.dbo.FL_VD2 SET MaHV = @MaHV, Gio = @Gio WHERE Luot = @Luot AND CuaSo = @SoCuaSo;

-- 3. Chờ đến giờ hẹn rồi cùng đặt
DECLARE @Cho CHAR(12) = CONVERT(CHAR(12), CAST(@BatDau AS TIME(3)), 114);
IF SYSDATETIME() < @BatDau WAITFOR TIME @Cho;   -- mọi cửa sổ bắt đầu cùng lúc
BEGIN TRY
    EXEC dbo.sp_DatLichPT @MaDKG = @MaDKG, @MaPT = 'NV0001', @MaCN = 'CN001', @NgayGioTap = @Gio;
    UPDATE tempdb.dbo.FL_VD2 SET KetQua = N'Đặt được' WHERE Luot = @Luot AND CuaSo = @SoCuaSo;
END TRY
BEGIN CATCH
    UPDATE tempdb.dbo.FL_VD2 SET KetQua = N'Bị từ chối', MaLoi = ERROR_NUMBER(), ThongBao = ERROR_MESSAGE() WHERE Luot = @Luot AND CuaSo = @SoCuaSo;
END CATCH;

-- 4. Kết quả của mọi cửa sổ và lịch thật sự có trong bảng
DECLARE @HetCho DATETIME2 = DATEADD(SECOND, 30, SYSDATETIME());
WHILE SYSDATETIME() < @HetCho AND EXISTS (SELECT 1 FROM tempdb.dbo.FL_VD2 WHERE Luot = @Luot AND KetQua IS NULL)
    WAITFOR DELAY '00:00:00.100';

SELECT CuaSo AS [Cửa sổ], IIF(CuaSo = @SoCuaSo, N'cửa sổ này', N'') AS [Ghi chú], MaHV AS [Hội viên], CONVERT(VARCHAR(16), Gio, 120) AS [Giờ muốn đặt],
       KetQua AS [Kết quả], MaLoi AS [Mã lỗi], ThongBao AS [Thông báo]
FROM tempdb.dbo.FL_VD2 WHERE Luot = @Luot ORDER BY CuaSo;

SELECT l.MaLH AS [Lịch trong LICHHENPT], d.MaHV AS [Hội viên], l.MaPT AS [PT], CONVERT(VARCHAR(16), l.NgayGioTap, 120) AS [Giờ tập], l.TrangThai AS [Trạng thái]
FROM dbo.LICHHENPT l JOIN dbo.DANGKYGOI d ON d.MaDKG = l.MaDKG
WHERE l.MaPT = 'NV0001' AND l.NgayGioTap = @Gio AND l.TrangThai <> N'Hủy';
GO
