-- =====================================================================
-- File: 04_Benchmark_Index.sql
-- Mục tiêu: So sánh CÓ / KHÔNG index cho 10 truy vấn nghiệp vụ trên FitLifeHub_Benchmark.
--   "Không index" = ALTER INDEX ... DISABLE đúng index cần đo (các index khác giữ nguyên),
--   đo xong ALTER INDEX ... REBUILD để trả lại trạng thái thiết kế.
--
-- Cách chạy:
--   (a) Tự động: powershell -ExecutionPolicy Bypass -File Run_Benchmark.ps1
--       -> đo nhiều lần, xuất CSV + file .sqlplan vào results/.
--   (b) Thủ công trong SSMS (để chụp màn hình): bật "Include Actual Execution Plan" (Ctrl+M),
--       chạy TỪNG CẶP: batch [CO_INDEX] -> batch [SETUP] DISABLE -> batch [KHONG_INDEX]
--       -> batch [SETUP] REBUILD. Tab "Messages" có STATISTICS IO/TIME.
--
-- Quy ước (Run_Benchmark.ps1 dựa vào): mỗi batch đo bắt đầu bằng dòng
--   -- [BM-xx][BIEN_THE] mô tả
-- batch bắt đầu bằng "-- [SETUP]" chỉ chạy, không đo. Mỗi batch đo chỉ có 1 câu SELECT.
-- Giá trị mẫu (có thật trong dữ liệu sinh ở 02):
--   HV HB00010257 (SĐT 0930010257, gói GV001 đang hoạt động, CN001), PT NV0001.
-- =====================================================================
USE FitLifeHub_Benchmark;
GO
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

-- =====================================================================
-- BM-01. Lễ tân tra cứu hội viên theo số điện thoại (UK_HOIVIEN_SoDT)
-- =====================================================================
-- [BM-01][CO_INDEX] Tra cứu HV theo SĐT
SELECT MaHV, HoTen, HangTV, TrangThai
FROM dbo.HOIVIEN
WHERE SoDT = '0930010257';
GO
-- [SETUP]
ALTER INDEX UK_HOIVIEN_SoDT ON dbo.HOIVIEN DISABLE;
GO
-- [BM-01][KHONG_INDEX] Tra cứu HV theo SĐT
SELECT MaHV, HoTen, HangTV, TrangThai
FROM dbo.HOIVIEN
WHERE SoDT = '0930010257';
GO
-- [SETUP]
ALTER INDEX UK_HOIVIEN_SoDT ON dbo.HOIVIEN REBUILD;
GO

-- =====================================================================
-- BM-02. Kiểm tra quyền check-in (RB32) qua fn_KiemTraQuyenCheckIn
--        (IX_DANGKYGOI_HV / IX_DANGKYGOI_Goi / IX_DANGKYGOI_TrangThai)
-- =====================================================================
-- [BM-02][CO_INDEX] fn_KiemTraQuyenCheckIn (RB32)
SELECT HasRight, MaDKG, MaGoi, LyDo
FROM dbo.fn_KiemTraQuyenCheckIn('HB00010257', 'CN001', '2026-12-18T08:00:00');
GO
-- [SETUP]
ALTER INDEX IX_DANGKYGOI_HV ON dbo.DANGKYGOI DISABLE;
ALTER INDEX IX_DANGKYGOI_Goi ON dbo.DANGKYGOI DISABLE;
ALTER INDEX IX_DANGKYGOI_TrangThai ON dbo.DANGKYGOI DISABLE;
GO
-- [BM-02][KHONG_INDEX] fn_KiemTraQuyenCheckIn (RB32)
SELECT HasRight, MaDKG, MaGoi, LyDo
FROM dbo.fn_KiemTraQuyenCheckIn('HB00010257', 'CN001', '2026-12-18T08:00:00');
GO
-- [SETUP]
ALTER INDEX IX_DANGKYGOI_HV ON dbo.DANGKYGOI REBUILD;
ALTER INDEX IX_DANGKYGOI_Goi ON dbo.DANGKYGOI REBUILD;
ALTER INDEX IX_DANGKYGOI_TrangThai ON dbo.DANGKYGOI REBUILD;
GO

