-- =====================================================================
-- File: demo/VanDe5_PTChuyenChiNhanh.sql
-- Vấn đề 5: PT chuyển chi nhánh giữa tháng, hoa hồng tính đúng nơi dạy
--
-- Vấn đề   : Tính theo chi nhánh hiện tại thì các buổi dạy trước ngày chuyển bị ghi sai chi nhánh.
-- Giải pháp: CONGTAC lưu lịch sử theo ngày; fn_LayChiNhanhTheoThoiDiem tra chi nhánh đúng vào ngày dạy.
--
-- Cách chạy:
--   Mở bằng SSMS, bấm F5.
--   Dữ liệu được hoàn lại (ROLLBACK) sau khi xem, nên chạy lại bao nhiêu lần cũng được.
-- =====================================================================
USE FitLifeHub_Demo;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
GO
-- PT NV0013 dạy 5 buổi trong tháng trước; ngày 16 chuyển từ CN001 sang CN002
DECLARE @Dau DATE = DATEADD(DAY, 1, EOMONTH(SYSDATETIME(), -2));
DECLARE @NgayChuyen DATE = DATEADD(DAY, 15, @Dau), @Gio DATETIME2, @i INT = 1, @MaCN CHAR(5), @MaDKG CHAR(10), @MaHD CHAR(10), @MaLH CHAR(10);
DECLARE @LoiMa INT, @LoiTin NVARCHAR(400);
DECLARE @ct dbo.TTp_ChiTietHoaDon;
DECLARE @inv TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
DECLARE @pay TABLE (MaHD CHAR(10), TrangThai NVARCHAR(20), TongTien DECIMAL(15,0), SoDiem INT, SoGoi INT, SoStock INT);
DECLARE @buoi TABLE (Stt INT, Ngay INT, MaCN CHAR(5));
DECLARE @congtac TABLE (MaCN CHAR(5), NgayBD DATE, NgayKT DATE, Loai NVARCHAR(20));
DECLARE @hh TABLE (Ngay DATE, MaCN_Day CHAR(5), MaCN_HienTai CHAR(5), MaCN_Dung CHAR(5), HoaHong DECIMAL(15,0));
DECLARE @chuyen TABLE (MaNV CHAR(10), MaCN_Cu CHAR(5), MaCN_Moi CHAR(5), NgayKT_Cu DATE, NgayBD_Moi DATE, Loai NVARCHAR(20));
DECLARE @lich TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
DECLARE @xong TABLE (MaLH CHAR(10), MaDKG CHAR(10), SoBuoiConLai INT, Diem TINYINT);
INSERT INTO @ct VALUES (NULL, 'GV008', 1);
INSERT INTO @buoi VALUES (1, 5, 'CN001'), (2, 12, 'CN001'), (3, 18, 'CN002'), (4, 23, 'CN002'), (5, 27, 'CN002');

BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = 'HV0031', @MaNV = 'NV0013', @MaCN = 'CN001', @ChiTiet = @ct;
    SELECT @MaHD = MaHD FROM @inv;
    INSERT INTO @pay EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt';
    SELECT @MaDKG = MaDKG FROM dbo.DANGKYGOI WHERE MaHD = @MaHD;
    -- Giả lập hội viên đã mua gói từ đầu tháng trước, để 5 buổi dạy đều đã diễn ra (RB30)
    UPDATE dbo.DANGKYGOI SET NgayBD = @Dau, NgayHetHan = DATEADD(DAY, DATEDIFF(DAY, NgayBD, NgayHetHan), @Dau) WHERE MaDKG = @MaDKG;

    INSERT INTO @chuyen EXEC dbo.sp_DieuChuyenNV @MaNV = 'NV0013', @MaCN_Moi = 'CN002', @NgayBD = @NgayChuyen;

    WHILE @i <= 5
    BEGIN
        SELECT @Gio = DATEADD(HOUR, 9, DATEADD(DAY, Ngay - 1, CAST(@Dau AS DATETIME2))), @MaCN = MaCN FROM @buoi WHERE Stt = @i;
        INSERT INTO @lich EXEC dbo.sp_DatLichPT @MaDKG = @MaDKG, @MaPT = 'NV0013', @MaCN = @MaCN, @NgayGioTap = @Gio;
        SELECT @MaLH = MaLH FROM dbo.LICHHENPT WHERE MaDKG = @MaDKG AND NgayGioTap = @Gio;
        INSERT INTO @xong EXEC dbo.sp_XacNhanHoanTap @MaLH = @MaLH, @DiemDanhGia = 5;
        SET @i += 1;
    END;

    INSERT INTO @congtac SELECT MaCN, NgayBD, NgayKT, LoaiPhanCong FROM dbo.CONGTAC WHERE MaNV = 'NV0013';
    INSERT INTO @hh
    SELECT CAST(lh.NgayGioTap AS DATE), lh.MaCN, nay.MaCN, dung.MaCN, dk.GiaBan * hl.TyLeHoaHong / 100.0 / gp.SoBuoiPT
    FROM dbo.LICHHENPT lh
    JOIN dbo.HLV hl       ON hl.MaNV = lh.MaPT
    JOIN dbo.DANGKYGOI dk ON dk.MaDKG = lh.MaDKG
    JOIN dbo.GOIPT gp     ON gp.MaGoi = dk.MaGoi
    LEFT JOIN dbo.CONGTAC nay ON nay.MaNV = lh.MaPT AND nay.LoaiPhanCong = N'Chính' AND nay.NgayKT IS NULL
    OUTER APPLY dbo.fn_LayChiNhanhTheoThoiDiem(lh.MaPT, CAST(lh.NgayGioTap AS DATE)) dung
    WHERE lh.MaDKG = @MaDKG AND lh.TrangThai = N'Đã hoàn thành';

    -- Sau ngày chuyển, đặt NV0013 ở chi nhánh cũ phải bị từ chối
    SET @Gio = DATEADD(HOUR, 9, DATEADD(DAY, 19, CAST(@Dau AS DATETIME2)));
    BEGIN TRY
        EXEC dbo.sp_DatLichPT @MaDKG = @MaDKG, @MaPT = 'NV0013', @MaCN = 'CN001', @NgayGioTap = @Gio;
    END TRY
    BEGIN CATCH
        SELECT @LoiMa = ERROR_NUMBER(), @LoiTin = ERROR_MESSAGE();
    END CATCH;
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

SELECT MaCN AS [Chi nhánh], CONVERT(VARCHAR(10), NgayBD, 103) AS [Từ ngày], ISNULL(CONVERT(VARCHAR(10), NgayKT, 103), N'nay') AS [Đến ngày], Loai AS [Loại] FROM @congtac ORDER BY NgayBD;
SELECT CONVERT(VARCHAR(10), Ngay, 103) AS [Ngày dạy], MaCN_Day AS [Dạy tại], FORMAT(HoaHong, 'N0', 'vi-VN') AS [Hoa hồng (đ)],
       MaCN_HienTai AS [Tính theo CN hiện tại], MaCN_Dung AS [Tính theo ngày dạy] FROM @hh ORDER BY Ngay;
SELECT c.MaCN AS [Chi nhánh],
       FORMAT((SELECT ISNULL(SUM(HoaHong), 0) FROM @hh WHERE MaCN_HienTai = c.MaCN), 'N0', 'vi-VN') AS [Cách sai (đ)],
       FORMAT((SELECT ISNULL(SUM(HoaHong), 0) FROM @hh WHERE MaCN_Dung = c.MaCN), 'N0', 'vi-VN') AS [Cách đúng (đ)]
FROM (VALUES ('CN001'), ('CN002')) c (MaCN);
SELECT N'Sau ngày chuyển, đặt PT ở chi nhánh cũ' AS [Kiểm tra thêm], IIF(@LoiMa IS NULL, N'KHÔNG bị chặn', N'Bị từ chối') AS [Kết quả], @LoiMa AS [Mã lỗi], @LoiTin AS [Thông báo];
GO
