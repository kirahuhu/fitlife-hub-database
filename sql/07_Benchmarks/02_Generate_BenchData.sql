-- =====================================================================
-- File: 02_Generate_BenchData.sql
-- Mục tiêu: Sinh dữ liệu benchmark (>= 70.000 dòng / bảng chính) vào 16 bảng THẬT
--           của FitLifeHub_Benchmark, rồi tạo bản sao CHECKIN KHÔNG partition
--           (cùng dữ liệu, cùng index) để so sánh partition.
-- Chạy:    sqlcmd -S localhost -E -C -I -b -f 65001 -i 02_Generate_BenchData.sql
--          (chạy sau 01_Create_BenchDB.sql; chạy lại nhiều lần được)
--
-- Khối lượng (ngày chốt dữ liệu: 2026-12-18):
--   HOIVIEN          100.000  (40 seed + 99.960 sinh, mã HB........)
--   HOADON           120.000  (01/01/2026 -> 17/12/2026, 12 chi nhánh)
--   CHITIETBANHANG   240.000  (gói + sản phẩm, ràng buộc XOR MaSP/MaGoi)
--   DANGKYGOI         80.000  (1 gói / hóa đơn có gói; NgayHetHan = NgayBD + ThoiHan ngày)
--   LICHHENPT        ~78.500  (3 buổi / gói PT đã thanh toán, PT không trùng giờ)
--   CHECKIN        1.000.000  (01/01/2026 -> 17/12/2026, phân bổ đều 12 partition tháng)
--   CHECKIN_KhongPartition 1.000.000 (bản sao trên [PRIMARY], cùng 6 index)
--
-- An toàn: chỉ chạy được trong FitLifeHub_Benchmark (THROW nếu sai DB).
--          Trigger bị tắt trong lúc nạp (nạp hàng loạt, không qua SP) và bật lại cuối file.
--          FK / CHECK constraint vẫn bật -> dữ liệu sinh ra phải hợp lệ.
-- =====================================================================
USE FitLifeHub_Benchmark;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

IF DB_NAME() <> N'FitLifeHub_Benchmark'
BEGIN
    THROW 50000, N'Script này chỉ chạy trong FitLifeHub_Benchmark (không chạy trên DB chính).', 1;
END
GO

DECLARE @t0 DATETIME2 = SYSDATETIME();
IF OBJECT_ID(N'tempdb..#Timer') IS NOT NULL DROP TABLE #Timer;
CREATE TABLE #Timer (t0 DATETIME2);
INSERT #Timer VALUES (@t0);
GO

-- =====================================================================
-- 0. Dọn dữ liệu giao dịch cũ + tắt trigger trong lúc nạp
-- =====================================================================
PRINT N'[0/8] Dọn dữ liệu giao dịch cũ...';
DISABLE TRIGGER ALL ON dbo.CHECKIN;
DISABLE TRIGGER ALL ON dbo.LICHHENPT;
DISABLE TRIGGER ALL ON dbo.DANGKYGOI;
DISABLE TRIGGER ALL ON dbo.CHITIETBANHANG;
DISABLE TRIGGER ALL ON dbo.HOADON;
DISABLE TRIGGER ALL ON dbo.HOIVIEN;

IF OBJECT_ID(N'dbo.CHECKIN_KhongPartition', N'U') IS NOT NULL DROP TABLE dbo.CHECKIN_KhongPartition;
TRUNCATE TABLE dbo.CHECKIN;   -- không bị FK tham chiếu
DELETE FROM dbo.LICHHENPT;
DELETE FROM dbo.DANGKYGOI;
DELETE FROM dbo.CHITIETBANHANG;
DELETE FROM dbo.HOADON;
DELETE FROM dbo.HOIVIEN WHERE MaHV LIKE 'HB%';
CHECKPOINT;
GO

-- =====================================================================
-- 1. Bảng số phụ trợ #N (1..1.000.000) + bảng ánh xạ từ dữ liệu seed
-- =====================================================================
PRINT N'[1/8] Tạo bảng số phụ trợ...';
IF OBJECT_ID(N'tempdb..#N') IS NOT NULL DROP TABLE #N;
CREATE TABLE #N (n INT NOT NULL PRIMARY KEY);
INSERT #N (n)
SELECT TOP (1000000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL))
FROM sys.all_columns a CROSS JOIN sys.all_columns b;

