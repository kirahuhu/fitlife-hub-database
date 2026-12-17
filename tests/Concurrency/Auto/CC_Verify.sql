-- =====================================================================
-- File: tests/Concurrency/Auto/CC_Verify.sql
-- Mục tiêu: Kiểm tra dữ liệu sau khi N session chạy xong (CHECK|PASS / CHECK|FAIL)
-- Tham số sqlcmd: -v CASE=CCxx N=<số session>
-- =====================================================================
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
USE FitLifeHub;
GO

DECLARE @Case VARCHAR(10) = '$(CASE)';
DECLARE @n INT, @Msg NVARCHAR(400);

IF @Case = 'CC01'
BEGIN
    DECLARE @Slot DATETIME2 = (SELECT CONVERT(DATETIME2, V, 126) FROM tempdb.dbo.FL_ConcCtx WHERE K = 'Slot');
    SELECT @n = COUNT(*) FROM dbo.LICHHENPT
    WHERE MaPT = N'NV0001' AND TrangThai <> N'Hủy'
      AND NgayGioTap > DATEADD(MINUTE, -60, @Slot) AND NgayGioTap < DATEADD(MINUTE, 60, @Slot);
    PRINT CONCAT(N'CHECK|', IIF(@n = 1, N'PASS', N'FAIL'), N'|Số lịch của NV0001 chồng khung ', CONVERT(VARCHAR(16), @Slot, 120), N' = ', @n, N' (kỳ vọng 1)');
END

IF @Case = 'CC02'
BEGIN
    DECLARE @MaHD CHAR(10) = (SELECT V FROM tempdb.dbo.FL_ConcCtx WHERE K = 'MaHD');
    DECLARE @TonTruoc INT = (SELECT CAST(V AS INT) FROM tempdb.dbo.FL_ConcCtx WHERE K = 'TonTruoc');
    DECLARE @DiemTruoc INT = (SELECT CAST(V AS INT) FROM tempdb.dbo.FL_ConcCtx WHERE K = 'DiemTruoc');
    DECLARE @TongTien DECIMAL(15,0) = (SELECT CAST(V AS DECIMAL(15,0)) FROM tempdb.dbo.FL_ConcCtx WHERE K = 'TongTien');
    DECLARE @Ton INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');
    DECLARE @Diem INT = (SELECT DiemLoyalty FROM dbo.HOIVIEN WHERE MaHV = N'HV0004');
    SELECT @n = COUNT(*) FROM dbo.DANGKYGOI WHERE MaHD = @MaHD;

    PRINT CONCAT(N'CHECK|', IIF(@Ton = @TonTruoc - 1, N'PASS', N'FAIL'), N'|Tồn SP001: ', @TonTruoc, N' -> ', @Ton, N' (kỳ vọng trừ đúng 1)');
    PRINT CONCAT(N'CHECK|', IIF(@n = 1, N'PASS', N'FAIL'), N'|Số gói kích hoạt cho ', @MaHD, N' = ', @n, N' (kỳ vọng 1)');
    PRINT CONCAT(N'CHECK|', IIF(@Diem = @DiemTruoc + FLOOR(@TongTien / 100000), N'PASS', N'FAIL'), N'|Điểm HV0004: ', @DiemTruoc, N' -> ', @Diem,
                 N' (kỳ vọng +', FLOOR(@TongTien / 100000), ')');
    SELECT @n = COUNT(*) FROM dbo.HOADON WHERE MaHD = @MaHD AND TrangThai = N'Đã thanh toán' AND DaTruKho = 1;
    PRINT CONCAT(N'CHECK|', IIF(@n = 1, N'PASS', N'FAIL'), N'|Hóa đơn ', @MaHD, N' Đã thanh toán + DaTruKho = 1');
END

IF @Case = 'CC03'
BEGIN
    DECLARE @Ton3 INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');
    SELECT @n = COUNT(*) FROM dbo.HOADON h JOIN tempdb.dbo.FL_ConcCtx c ON c.V = h.MaHD AND c.K LIKE 'HD%'
    WHERE h.TrangThai = N'Đã thanh toán';
    PRINT CONCAT(N'CHECK|', IIF(@Ton3 = 0, N'PASS', N'FAIL'), N'|Tồn SP001 cuối = ', @Ton3, N' (kỳ vọng 0, không âm)');
    PRINT CONCAT(N'CHECK|', IIF(@n = 1, N'PASS', N'FAIL'), N'|Số hóa đơn thanh toán thành công = ', @n, N' (kỳ vọng 1)');
END

IF @Case = 'CC04'
BEGIN
    SELECT @n = COUNT(*) FROM dbo.CHECKIN WHERE MaHV = N'HV0010' AND TGRa IS NULL;
    PRINT CONCAT(N'CHECK|', IIF(@n = 1, N'PASS', N'FAIL'), N'|Số lượt check-in đang mở của HV0010 = ', @n, N' (kỳ vọng 1)');
END
GO
