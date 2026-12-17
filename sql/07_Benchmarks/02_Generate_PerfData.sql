-- =====================================================================
-- File: 02_Generate_PerfData.sql
-- Mục tiêu: Sinh dữ liệu benchmark trong schema perf (CHECKIN 300k,
--          HOADON 70k, CHITIETBANHANG 140k, HOIVIEN 1k, SANPHAM 100, TONKHO 1200).
-- Database: FitLifeHub (SQL Server 2022)
-- An toàn: Chỉ xóa/insert trong schema perf. Không touching 16 bảng chính.
-- Dùng perf.Numbers (1..1.000.000) để set-based, không phụ thuộc GENERATE_SERIES.
-- Cải tiến: Chia batch nhỏ, commit định kỳ, tránh transaction log bloat.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
-- Không SET XACT_ABORT ON ở đây - sẽ quản lý transaction thủ công per batch
GO

-- =====================================================================
-- 0. Kiểm tra schema perf tồn tại
-- =====================================================================
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = N'perf')
BEGIN
    THROW 50000, N'Schema perf không tồn tại. Chạy 01_Create_PerfSchema.sql trước.', 1;
END

-- =====================================================================
-- 1. Xóa dữ liệu cũ (TRUNCATE nhanh hơn DELETE cho bảng lớn)
-- =====================================================================
PRINT N'[1/7] Xóa dữ liệu cũ...';
TRUNCATE TABLE perf.CHECKIN_Partitioned;
TRUNCATE TABLE perf.CHECKIN;
TRUNCATE TABLE perf.CHITIETBANHANG;
TRUNCATE TABLE perf.HOADON;
TRUNCATE TABLE perf.TONKHO;
TRUNCATE TABLE perf.SANPHAM;
TRUNCATE TABLE perf.HOIVIEN;
PRINT N'  Done.';

-- =====================================================================
-- 2. Sinh 1.000 HOIVIEN (nhỏ, 1 batch)
-- =====================================================================
PRINT N'[2/7] Sinh 1.000 HOIVIEN...';
INSERT INTO perf.HOIVIEN (MaHV, HoTen)
SELECT N'HV' + RIGHT(N'000000' + CAST(n.n AS NVARCHAR(10)), 8),
       N'Hội viên ' + CAST(n.n AS NVARCHAR(20))
FROM perf.Numbers n
WHERE n.n <= 1000;
PRINT N'  Done: ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows.';

-- =====================================================================
-- 3. Sinh 100 SANPHAM (nhỏ, 1 batch)
-- =====================================================================
PRINT N'[3/7] Sinh 100 SANPHAM...';
INSERT INTO perf.SANPHAM (MaSP, TenSP, GiaBan, LoaiSP, TrangThaiKD)
SELECT N'SP' + RIGHT(N'000000' + CAST(n.n AS NVARCHAR(10)), 8),
       N'Sản phẩm ' + CAST(n.n AS NVARCHAR(20)),
       CAST(100000 + (n.n % 500) * 10000 AS DECIMAL(12,0)),
       CASE n.n % 5
           WHEN 0 THEN N'Thực phẩm bổ sung'
           WHEN 1 THEN N'Đồ uống'
           WHEN 2 THEN N'Phụ kiện tập luyện'
           WHEN 3 THEN N'Trang phục'
           ELSE N'Thiết bị' END,
       N'Đang kinh doanh'
FROM perf.Numbers n
WHERE n.n <= 100;
PRINT N'  Done: ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows.';

-- =====================================================================
-- 4. Sinh 1.200 TONKHO (12 CN x 100 SP) - mapping unique
-- =====================================================================
PRINT N'[4/7] Sinh 1.200 TONKHO...';
INSERT INTO perf.TONKHO (MaCN, MaSP, SoLuongTon, NguongTonToiThieu, DaCanhBaoTonThap)
SELECT N'CN' + RIGHT(N'000' + CAST(((n.n - 1) / 100) + 1 AS NVARCHAR(10)), 3),
       N'SP' + RIGHT(N'000000' + CAST(((n.n - 1) % 100) + 1 AS NVARCHAR(10)), 8),
       100 + (n.n % 1000),
       50,  -- NguongTonToiThieu default
       0    -- DaCanhBaoTonThap