-- Chi nhánh 1..12
IF OBJECT_ID(N'tempdb..#CN') IS NOT NULL DROP TABLE #CN;
SELECT ROW_NUMBER() OVER (ORDER BY MaCN) AS k, MaCN
INTO #CN FROM dbo.CHINHANH;

-- Nhân viên theo chi nhánh (từ CONGTAC); chi nhánh không có NV -> dùng NV bất kỳ
IF OBJECT_ID(N'tempdb..#NVCN') IS NOT NULL DROP TABLE #NVCN;
SELECT c.MaCN,
       ROW_NUMBER() OVER (PARTITION BY c.MaCN ORDER BY x.MaNV) - 1 AS k,
       COUNT(*)     OVER (PARTITION BY c.MaCN) AS cnt,
       x.MaNV
INTO #NVCN
FROM #CN c
CROSS APPLY (
    SELECT DISTINCT ct.MaNV FROM dbo.CONGTAC ct WHERE ct.MaCN = c.MaCN
    UNION ALL
    SELECT nv.MaNV FROM dbo.NHANVIEN nv
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CONGTAC ct2 WHERE ct2.MaCN = c.MaCN)
) x;

-- PT theo chi nhánh (HLV + CONGTAC); chi nhánh không có PT -> dùng PT bất kỳ
IF OBJECT_ID(N'tempdb..#PTCN') IS NOT NULL DROP TABLE #PTCN;
SELECT c.MaCN,
       ROW_NUMBER() OVER (PARTITION BY c.MaCN ORDER BY x.MaNV) - 1 AS k,
       COUNT(*)     OVER (PARTITION BY c.MaCN) AS cnt,
       x.MaNV
INTO #PTCN
FROM #CN c
CROSS APPLY (
    SELECT DISTINCT h.MaNV FROM dbo.HLV h JOIN dbo.CONGTAC ct ON ct.MaNV = h.MaNV WHERE ct.MaCN = c.MaCN
    UNION ALL
    SELECT h.MaNV FROM dbo.HLV h
    WHERE NOT EXISTS (SELECT 1 FROM dbo.HLV h2 JOIN dbo.CONGTAC ct2 ON ct2.MaNV = h2.MaNV WHERE ct2.MaCN = c.MaCN)
) x;

-- Sản phẩm đang kinh doanh, gói đang kinh doanh
IF OBJECT_ID(N'tempdb..#SP') IS NOT NULL DROP TABLE #SP;
SELECT ROW_NUMBER() OVER (ORDER BY MaSP) - 1 AS k, MaSP, GiaBan
INTO #SP FROM dbo.SANPHAM WHERE TrangThaiKD = N'Đang kinh doanh';

IF OBJECT_ID(N'tempdb..#GOI') IS NOT NULL DROP TABLE #GOI;
SELECT ROW_NUMBER() OVER (ORDER BY g.MaGoi) - 1 AS k, g.MaGoi, g.GiaTien, g.ThoiHan, g.LoaiGoi, pt.SoBuoiPT
INTO #GOI
FROM dbo.GOIDICHVU g LEFT JOIN dbo.GOIPT pt ON pt.MaGoi = g.MaGoi
WHERE g.TrangThaiKD = N'Đang kinh doanh';
GO

-- =====================================================================
-- 2. HOIVIEN: 99.960 hội viên mới (tổng 100.000)
-- =====================================================================
PRINT N'[2/8] Sinh HOIVIEN...';
INSERT dbo.HOIVIEN WITH (TABLOCK)
    (MaHV, HoTen, SoDT, Email, CCCD, GioiTinh, NgaySinh, NgayDangKy,
     TrangThai, MaThe, HangTV, DiemLoyalty, ChiTieuNam)
