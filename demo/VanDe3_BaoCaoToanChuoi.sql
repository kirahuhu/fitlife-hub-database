-- =====================================================================
-- File: demo/VanDe3_BaoCaoToanChuoi.sql
-- Vấn đề 3: Báo cáo toàn chuỗi 12 chi nhánh, tháng 11
--
-- Vấn đề   : Báo cáo cộng lại từng hóa đơn, từng lượt check-in nên đọc nhiều và ảnh hưởng quầy lễ tân.
-- Giải pháp: Doanh thu dùng indexed view; check-in theo giờ dùng bảng tổng hợp chạy mỗi đêm.
--
-- Cách chạy:
--   Dùng FitLifeHub_Benchmark (1 triệu check-in, 120 nghìn hóa đơn). File này chỉ đọc.
--   Bấm Ctrl+M (hiện execution plan), rồi bôi đen từng bước và bấm F5.
--   Xem số "logical reads" ở tab Messages: càng thấp càng tốt.
-- =====================================================================
USE FitLifeHub_Benchmark;
GO
SET NOCOUNT ON;
SET STATISTICS IO ON;
GO

-- Bước 1. Doanh thu, CÁCH CŨ: cộng từng hóa đơn (khoảng 130 logical reads)
SELECT MaCN, SUM(TongTien) AS DoanhThu, COUNT(*) AS SoHoaDon
FROM dbo.HOADON
WHERE TrangThai = N'Đã thanh toán' AND NgayLap >= '2026-11-01' AND NgayLap < '2026-12-01'
GROUP BY MaCN ORDER BY MaCN;
GO

-- Bước 2. Doanh thu, CÁCH MỚI: đọc indexed view vw_DoanhThu_CN_Ngay (khoảng 4 logical reads)
EXEC dbo.sp_BaoCao_DoanhThu @TuNgay = '2026-11-01', @DenNgay = '2026-11-30', @Nhom = 'THANG';
GO

-- Bước 3. Check-in theo giờ, CÁCH CŨ: đếm từng lượt trong CHECKIN (khoảng 540 logical reads)
SELECT CAST(TGVao AS DATE) AS Ngay, MaCN, DATEPART(HOUR, TGVao) AS Gio, COUNT(*) AS SoLuotVao, COUNT(DISTINCT MaHV) AS SoHoiVien
FROM dbo.CHECKIN
WHERE TGVao >= '2026-11-01' AND TGVao < '2026-12-01'
GROUP BY CAST(TGVao AS DATE), MaCN, DATEPART(HOUR, TGVao) ORDER BY Ngay, MaCN, Gio;
GO

-- Bước 4. Check-in theo giờ, CÁCH MỚI: đọc bảng TONGHOP_CHECKIN_GIO (khoảng 55 logical reads)
-- Cột TyLeLapDay = lượt vào trong giờ / sức chứa chi nhánh x 100 (%)
EXEC dbo.sp_BaoCao_CheckInKhungGio @TuNgay = '2026-11-01', @DenNgay = '2026-11-30';
GO

-- Bước 5. Hai cách phải ra cùng số liệu
SET STATISTICS IO OFF;
SELECT N'Doanh thu (đ)' AS [Báo cáo], FORMAT(a.Tong, 'N0', 'vi-VN') AS [Cách cũ], FORMAT(b.Tong, 'N0', 'vi-VN') AS [Cách mới], IIF(a.Tong = b.Tong, N'KHỚP', N'LỆCH') AS [So sánh]
FROM (SELECT CAST(SUM(TongTien) AS DECIMAL(19,0)) AS Tong FROM dbo.HOADON WHERE TrangThai = N'Đã thanh toán' AND NgayLap >= '2026-11-01' AND NgayLap < '2026-12-01') a
CROSS JOIN (SELECT CAST(SUM(DoanhThu) AS DECIMAL(19,0)) AS Tong FROM dbo.vw_DoanhThu_CN_Ngay WITH (NOEXPAND) WHERE Ngay >= '2026-11-01' AND Ngay <= '2026-11-30') b
UNION ALL
SELECT N'Lượt check-in', FORMAT(a.Tong, 'N0', 'vi-VN'), FORMAT(b.Tong, 'N0', 'vi-VN'), IIF(a.Tong = b.Tong, N'KHỚP', N'LỆCH')
FROM (SELECT COUNT(*) AS Tong FROM dbo.CHECKIN WHERE TGVao >= '2026-11-01' AND TGVao < '2026-12-01') a
CROSS JOIN (SELECT SUM(SoLuotVao) AS Tong FROM dbo.TONGHOP_CHECKIN_GIO WHERE Ngay >= '2026-11-01' AND Ngay <= '2026-11-30') b;
GO