FROM perf.Numbers n
WHERE n.n <= 1200;
PRINT N'  Done: ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows.';

-- =====================================================================
-- 5. Sinh 70.000 HOADON (chia batch 10k để tránh log bloat)
-- =====================================================================
PRINT N'[5/7] Sinh 70.000 HOADON (batch 10k)...';
DECLARE @TotalHD INT = 70000;
DECLARE @BatchSize INT = 10000;
DECLARE @Start INT = 1;

WHILE @Start <= @TotalHD
BEGIN
    DECLARE @End INT = CASE WHEN @Start + @BatchSize - 1 > @TotalHD THEN @TotalHD ELSE @Start + @BatchSize - 1 END;
    
    INSERT INTO perf.HOADON
        (MaHD, MaHV, MaNV, MaCN, NgayLap, TongTien, GiamGia, HinhThucTT, TrangThai, DaTruKho)
    SELECT N'HD' + RIGHT(N'00000000' + CAST(n.n AS NVARCHAR(10)), 8),
           N'HV' + RIGHT(N'000000' + CAST(((n.n % 1000) + 1) AS NVARCHAR(10)), 8),
           N'NV' + RIGHT(N'000000' + CAST(((n.n % 50) + 1) AS NVARCHAR(10)), 8),
           N'CN' + RIGHT(N'000' + CAST(((n.n % 12) + 1) AS NVARCHAR(10)), 3),
           DATEADD(DAY, -(n.n % 365), '2027-01-01'),
           CAST(1000000 + (n.n % 900000) AS DECIMAL(15,0)),
           0,
           N'Tiền mặt',
           N'Đã thanh toán',
           1
    FROM perf.Numbers n
    WHERE n.n BETWEEN @Start AND @End;

    PRINT N'  Batch ' + CAST(@Start AS VARCHAR) + N'-' + CAST(@End AS VARCHAR) + N': ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows.';
    SET @Start = @End + 1;
END
PRINT N'  Done: 70.000 HOADON.';

-- =====================================================================
-- 6. Sinh 140.000 CHITIETBANHANG (2 dòng/HD, batch theo HD)
-- =====================================================================
PRINT N'[6/7] Sinh 140.000 CHITIETBANHANG (batch 20k HD = 40k rows)...';
DECLARE @TotalHD_CT INT = 70000;
DECLARE @BatchSize_CT INT = 20000; -- 20k HD = 40k rows per batch
DECLARE @Start_CT INT = 1;

WHILE @Start_CT <= @TotalHD_CT
BEGIN
    DECLARE @End_CT INT = CASE WHEN @Start_CT + @BatchSize_CT - 1 > @TotalHD_CT THEN @TotalHD_CT ELSE @Start_CT + @BatchSize_CT - 1 END;
    
    INSERT INTO perf.CHITIETBANHANG (MaHD, MaSP, MaGoi, SoLuong, DonGia)
    SELECT h.MaHD,
           N'SP' + RIGHT(N'000000' + CAST(((ABS(CHECKSUM(h.MaHD)) + g.n) % 100) + 1 AS NVARCHAR(10)), 8),
           NULL,
           1 + (g.n % 5),
           s.GiaBan
    FROM perf.HOADON h
    CROSS JOIN perf.Numbers g
    JOIN perf.SANPHAM s
      ON s.MaSP = N'SP' + RIGHT(N'000000' + CAST(((ABS(CHECKSUM(h.MaHD)) + g.n) % 100) + 1 AS NVARCHAR(10)), 8)
    WHERE g.n <= 2
      AND h.MaHD BETWEEN N'HD' + RIGHT(N'00000000' + CAST(@Start_CT AS NVARCHAR(10)), 8)
                     AND N'HD' + RIGHT(N'00000000' + CAST(@End_CT AS NVARCHAR(10)), 8);

    PRINT N'  Batch HD ' + CAST(@Start_CT AS VARCHAR) + N'-' + CAST(@End_CT AS VARCHAR) + N': ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows.';
    SET @Start_CT = @End_CT + 1;
END
PRINT N'  Done: 140.000 CHITIETBANHANG.';

-- =====================================================================
-- 7. Sinh 300.000 CHECKIN (batch 50k) - bản không partition
-- =====================================================================
PRINT N'[7/7] Sinh 300.000 CHECKIN (batch 50k)...';
DECLARE @TotalCheckin INT = 300000;
DECLARE @BatchSize_CI INT = 50000;
DECLARE @Start_CI INT = 1;