SELECT 'HB' + RIGHT('00000000' + CAST(n AS VARCHAR(8)), 8),
       N'Hội viên BM ' + CAST(n AS NVARCHAR(10)),
       '093' + RIGHT('0000000' + CAST(n AS VARCHAR(7)), 7),
       'hb' + CAST(n AS VARCHAR(10)) + '@bench.fitlife.vn',
       '079' + RIGHT('000000000' + CAST(n AS VARCHAR(9)), 9),
       CASE WHEN n % 25 = 0 THEN N'Khác' WHEN n % 2 = 0 THEN N'Nam' ELSE N'Nữ' END,
       DATEADD(DAY, -(n % 12000), '2007-12-31'),
       DATEADD(DAY, n % 700, '2025-01-01'),
       CASE WHEN n % 50 = 0 THEN N'Ngưng hoạt động' ELSE N'Đang hoạt động' END,
       'MB' + RIGHT('0000000000' + CAST(n AS VARCHAR(10)), 10),
       CASE WHEN n % 10 < 6 THEN 'Silver' WHEN n % 10 < 9 THEN 'Gold' ELSE 'Platinum' END,
       (n * 13) % 5000,
       -- ChiTieuNam khớp ngưỡng hạng đã chốt (RB06), giữ tỉ lệ 60/30/10
       CAST(CASE WHEN n % 10 < 6 THEN (n % 50) * 100000
                 WHEN n % 10 < 9 THEN 5000000 + (n % 150) * 100000
                 ELSE 20000000 + (n % 100) * 100000 END AS DECIMAL(15,0))
FROM #N WHERE n <= 99960;

IF OBJECT_ID(N'tempdb..#HV') IS NOT NULL DROP TABLE #HV;
SELECT ROW_NUMBER() OVER (ORDER BY MaHV) - 1 AS k, MaHV
INTO #HV FROM dbo.HOIVIEN;
CREATE UNIQUE CLUSTERED INDEX CX ON #HV (k);
DECLARE @c1 INT = (SELECT COUNT(*) FROM dbo.HOIVIEN);
PRINT N'  HOIVIEN = ' + CAST(@c1 AS VARCHAR(20));
GO

-- =====================================================================
-- 3. HOADON: 120.000 hóa đơn trong năm 2026 (đến 17/12)
--    n % 6 IN (0..3) -> hóa đơn có gói (80.000); còn lại chỉ bán sản phẩm
--    5% Đã hủy, 5% Chờ thanh toán, 90% Đã thanh toán
-- =====================================================================
PRINT N'[3/8] Sinh HOADON...';
INSERT dbo.HOADON WITH (TABLOCK)
    (MaHD, MaHV, MaNV, MaCN, NgayLap, GiamGia, HinhThucTT, TongTien, TrangThai, DaTruKho)
SELECT 'HB' + RIGHT('00000000' + CAST(x.n AS VARCHAR(8)), 8),
       hv.MaHV, nv.MaNV, c.MaCN,
       DATEADD(SECOND, 6 * 3600 + (x.n * 37) % 46800, DATEADD(DAY, x.n % 351, CAST('2026-01-01' AS DATETIME2))),
       0,
       CASE WHEN x.n % 20 IN (0, 1) THEN NULL
            WHEN x.n % 3 = 0 THEN N'Thẻ' WHEN x.n % 3 = 1 THEN N'VNPay' ELSE N'Tiền mặt' END,
       0,  -- cập nhật lại từ CHITIETBANHANG ở bước 4
       CASE WHEN x.n % 20 = 0 THEN N'Đã hủy'
            WHEN x.n % 20 = 1 THEN N'Chờ thanh toán'
            ELSE N'Đã thanh toán' END,
       CASE WHEN x.n % 20 IN (0, 1) THEN 0 ELSE 1 END