-- =====================================================================
-- BM-03. Hội viên xem lịch sử check-in của mình (IX_CHECKIN_HV, IX_CHECKIN_UQ_MaHV_TGVao)
-- =====================================================================
-- [BM-03][CO_INDEX] Lịch sử check-in 1 HV
SELECT TGVao, TGRa, MaCN
FROM dbo.CHECKIN
WHERE MaHV = 'HB00010257'
ORDER BY TGVao DESC;
GO
-- [SETUP]
ALTER INDEX IX_CHECKIN_HV ON dbo.CHECKIN DISABLE;
ALTER INDEX IX_CHECKIN_UQ_MaHV_TGVao ON dbo.CHECKIN DISABLE;
GO
-- [BM-03][KHONG_INDEX] Lịch sử check-in 1 HV
SELECT TGVao, TGRa, MaCN
FROM dbo.CHECKIN
WHERE MaHV = 'HB00010257'
ORDER BY TGVao DESC;
GO
-- [SETUP]
ALTER INDEX IX_CHECKIN_HV ON dbo.CHECKIN REBUILD;
ALTER INDEX IX_CHECKIN_UQ_MaHV_TGVao ON dbo.CHECKIN REBUILD;
GO

-- =====================================================================
-- BM-04. Hội viên đang ở trong phòng tập tại 1 chi nhánh (TGRa IS NULL)
--        Filtered index IX_CHECKIN_ChuaRa so với chỉ còn IX_CHECKIN_CNVao
-- =====================================================================
-- [BM-04][CO_INDEX] HV chưa check-out tại CN001 (filtered index)
SELECT MaHV, TGVao, CuaKiemSoat
FROM dbo.CHECKIN
WHERE MaCN = 'CN001' AND TGRa IS NULL;
GO
-- [SETUP]
ALTER INDEX IX_CHECKIN_ChuaRa ON dbo.CHECKIN DISABLE;
GO
-- [BM-04][KHONG_INDEX] HV chưa check-out tại CN001 (filtered index)
SELECT MaHV, TGVao, CuaKiemSoat
FROM dbo.CHECKIN
WHERE MaCN = 'CN001' AND TGRa IS NULL;
GO
-- [SETUP]
ALTER INDEX IX_CHECKIN_ChuaRa ON dbo.CHECKIN REBUILD;
GO

-- =====================================================================
-- BM-05. Báo cáo lượt check-in theo ngày của 1 chi nhánh trong tháng (IX_CHECKIN_CNVao)
-- =====================================================================
-- [BM-05][CO_INDEX] Lượt check-in/ngày CN001 tháng 11
SELECT CAST(TGVao AS DATE) AS Ngay, COUNT(*) AS SoLuot
FROM dbo.CHECKIN
WHERE MaCN = 'CN001' AND TGVao >= '2026-11-01' AND TGVao < '2026-12-01'
GROUP BY CAST(TGVao AS DATE)
ORDER BY Ngay;
GO
-- [SETUP]
ALTER INDEX IX_CHECKIN_CNVao ON dbo.CHECKIN DISABLE;
ALTER INDEX IX_CHECKIN_ChuaRa ON dbo.CHECKIN DISABLE;
GO
-- [BM-05][KHONG_INDEX] Lượt check-in/ngày CN001 tháng 11
SELECT CAST(TGVao AS DATE) AS Ngay, COUNT(*) AS SoLuot
FROM dbo.CHECKIN
WHERE MaCN = 'CN001' AND TGVao >= '2026-11-01' AND TGVao < '2026-12-01'
GROUP BY CAST(TGVao AS DATE)
ORDER BY Ngay;
GO
-- [SETUP]
ALTER INDEX IX_CHECKIN_CNVao ON dbo.CHECKIN REBUILD;
ALTER INDEX IX_CHECKIN_ChuaRa ON dbo.CHECKIN REBUILD;
GO

-- =====================================================================
-- BM-06. Doanh thu theo chi nhánh trong 1 tháng (IX_HOADON_NgayLap covering)
-- =====================================================================
-- [BM-06][CO_INDEX] Doanh thu theo CN tháng 11
SELECT MaCN, COUNT(*) AS SoHD, SUM(TongTien) AS DoanhThu
FROM dbo.HOADON
WHERE TrangThai = N'Đã thanh toán'
  AND NgayLap >= '2026-11-01' AND NgayLap < '2026-12-01'
GROUP BY MaCN
ORDER BY MaCN;
GO
-- [SETUP]
ALTER INDEX IX_HOADON_NgayLap ON dbo.HOADON DISABLE;
ALTER INDEX IX_HOADON_TrangThai ON dbo.HOADON DISABLE;
GO
-- [BM-06][KHONG_INDEX] Doanh thu theo CN tháng 11
SELECT MaCN, COUNT(*) AS SoHD, SUM(TongTien) AS DoanhThu
FROM dbo.HOADON
WHERE TrangThai = N'Đã thanh toán'
  AND NgayLap >= '2026-11-01' AND NgayLap < '2026-12-01'
