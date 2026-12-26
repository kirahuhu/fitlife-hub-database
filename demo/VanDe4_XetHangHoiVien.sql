-- =====================================================================
-- File: demo/VanDe4_XetHangHoiVien.sql
-- Vấn đề 4: Xét hạng hội viên ngay khi thanh toán
--
-- Vấn đề   : Hạng phải đổi ngay khi đủ chi tiêu, không chờ đến cuối kỳ.
-- Giải pháp: sp_ThanhToanHoaDon cộng chi tiêu, cộng điểm, xét hạng, mở gói trong cùng 1 transaction.
--
-- Cách chạy:
--   Mở bằng SSMS, bấm F5.
--   Dữ liệu được hoàn lại (ROLLBACK) sau khi xem, nên chạy lại bao nhiêu lần cũng được.
--   Tình huống: HV0030 đang hạng Silver mua gói PT 1-1 Cao cấp giá 6.000.000 đ, lên hạng Gold.
-- =====================================================================
USE FitLifeHub_Demo;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
GO
SELECT HangTV AS [Hạng], FORMAT(MinChiTieu, 'N0', 'vi-VN') AS [Chi tiêu từ (đ)] FROM dbo.HangTV_Threshold ORDER BY MinChiTieu;

DECLARE @kq TABLE (Buoc INT, ThoiDiem NVARCHAR(40), HangTV VARCHAR(10), ChiTieuNam DECIMAL(15,0), Diem INT, SoGoi INT);
DECLARE @ct dbo.TTp_ChiTietHoaDon, @MaHD CHAR(10);
DECLARE @inv TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
DECLARE @pay TABLE (MaHD CHAR(10), TrangThai NVARCHAR(20), TongTien DECIMAL(15,0), SoDiem INT, SoGoi INT, SoStock INT);
INSERT INTO @ct VALUES (NULL, 'GV010', 1);

BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO @kq SELECT 1, N'Trước khi mua', HangTV, ChiTieuNam, DiemLoyalty, (SELECT COUNT(*) FROM dbo.DANGKYGOI WHERE MaHV = 'HV0030') FROM dbo.HOIVIEN WHERE MaHV = 'HV0030';
    INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = 'HV0030', @MaNV = 'NV0001', @MaCN = 'CN001', @ChiTiet = @ct;
    SELECT @MaHD = MaHD FROM @inv;
    INSERT INTO @kq SELECT 2, N'Đã lập hóa đơn, chưa trả tiền', HangTV, ChiTieuNam, DiemLoyalty, (SELECT COUNT(*) FROM dbo.DANGKYGOI WHERE MaHV = 'HV0030') FROM dbo.HOIVIEN WHERE MaHV = 'HV0030';
    INSERT INTO @pay EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt';
    INSERT INTO @kq SELECT 3, N'Vừa thanh toán xong', HangTV, ChiTieuNam, DiemLoyalty, (SELECT COUNT(*) FROM dbo.DANGKYGOI WHERE MaHV = 'HV0030') FROM dbo.HOIVIEN WHERE MaHV = 'HV0030';
    ROLLBACK TRANSACTION;   -- biến bảng @kq không bị rollback; dữ liệu trở lại như cũ để chạy lại được
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

SELECT ThoiDiem AS [Thời điểm], HangTV AS [Hạng], FORMAT(ChiTieuNam, 'N0', 'vi-VN') AS [Chi tiêu năm (đ)], FORMAT(Diem, 'N0', 'vi-VN') AS [Điểm], SoGoi AS [Số gói] FROM @kq ORDER BY Buoc;
GO