WHILE @Start_CI <= @TotalCheckin
BEGIN
    DECLARE @End_CI INT = CASE WHEN @Start_CI + @BatchSize_CI - 1 > @TotalCheckin THEN @TotalCheckin ELSE @Start_CI + @BatchSize_CI - 1 END;
    
    INSERT INTO perf.CHECKIN (MaHV, MaCN, TGVao, TGRa, CuaKiemSoat)
    SELECT N'HV' + RIGHT(N'000000' + CAST(((n.n % 1000) + 1) AS NVARCHAR(10)), 8),
           N'CN' + RIGHT(N'000' + CAST(((n.n % 12) + 1) AS NVARCHAR(10)), 3),
           DATEADD(MINUTE, (n.n % 3000000), DATEADD(DAY, -(n.n % 365), '2027-01-01')),
           CASE WHEN n.n % 10 = 0 THEN NULL
                ELSE DATEADD(MINUTE, 10 + (n.n % 60),
                     DATEADD(MINUTE, (n.n % 3000000), DATEADD(DAY, -(n.n % 365), '2027-01-01')))
           END,
           N'QR' + RIGHT(N'00000000' + CAST(n.n AS NVARCHAR(10)), 8)
    FROM perf.Numbers n
    WHERE n.n BETWEEN @Start_CI AND @End_CI;

    PRINT N'  Batch ' + CAST(@Start_CI AS VARCHAR) + N'-' + CAST(@End_CI AS VARCHAR) + N': ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows.';
    SET @Start_CI = @End_CI + 1;
    
    -- Checkpoint để giảm log
    CHECKPOINT;
END

-- =====================================================================
-- 8. Sinh 300.000 CHECKIN_Partitioned (cùng dữ liệu, batch 50k)
-- =====================================================================
PRINT N'  Sinh 300.000 CHECKIN_Partitioned (batch 50k)...';
SET @Start_CI = 1;

WHILE @Start_CI <= @TotalCheckin
BEGIN
    DECLARE @End_CI INT = CASE WHEN @Start_CI + @BatchSize_CI - 1 > @TotalCheckin THEN @TotalCheckin ELSE @Start_CI + @BatchSize_CI - 1 END;
    
    INSERT INTO perf.CHECKIN_Partitioned (MaHV, MaCN, TGVao, TGRa, CuaKiemSoat)
    SELECT N'HV' + RIGHT(N'000000' + CAST(((n.n % 1000) + 1) AS NVARCHAR(10)), 8),
           N'CN' + RIGHT(N'000' + CAST(((n.n % 12) + 1) AS NVARCHAR(10)), 3),
           DATEADD(MINUTE, (n.n % 3000000), DATEADD(DAY, -(n.n % 365), '2027-01-01')),
           CASE WHEN n.n % 10 = 0 THEN NULL
                ELSE DATEADD(MINUTE, 10 + (n.n % 60),
                     DATEADD(MINUTE, (n.n % 3000000), DATEADD(DAY, -(n.n % 365), '2027-01-01')))
           END,
           N'QR' + RIGHT(N'00000000' + CAST(n.n AS NVARCHAR(10)), 8)
    FROM perf.Numbers n
    WHERE n.n BETWEEN @Start_CI AND @End_CI;

    PRINT N'  Batch ' + CAST(@Start_CI AS VARCHAR) + N'-' + CAST(@End_CI AS VARCHAR) + N': ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows.';
    SET @Start_CI = @End_CI + 1;
    CHECKPOINT;
END

PRINT N'  Done: 300.000 CHECKIN + 300.000 CHECKIN_Partitioned.';

PRINT N'=====================================';
PRINT N'Hoàn tất sinh dữ liệu perf!';
PRINT N'  HOIVIEN: 1.000';
PRINT N'  SANPHAM: 100';
PRINT N'  TONKHO: 1.200';
PRINT N'  HOADON: 70.000';
PRINT N'  CHITIETBANHANG: 140.000';
PRINT N'  CHECKIN: 300.000';
PRINT N'  CHECKIN_Partitioned: 300.000';
PRINT N'Tổng: ~612.300 rows';
PRINT N'=====================================';
GO