GROUP BY MaCN
ORDER BY MaCN;
GO
-- [SETUP]
ALTER INDEX IX_HOADON_NgayLap ON dbo.HOADON REBUILD;
ALTER INDEX IX_HOADON_TrangThai ON dbo.HOADON REBUILD;
GO

-- =====================================================================
-- BM-07. Lịch sử hóa đơn của 1 hội viên (IX_HOADON_HV)
-- =====================================================================
-- [BM-07][CO_INDEX] Lịch sử hóa đơn 1 HV
SELECT MaHD, NgayLap, TongTien, TrangThai
FROM dbo.HOADON
WHERE MaHV = 'HB00010257'
ORDER BY NgayLap DESC;
GO
-- [SETUP]
ALTER INDEX IX_HOADON_HV ON dbo.HOADON DISABLE;
GO
-- [BM-07][KHONG_INDEX] Lịch sử hóa đơn 1 HV
SELECT MaHD, NgayLap, TongTien, TrangThai
FROM dbo.HOADON
WHERE MaHV = 'HB00010257'
ORDER BY NgayLap DESC;
GO
-- [SETUP]
ALTER INDEX IX_HOADON_HV ON dbo.HOADON REBUILD;
GO

-- =====================================================================
-- BM-08. Chi tiết các hóa đơn của 1 hội viên: HOADON JOIN CHITIETBANHANG (IX_CTBH_HD)
-- =====================================================================
-- [BM-08][CO_INDEX] Chi tiết hóa đơn 1 HV (join)
SELECT h.MaHD, h.NgayLap, ct.MaSP, ct.MaGoi, ct.SoLuong, ct.DonGia
FROM dbo.HOADON h
JOIN dbo.CHITIETBANHANG ct ON ct.MaHD = h.MaHD
WHERE h.MaHV = 'HB00010257';
GO
-- [SETUP]
ALTER INDEX IX_CTBH_HD ON dbo.CHITIETBANHANG DISABLE;
GO
-- [BM-08][KHONG_INDEX] Chi tiết hóa đơn 1 HV (join)
SELECT h.MaHD, h.NgayLap, ct.MaSP, ct.MaGoi, ct.SoLuong, ct.DonGia
FROM dbo.HOADON h
JOIN dbo.CHITIETBANHANG ct ON ct.MaHD = h.MaHD
WHERE h.MaHV = 'HB00010257';
GO
-- [SETUP]
ALTER INDEX IX_CTBH_HD ON dbo.CHITIETBANHANG REBUILD;
GO

-- =====================================================================
-- BM-09. Lịch dạy 1 tuần của 1 PT (RB27) - filtered index IX_LICHHENPT_PT
-- =====================================================================
-- [BM-09][CO_INDEX] Lịch PT NV0001 tuần 14-20/12
SELECT MaLH, NgayGioTap, MaCN, TrangThai
FROM dbo.LICHHENPT
WHERE MaPT = 'NV0001' AND TrangThai <> N'Hủy'
  AND NgayGioTap >= '2026-12-14' AND NgayGioTap < '2026-12-21'
ORDER BY NgayGioTap;
GO
-- [SETUP]
ALTER INDEX IX_LICHHENPT_PT ON dbo.LICHHENPT DISABLE;
GO
-- [BM-09][KHONG_INDEX] Lịch PT NV0001 tuần 14-20/12
SELECT MaLH, NgayGioTap, MaCN, TrangThai
FROM dbo.LICHHENPT
WHERE MaPT = 'NV0001' AND TrangThai <> N'Hủy'
  AND NgayGioTap >= '2026-12-14' AND NgayGioTap < '2026-12-21'
ORDER BY NgayGioTap;
GO
-- [SETUP]
ALTER INDEX IX_LICHHENPT_PT ON dbo.LICHHENPT REBUILD;
GO

-- =====================================================================
-- BM-10. Top 10 sản phẩm bán chạy trong tháng: HOADON + CHITIETBANHANG + SANPHAM
--        (IX_HOADON_NgayLap, IX_HOADON_TrangThai, IX_CTBH_HD, IX_CTBH_SP)
-- =====================================================================
-- [BM-10][CO_INDEX] Top 10 sản phẩm tháng 11 (join 3 bảng)
SELECT TOP (10) ct.MaSP, sp.TenSP, SUM(ct.SoLuong) AS SoLuongBan, SUM(ct.SoLuong * ct.DonGia) AS DoanhThu
FROM dbo.HOADON h
JOIN dbo.CHITIETBANHANG ct ON ct.MaHD = h.MaHD
JOIN dbo.SANPHAM sp ON sp.MaSP = ct.MaSP
WHERE h.TrangThai = N'Đã thanh toán'
  AND h.NgayLap >= '2026-11-01' AND h.NgayLap < '2026-12-01'