FROM (SELECT n, (n * 7) % 100000 AS hvk, n % 12 + 1 AS cnk FROM #N WHERE n <= 120000) x
JOIN #HV hv ON hv.k = x.hvk
JOIN #CN c  ON c.k  = x.cnk
JOIN #NVCN nv ON nv.MaCN = c.MaCN AND nv.k = x.n % nv.cnt;
PRINT N'  HOADON = ' + CAST(@@ROWCOUNT AS VARCHAR(20));
GO

-- =====================================================================
-- 4. CHITIETBANHANG: dòng gói (hóa đơn có gói) + 0..3 dòng sản phẩm
-- =====================================================================
PRINT N'[4/8] Sinh CHITIETBANHANG...';
-- 4a. Dòng gói: 1 dòng / hóa đơn có gói
INSERT dbo.CHITIETBANHANG WITH (TABLOCK) (MaHD, MaSP, MaGoi, SoLuong, DonGia)
SELECT h.MaHD, NULL, g.MaGoi, 1, g.GiaTien
FROM dbo.HOADON h
CROSS APPLY (SELECT CAST(SUBSTRING(h.MaHD, 3, 8) AS INT) AS n) x
JOIN #GOI g ON g.k = x.n % (SELECT COUNT(*) FROM #GOI)
WHERE x.n % 6 IN (0, 1, 2, 3);

-- 4b. Dòng sản phẩm: hóa đơn có gói 0..2 dòng, hóa đơn chỉ bán SP 2..3 dòng
INSERT dbo.CHITIETBANHANG WITH (TABLOCK) (MaHD, MaSP, MaGoi, SoLuong, DonGia)
SELECT h.MaHD, s.MaSP, NULL, 1 + (x.n + d.n) % 3, s.GiaBan
FROM dbo.HOADON h
CROSS APPLY (SELECT CAST(SUBSTRING(h.MaHD, 3, 8) AS INT) AS n) x
JOIN #N d ON d.n <= CASE WHEN x.n % 6 IN (0, 1, 2, 3) THEN x.n % 3 ELSE 2 + x.n % 2 END
JOIN #SP s ON s.k = (x.n * 3 + d.n * 7) % (SELECT COUNT(*) FROM #SP);

-- 4c. TongTien = tổng chi tiết
UPDATE h SET TongTien = t.Tong
FROM dbo.HOADON h
JOIN (SELECT MaHD, SUM(SoLuong * DonGia) AS Tong FROM dbo.CHITIETBANHANG GROUP BY MaHD) t
  ON t.MaHD = h.MaHD;
DECLARE @c2 INT = (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
PRINT N'  CHITIETBANHANG = ' + CAST(@c2 AS VARCHAR(20));
GO

-- =====================================================================
-- 5. DANGKYGOI: 1 đăng ký / dòng gói. NgayHetHan = NgayBD + ThoiHan (ngày).
--    Trạng thái theo ngày chốt 2026-12-18: HĐ chưa thanh toán -> Chưa kích hoạt.
-- =====================================================================
PRINT N'[5/8] Sinh DANGKYGOI...';
INSERT dbo.DANGKYGOI WITH (TABLOCK)
    (MaDKG, MaHV, MaGoi, MaHD, NgayBD, NgayHetHan, SoBuoiConLai, GiaBan, TrangThai)
SELECT 'DB' + RIGHT('00000000' + CAST(CAST(SUBSTRING(h.MaHD, 3, 8) AS INT) AS VARCHAR(8)), 8),
       h.MaHV, ct.MaGoi, h.MaHD,
       v.NgayBD,
       DATEADD(DAY, g.ThoiHan, v.NgayBD),
       CASE WHEN g.SoBuoiPT IS NULL THEN NULL
            WHEN h.TrangThai <> N'Đã thanh toán' THEN g.SoBuoiPT
            ELSE g.SoBuoiPT - CAST(SUBSTRING(h.MaHD, 3, 8) AS INT) % (g.SoBuoiPT + 1) END,
       ct.DonGia,
       CASE WHEN h.TrangThai <> N'Đã thanh toán' THEN N'Chưa kích hoạt'
            WHEN DATEADD(DAY, g.ThoiHan, v.NgayBD) < '2026-12-18' THEN N'Hết hạn'
            ELSE N'Đang hoạt động' END
FROM dbo.CHITIETBANHANG ct
JOIN dbo.HOADON h ON h.MaHD = ct.MaHD
JOIN #GOI g ON g.MaGoi = ct.MaGoi
CROSS APPLY (SELECT CAST(h.NgayLap AS DATE) AS NgayBD) v
WHERE ct.MaGoi IS NOT NULL;
PRINT N'  DANGKYGOI = ' + CAST(@@ROWCOUNT AS VARCHAR(20));
GO

-- =====================================================================
-- 6. LICHHENPT: 3 buổi / gói PT đã thanh toán.
--    PT thuộc chi nhánh của hóa đơn; mỗi PT xếp 12 slot/ngày cách nhau 80 phút
--    (06:00 .. 20:40, buổi 60 phút) -> không trùng lịch PT.
-- =====================================================================
PRINT N'[6/8] Sinh LICHHENPT...';
IF OBJECT_ID(N'tempdb..#LH') IS NOT NULL DROP TABLE #LH;
SELECT k.MaDKG, p.MaPT, h.MaCN, b.n AS Buoi, CAST(SUBSTRING(k.MaDKG, 3, 8) AS INT) AS dn,
       k.NgayBD
INTO #LH
FROM dbo.DANGKYGOI k
JOIN dbo.HOADON h ON h.MaHD = k.MaHD
JOIN #GOI g ON g.MaGoi = k.MaGoi AND g.LoaiGoi = N'PT 1-1'
CROSS APPLY (SELECT MaNV AS MaPT FROM #PTCN p
             WHERE p.MaCN = h.MaCN AND p.k = CAST(SUBSTRING(k.MaDKG, 3, 8) AS INT) % p.cnt) p
JOIN #N b ON b.n <= 3
WHERE k.TrangThai <> N'Chưa kích hoạt';

-- Xếp slot tuần tự theo từng PT (theo ngày bắt đầu gói) -> không chồng lịch
INSERT dbo.LICHHENPT WITH (TABLOCK)
    (MaLH, MaDKG, MaPT, MaCN, NgayGioTap, TrangThai, DiemDanhGia)
SELECT 'LB' + RIGHT('00000000' + CAST(ROW_NUMBER() OVER (ORDER BY s.MaPT, s.r) AS VARCHAR(8)), 8),
       s.MaDKG, s.MaPT, s.MaCN, s.NgayGioTap,
       CASE WHEN s.NgayGioTap >= '2026-12-18' THEN N'Đã đặt'
            WHEN s.dn % 15 = 0 THEN N'Hủy'
            ELSE N'Đã hoàn thành' END,
       CASE WHEN s.NgayGioTap >= '2026-12-18' OR s.dn % 15 = 0 THEN NULL
            ELSE CAST(3 + s.dn % 3 AS TINYINT) END
FROM (
    SELECT q.*,
           DATEADD(MINUTE, 6 * 60 + (q.r % 12) * 80,
                   DATEADD(DAY, q.r / 12, CAST('2026-01-01' AS DATETIME2))) AS NgayGioTap
    FROM (SELECT lh.*, ROW_NUMBER() OVER (PARTITION BY lh.MaPT ORDER BY lh.NgayBD, lh.MaDKG, lh.Buoi) - 1 AS r
          FROM #LH lh) q
) s;
PRINT N'  LICHHENPT = ' + CAST(@@ROWCOUNT AS VARCHAR(20));
GO

-- =====================================================================
-- 7. CHECKIN: 1.000.000 lượt, 01/01/2026 -> 17/12/2026.
--    Mỗi ngày 2.849 lượt, cách nhau 21 giây từ 05:00 -> TGVao duy nhất
--    (UQ (MaHV, TGVao) luôn đúng). 85% HV tập ở chi nhánh "nhà".
--    Lượt cuối ngày 17/12 sau 20:00 chưa check-out (TGRa NULL).
-- =====================================================================
PRINT N'[7/8] Sinh CHECKIN (1.000.000 dòng)...';
INSERT dbo.CHECKIN WITH (TABLOCK) (MaHV, MaCN, TGVao, TGRa, CuaKiemSoat)
SELECT hv.MaHV, c.MaCN, t.TGVao,
       CASE WHEN t.TGVao >= '2026-12-17T20:00:00' AND x.n % 3 <> 0 THEN NULL
            ELSE DATEADD(MINUTE, 30 + x.n % 90, t.TGVao) END,
       'CUA-0' + CAST(1 + x.n % 4 AS VARCHAR(1))
FROM (SELECT n - 1 AS n FROM #N) x
CROSS APPLY (SELECT DATEADD(SECOND, 5 * 3600 + (x.n / 351) * 21,
                    DATEADD(DAY, x.n % 351, CAST('2026-01-01' AS DATETIME2))) AS TGVao,
                    CAST((CAST(x.n AS BIGINT) * 7919) % 100000 AS INT) AS hvk) t
JOIN #HV hv ON hv.k = t.hvk
JOIN #CN c ON c.k = CASE WHEN x.n % 20 < 17 THEN t.hvk % 12 + 1 ELSE x.n % 12 + 1 END
ORDER BY t.TGVao;
PRINT N'  CHECKIN = ' + CAST(@@ROWCOUNT AS VARCHAR(20));
CHECKPOINT;
GO

-- =====================================================================
-- 8. CHECKIN_KhongPartition: bản sao y hệt CHECKIN (cột + 6 index) nhưng nằm
--    trên filegroup [PRIMARY], KHÔNG partition -> dùng cho so sánh partition.
-- =====================================================================
PRINT N'[8/8] Tạo CHECKIN_KhongPartition...';
CREATE TABLE dbo.CHECKIN_KhongPartition (
    MaCheckIn   BIGINT       NOT NULL,
    MaHV        CHAR(10)     NOT NULL,
    MaCN        CHAR(5)      NOT NULL,
    TGVao       DATETIME2    NOT NULL,
    TGRa        DATETIME2    NULL,
    CuaKiemSoat VARCHAR(10)  NOT NULL
) ON [PRIMARY];

INSERT dbo.CHECKIN_KhongPartition WITH (TABLOCK)
SELECT MaCheckIn, MaHV, MaCN, TGVao, TGRa, CuaKiemSoat
FROM dbo.CHECKIN ORDER BY TGVao;

CREATE CLUSTERED INDEX IX_CHECKIN_TGVao ON dbo.CHECKIN_KhongPartition (TGVao) ON [PRIMARY];
ALTER TABLE dbo.CHECKIN_KhongPartition ADD CONSTRAINT PK_CHECKIN_KhongPartition
    PRIMARY KEY NONCLUSTERED (MaCheckIn) ON [PRIMARY];
CREATE UNIQUE NONCLUSTERED INDEX IX_CHECKIN_UQ_MaHV_TGVao ON dbo.CHECKIN_KhongPartition (MaHV, TGVao) ON [PRIMARY];
CREATE NONCLUSTERED INDEX IX_CHECKIN_HV ON dbo.CHECKIN_KhongPartition (MaHV)
    INCLUDE (MaCN, TGVao, TGRa) ON [PRIMARY];
CREATE NONCLUSTERED INDEX IX_CHECKIN_CNVao ON dbo.CHECKIN_KhongPartition (MaCN, TGVao)
    INCLUDE (MaHV, TGRa, CuaKiemSoat) ON [PRIMARY];
CREATE NONCLUSTERED INDEX IX_CHECKIN_ChuaRa ON dbo.CHECKIN_KhongPartition (MaCN, TGVao)
    INCLUDE (MaHV, CuaKiemSoat, TGRa) WHERE TGRa IS NULL ON [PRIMARY];
GO

-- =====================================================================
-- 9. Bật lại trigger, cập nhật thống kê FULLSCAN, checkpoint
-- =====================================================================
ENABLE TRIGGER ALL ON dbo.CHECKIN;
ENABLE TRIGGER ALL ON dbo.LICHHENPT;
ENABLE TRIGGER ALL ON dbo.DANGKYGOI;
ENABLE TRIGGER ALL ON dbo.CHITIETBANHANG;
ENABLE TRIGGER ALL ON dbo.HOADON;
ENABLE TRIGGER ALL ON dbo.HOIVIEN;

PRINT N'Cập nhật thống kê (FULLSCAN)...';
UPDATE STATISTICS dbo.HOIVIEN WITH FULLSCAN;
UPDATE STATISTICS dbo.HOADON WITH FULLSCAN;
UPDATE STATISTICS dbo.CHITIETBANHANG WITH FULLSCAN;
UPDATE STATISTICS dbo.DANGKYGOI WITH FULLSCAN;
UPDATE STATISTICS dbo.LICHHENPT WITH FULLSCAN;
UPDATE STATISTICS dbo.CHECKIN WITH FULLSCAN;
UPDATE STATISTICS dbo.CHECKIN_KhongPartition WITH FULLSCAN;
CHECKPOINT;

DECLARE @s INT = DATEDIFF(SECOND, (SELECT t0 FROM #Timer), SYSDATETIME());
PRINT N'Hoàn tất sinh dữ liệu benchmark trong ' + CAST(@s AS VARCHAR(10)) + N' giây.';
GO
