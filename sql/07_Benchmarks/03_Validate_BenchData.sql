-- =====================================================================
-- File: 03_Validate_BenchData.sql
-- Mục tiêu: Kiểm tra dữ liệu benchmark trước khi đo:
--   (1) số dòng >= 70.000 cho bảng chính, (2) phân bố partition CHECKIN,
--   (3) constraint còn TRUSTED + không vi phạm, (4) trùng lịch PT, (5) dung lượng.
-- Chạy:    sqlcmd -S localhost -E -C -I -b -f 65001 -W -s"|" -i 03_Validate_BenchData.sql
-- =====================================================================
USE FitLifeHub_Benchmark;
GO
SET NOCOUNT ON;
GO

PRINT N'=== (1) Số dòng ===';
SELECT Bang, SoDong, CASE WHEN SoDong >= 70000 THEN 'OK >= 70k' ELSE '(bảng nhỏ)' END AS GhiChu
FROM (
    SELECT 'HOIVIEN' AS Bang, COUNT_BIG(*) AS SoDong FROM dbo.HOIVIEN
    UNION ALL SELECT 'HOADON', COUNT_BIG(*) FROM dbo.HOADON
    UNION ALL SELECT 'CHITIETBANHANG', COUNT_BIG(*) FROM dbo.CHITIETBANHANG
    UNION ALL SELECT 'DANGKYGOI', COUNT_BIG(*) FROM dbo.DANGKYGOI
    UNION ALL SELECT 'LICHHENPT', COUNT_BIG(*) FROM dbo.LICHHENPT
    UNION ALL SELECT 'CHECKIN', COUNT_BIG(*) FROM dbo.CHECKIN
    UNION ALL SELECT 'CHECKIN_KhongPartition', COUNT_BIG(*) FROM dbo.CHECKIN_KhongPartition
) t;

PRINT N'=== (2) Phân bố CHECKIN theo partition (PF_CheckIn_ByMonth) ===';
SELECT p.partition_number,
       CAST(prv_lo.value AS DATE) AS TuNgay,
       CAST(prv_hi.value AS DATE) AS DenTruoc,
       p.rows AS SoDong
FROM sys.partitions p
JOIN sys.indexes i ON i.object_id = p.object_id AND i.index_id = p.index_id
JOIN sys.partition_schemes ps ON ps.data_space_id = i.data_space_id
LEFT JOIN sys.partition_range_values prv_lo
       ON prv_lo.function_id = ps.function_id AND prv_lo.boundary_id = p.partition_number - 1
LEFT JOIN sys.partition_range_values prv_hi
       ON prv_hi.function_id = ps.function_id AND prv_hi.boundary_id = p.partition_number
WHERE p.object_id = OBJECT_ID(N'dbo.CHECKIN') AND i.name = N'IX_CHECKIN_TGVao'
ORDER BY p.partition_number;

PRINT N'=== (3) Constraint: không có FK/CHECK bị NOT TRUSTED hoặc disabled ===';
SELECT 'FK' AS Loai, name, is_disabled, is_not_trusted FROM sys.foreign_keys WHERE is_disabled = 1 OR is_not_trusted = 1
UNION ALL
SELECT 'CHECK', name, is_disabled, is_not_trusted FROM sys.check_constraints WHERE is_disabled = 1 OR is_not_trusted = 1;
PRINT N'(rỗng = OK)';

PRINT N'=== (3b) DBCC CHECKCONSTRAINTS (rỗng = không vi phạm) ===';
DBCC CHECKCONSTRAINTS WITH ALL_CONSTRAINTS, NO_INFOMSGS;

PRINT N'=== (3c) Trigger đã bật lại ===';
SELECT OBJECT_NAME(parent_id) AS Bang, name, is_disabled FROM sys.triggers;

PRINT N'=== (4) Trùng lịch PT (RB27, buổi 60 phút) - phải = 0 ===';
SELECT COUNT(*) AS SoCapTrung
FROM dbo.LICHHENPT a
JOIN dbo.LICHHENPT b
  ON b.MaPT = a.MaPT AND b.MaLH > a.MaLH
 AND b.TrangThai <> N'Hủy' AND a.TrangThai <> N'Hủy'
 AND b.NgayGioTap < DATEADD(MINUTE, 60, a.NgayGioTap)
 AND a.NgayGioTap < DATEADD(MINUTE, 60, b.NgayGioTap);

PRINT N'=== (4b) Phân bố trạng thái ===';
SELECT 'HOADON' AS Bang, TrangThai, COUNT(*) AS SoDong FROM dbo.HOADON GROUP BY TrangThai
UNION ALL SELECT 'DANGKYGOI', TrangThai, COUNT(*) FROM dbo.DANGKYGOI GROUP BY TrangThai
UNION ALL SELECT 'LICHHENPT', TrangThai, COUNT(*) FROM dbo.LICHHENPT GROUP BY TrangThai
UNION ALL SELECT 'CHECKIN (TGRa NULL)', N'Chưa check-out', COUNT(*) FROM dbo.CHECKIN WHERE TGRa IS NULL
ORDER BY 1, 2;

PRINT N'=== (5) Dung lượng (MB) ===';
SELECT OBJECT_NAME(ps.object_id) AS Bang,
       SUM(CASE WHEN ps.index_id IN (0, 1) THEN ps.row_count ELSE 0 END) AS SoDong,
       CAST(SUM(ps.used_page_count) * 8 / 1024.0 AS DECIMAL(10, 1)) AS MB_TongIndex
FROM sys.dm_db_partition_stats ps
WHERE OBJECT_NAME(ps.object_id) IN (N'HOIVIEN', N'HOADON', N'CHITIETBANHANG', N'DANGKYGOI',
                                    N'LICHHENPT', N'CHECKIN', N'CHECKIN_KhongPartition')
GROUP BY ps.object_id
ORDER BY SoDong DESC;
GO