GROUP BY ct.MaSP, sp.TenSP
ORDER BY DoanhThu DESC;
GO
-- [SETUP]
ALTER INDEX IX_HOADON_NgayLap ON dbo.HOADON DISABLE;
ALTER INDEX IX_HOADON_TrangThai ON dbo.HOADON DISABLE;
ALTER INDEX IX_CTBH_HD ON dbo.CHITIETBANHANG DISABLE;
ALTER INDEX IX_CTBH_SP ON dbo.CHITIETBANHANG DISABLE;
GO
-- [BM-10][KHONG_INDEX] Top 10 sản phẩm tháng 11 (join 3 bảng)
SELECT TOP (10) ct.MaSP, sp.TenSP, SUM(ct.SoLuong) AS SoLuongBan, SUM(ct.SoLuong * ct.DonGia) AS DoanhThu
FROM dbo.HOADON h
JOIN dbo.CHITIETBANHANG ct ON ct.MaHD = h.MaHD
JOIN dbo.SANPHAM sp ON sp.MaSP = ct.MaSP
WHERE h.TrangThai = N'Đã thanh toán'
  AND h.NgayLap >= '2026-11-01' AND h.NgayLap < '2026-12-01'
GROUP BY ct.MaSP, sp.TenSP
ORDER BY DoanhThu DESC;
GO
-- [SETUP]
ALTER INDEX IX_HOADON_NgayLap ON dbo.HOADON REBUILD;
ALTER INDEX IX_HOADON_TrangThai ON dbo.HOADON REBUILD;
ALTER INDEX IX_CTBH_HD ON dbo.CHITIETBANHANG REBUILD;
ALTER INDEX IX_CTBH_SP ON dbo.CHITIETBANHANG REBUILD;
GO

-- =====================================================================
-- BM-11. IX_CHECKIN_ChuaRa trước / sau khi thêm TGRa vào INCLUDE (D3, 23/12/2026).
--   Thiết kế cũ: (MaCN, TGVao) INCLUDE (MaHV, CuaKiemSoat) WHERE TGRa IS NULL.
--   Cột lọc TGRa không nằm trong index -> optimizer vẫn phải Key Lookup để kiểm tra
--   "TGRa IS NULL", nên không coi index là covering và bỏ qua nó.
--   Thiết kế hiện tại (04_Indexes.sql): thêm TGRa vào INCLUDE.
--   Index cũ chỉ tạo tạm trên DB benchmark để đo, xóa ngay sau khi đo.
-- =====================================================================
-- [BM-11][HIEN_TAI] HV chưa check-out tại CN001 - index hiện tại (INCLUDE TGRa)
SELECT MaHV, TGVao, CuaKiemSoat
FROM dbo.CHECKIN
WHERE MaCN = 'CN001' AND TGRa IS NULL;
GO
-- [SETUP]
ALTER INDEX IX_CHECKIN_ChuaRa ON dbo.CHECKIN DISABLE;
CREATE NONCLUSTERED INDEX IX_CHECKIN_ChuaRa_Cu ON dbo.CHECKIN (MaCN, TGVao)
    INCLUDE (MaHV, CuaKiemSoat)
    WHERE TGRa IS NULL;
GO
-- [BM-11][THIET_KE_CU] HV chưa check-out tại CN001 - index cũ (thiếu TGRa)
SELECT MaHV, TGVao, CuaKiemSoat
FROM dbo.CHECKIN
WHERE MaCN = 'CN001' AND TGRa IS NULL;
GO
-- [SETUP]
DROP INDEX IX_CHECKIN_ChuaRa_Cu ON dbo.CHECKIN;
ALTER INDEX IX_CHECKIN_ChuaRa ON dbo.CHECKIN REBUILD;
GO

-- [SETUP] An toàn: xóa index thử nghiệm + REBUILD mọi index còn bị DISABLE (nếu chạy dở giữa chừng)
IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'IX_CHECKIN_ChuaRa_Cu')
    DROP INDEX IX_CHECKIN_ChuaRa_Cu ON dbo.CHECKIN;
DECLARE @sql NVARCHAR(MAX) = N'';
SELECT @sql += N'ALTER INDEX ' + QUOTENAME(i.name) + N' ON '
             + QUOTENAME(SCHEMA_NAME(o.schema_id)) + N'.' + QUOTENAME(o.name) + N' REBUILD;' + CHAR(10)
FROM sys.indexes i JOIN sys.objects o ON o.object_id = i.object_id
WHERE i.is_disabled = 1 AND o.is_ms_shipped = 0;
IF @sql <> N'' EXEC (@sql);
GO
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO
