-- =====================================================================
-- File: 08_Benchmark_BaoCao.sql
-- Mục tiêu: Đo bài toán 3 (báo cáo nhanh, không quét log gốc) trên DB benchmark.
--   BR-01 Doanh thu theo chi nhánh tháng 11: HOADON gốc vs indexed view
--         vw_DoanhThu_CN_Ngay (qua sp_BaoCao_DoanhThu).
--   BR-02 Check-in theo khung giờ tháng 11, 12 chi nhánh: đọc CHECKIN trực tiếp
--         vs đọc bảng tổng hợp TONGHOP_CHECKIN_GIO (cùng sp_BaoCao_CheckInKhungGio).
--   BR-03 Chi phí tổng hợp 1 ngày (công việc của job ban đêm).
-- Database: FitLifeHub_Benchmark (KHÔNG chạy trên FitLifeHub).
-- Ghi dữ liệu: xóa rồi tạo lại TONGHOP_CHECKIN_GIO của tháng 11/2026 trong DB benchmark.
-- Mỗi phép đo chạy 2 lần; lấy số của lần 2 (cache đã nóng), giống 04/05.
-- Chạy: sqlcmd -S localhost -E -C -I -b -f 65001 -i sql/07_Benchmarks/08_Benchmark_BaoCao.sql
-- =====================================================================
USE FitLifeHub_Benchmark;
GO
SET NOCOUNT ON;
IF DB_NAME() <> N'FitLifeHub_Benchmark'
    THROW 69901, N'Script này chỉ chạy trên FitLifeHub_Benchmark.', 1;
GO

-- =====================================================================
-- BR-01. Doanh thu theo chi nhánh tháng 11
-- =====================================================================
PRINT N'BR-01 HOADON: Doanh thu theo CN tháng 11 - đọc HOADON (IX_HOADON_NgayLap)';
SELECT MaCN, COUNT(*) AS SoHD, SUM(TongTien) AS DoanhThu
FROM dbo.HOADON
WHERE TrangThai = N'Đã thanh toán'
  AND NgayLap >= '2026-11-01' AND NgayLap < '2026-12-01'
GROUP BY MaCN ORDER BY MaCN;
SET STATISTICS IO, TIME ON;
SELECT MaCN, COUNT(*) AS SoHD, SUM(TongTien) AS DoanhThu
FROM dbo.HOADON
WHERE TrangThai = N'Đã thanh toán'
  AND NgayLap >= '2026-11-01' AND NgayLap < '2026-12-01'
GROUP BY MaCN ORDER BY MaCN;
SET STATISTICS IO, TIME OFF;
GO

PRINT N'BR-01 VIEW: Doanh thu theo CN tháng 11 - sp_BaoCao_DoanhThu (indexed view)';
EXEC dbo.sp_BaoCao_DoanhThu @TuNgay = '2026-11-01', @DenNgay = '2026-11-30', @Nhom = 'THANG';
SET STATISTICS IO, TIME ON;
EXEC dbo.sp_BaoCao_DoanhThu @TuNgay = '2026-11-01', @DenNgay = '2026-11-30', @Nhom = 'THANG';
SET STATISTICS IO, TIME OFF;
GO

PRINT N'BR-01 KIEM_TRA: So khớp tổng doanh thu tháng 11 (view phải bằng HOADON)';
DECLARE @A DECIMAL(19,0) = (SELECT SUM(TongTien) FROM dbo.HOADON
                            WHERE TrangThai = N'Đã thanh toán'
                              AND NgayLap >= '2026-11-01' AND NgayLap < '2026-12-01');
DECLARE @B DECIMAL(19,0) = (SELECT SUM(DoanhThu) FROM dbo.vw_DoanhThu_CN_Ngay WITH (NOEXPAND)
                            WHERE Ngay >= '2026-11-01' AND Ngay <= '2026-11-30');
PRINT CONCAT(N'HOADON = ', @A, N' | VIEW = ', @B, N' | ', CASE WHEN @A = @B THEN N'KHOP' ELSE N'LECH' END);
GO

-- =====================================================================
-- BR-02. Check-in theo khung giờ tháng 11, 12 chi nhánh
-- =====================================================================
DELETE FROM dbo.TONGHOP_CHECKIN_GIO WHERE Ngay >= '2026-11-01' AND Ngay <= '2026-11-30';
GO
PRINT N'BR-02 TRUC_TIEP: sp_BaoCao_CheckInKhungGio tháng 11 - chưa tổng hợp, đọc CHECKIN';
EXEC dbo.sp_BaoCao_CheckInKhungGio @TuNgay = '2026-11-01', @DenNgay = '2026-11-30';
SET STATISTICS IO, TIME ON;
EXEC dbo.sp_BaoCao_CheckInKhungGio @TuNgay = '2026-11-01', @DenNgay = '2026-11-30';
SET STATISTICS IO, TIME OFF;
GO

-- BR-03. Tổng hợp 30 ngày tháng 11 (job ban đêm chạy 1 ngày/lần)
PRINT N'BR-03: sp_TongHop_CheckIn cho 30 ngày tháng 11';
DECLARE @d DATE = '2026-11-01', @t0 DATETIME2 = SYSDATETIME();
CREATE TABLE #kq (Ngay DATE, SoDongTongHop INT);
WHILE @d <= '2026-11-30'
BEGIN
    INSERT INTO #kq EXEC dbo.sp_TongHop_CheckIn @Ngay = @d;
    SET @d = DATEADD(DAY, 1, @d);
END
DECLARE @ms INT = DATEDIFF(MILLISECOND, @t0, SYSDATETIME()),
        @so INT = (SELECT SUM(SoDongTongHop) FROM #kq);
PRINT CONCAT(N'BR-03: 30 ngày: ', @ms, N' ms (TB ', @ms / 30, N' ms/ngày), ', @so, N' dòng tổng hợp');
DROP TABLE #kq;
GO

PRINT N'BR-02 TONG_HOP: sp_BaoCao_CheckInKhungGio tháng 11 - đã tổng hợp';
EXEC dbo.sp_BaoCao_CheckInKhungGio @TuNgay = '2026-11-01', @DenNgay = '2026-11-30';
SET STATISTICS IO, TIME ON;
EXEC dbo.sp_BaoCao_CheckInKhungGio @TuNgay = '2026-11-01', @DenNgay = '2026-11-30';
SET STATISTICS IO, TIME OFF;
GO

PRINT N'BR-02 KIEM_TRA: So khớp số lượt tháng 11 (bảng tổng hợp phải bằng CHECKIN)';
DECLARE @X INT = (SELECT COUNT(*) FROM dbo.CHECKIN
                  WHERE TGVao >= '2026-11-01' AND TGVao < '2026-12-01');
DECLARE @Y INT = (SELECT SUM(SoLuotVao) FROM dbo.TONGHOP_CHECKIN_GIO
                  WHERE Ngay >= '2026-11-01' AND Ngay <= '2026-11-30');
PRINT CONCAT(N'CHECKIN = ', @X, N' | TONGHOP = ', @Y, N' | ', CASE WHEN @X = @Y THEN N'KHOP' ELSE N'LECH' END);
GO
