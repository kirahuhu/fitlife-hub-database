-- =====================================================================
-- File: 07_Benchmark_Maintenance.sql
-- Mục tiêu: So sánh CÓ / KHÔNG partition ở tác vụ BẢO TRÌ CHECKIN (lợi ích chính của partition):
--   M-01  Rebuild index cho 1 tháng      : REBUILD PARTITION = n   vs  REBUILD toàn bảng
--   M-02  Xóa (lưu trữ) dữ liệu tháng cũ : TRUNCATE ... WITH (PARTITIONS) vs DELETE
--         + kiểm tra ràng buộc: TRUNCATE/SWITCH partition đòi hỏi MỌI index phải aligned.
--
-- !!! Script này XÓA dữ liệu tháng 01/2026 trong FitLifeHub_Benchmark.
--     Chỉ chạy SAU 04-06. Muốn đo lại từ đầu: chạy lại 02_Generate_BenchData.sql (hoặc -Setup).
-- Chạy:   sqlcmd -S localhost -E -C -I -b -f 65001 -W -s"|" -i 07_Benchmark_Maintenance.sql
-- =====================================================================
USE FitLifeHub_Benchmark;
GO
SET NOCOUNT ON;
GO
IF DB_NAME() <> N'FitLifeHub_Benchmark'
BEGIN
    THROW 50000, N'Script này chỉ chạy trong FitLifeHub_Benchmark.', 1;
END
GO

IF OBJECT_ID(N'tempdb..#KQ') IS NOT NULL DROP TABLE #KQ;
CREATE TABLE #KQ (
    Ma        VARCHAR(10),
    ThaoTac   NVARCHAR(200),
    Bang      NVARCHAR(40),
    SoDong    BIGINT NULL,
    ThoiGian_ms INT NULL,
    Log_KB    BIGINT NULL,
    GhiChu    NVARCHAR(500) NULL
);
GO

-- =====================================================================
-- M-01. Rebuild index của 1 tháng (tháng 11/2026 = partition 12)
-- =====================================================================
DECLARE @t DATETIME2(7), @rows BIGINT;

SELECT @rows = rows FROM sys.partitions
WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND index_id = INDEXPROPERTY(OBJECT_ID(N'dbo.CHECKIN'), N'IX_CHECKIN_CNVao', 'IndexID')
  AND partition_number = 12;
SET @t = SYSDATETIME();
ALTER INDEX IX_CHECKIN_CNVao ON dbo.CHECKIN REBUILD PARTITION = 12;
INSERT #KQ VALUES ('M-01', N'REBUILD IX_CHECKIN_CNVao chỉ tháng 11 (PARTITION = 12)', N'CHECKIN',
                   @rows, DATEDIFF(MILLISECOND, @t, SYSDATETIME()), NULL, N'Có partition: chỉ rebuild phần dữ liệu cần bảo trì');

SET @t = SYSDATETIME();
ALTER INDEX IX_CHECKIN_CNVao ON dbo.CHECKIN_KhongPartition REBUILD;
INSERT #KQ VALUES ('M-01', N'REBUILD IX_CHECKIN_CNVao toàn bảng', N'CHECKIN_KhongPartition',
                   (SELECT COUNT_BIG(*) FROM dbo.CHECKIN_KhongPartition), DATEDIFF(MILLISECOND, @t, SYSDATETIME()), NULL,
                   N'Không partition: không rebuild riêng 1 tháng được');
GO

-- =====================================================================
-- M-02a. KHÔNG partition: xóa tháng 01/2026 bằng DELETE (ghi log từng dòng)
-- =====================================================================
DECLARE @t DATETIME2(7) = SYSDATETIME(), @n BIGINT, @log BIGINT;
BEGIN TRAN;
    DELETE FROM dbo.CHECKIN_KhongPartition
    WHERE TGVao >= '2026-01-01' AND TGVao < '2026-02-01';
    SET @n = @@ROWCOUNT;
    SELECT @log = SUM(dt.database_transaction_log_bytes_used) / 1024
    FROM sys.dm_tran_database_transactions dt
    JOIN sys.dm_tran_current_transaction ct ON ct.transaction_id = dt.transaction_id
    WHERE dt.database_id = DB_ID();
COMMIT;
INSERT #KQ VALUES ('M-02', N'Xóa tháng 01/2026 bằng DELETE', N'CHECKIN_KhongPartition',
                   @n, DATEDIFF(MILLISECOND, @t, SYSDATETIME()), @log, N'Ghi log từng dòng của bảng + 5 index');
GO

-- =====================================================================
-- M-02b. Vì sao mọi index phải aligned: tạo tạm 1 index KHÔNG aligned giống PK_CHECKIN
--        cũ (MaCheckIn trên [PRIMARY]) -> TRUNCATE partition bị từ chối (lỗi 3756).
--        Thiết kế hiện tại (D3): PK_CHECKIN (MaCheckIn, TGVao) trên PS_CheckIn_ByMonth.
-- =====================================================================
INSERT #KQ
SELECT 'M-02', N'Số index CHECKIN không aligned (thiết kế hiện tại)', N'CHECKIN', COUNT_BIG(*), NULL, NULL,
       N'Kỳ vọng 0'
FROM sys.indexes i
WHERE i.object_id = OBJECT_ID(N'dbo.CHECKIN')
  AND i.data_space_id NOT IN (SELECT data_space_id FROM sys.partition_schemes);

CREATE UNIQUE NONCLUSTERED INDEX IX_CHECKIN_KhongAligned ON dbo.CHECKIN (MaCheckIn) ON [PRIMARY];
BEGIN TRY
    TRUNCATE TABLE dbo.CHECKIN WITH (PARTITIONS (2));
    INSERT #KQ VALUES ('M-02', N'TRUNCATE partition 2 khi có index không aligned (như PK cũ)', N'CHECKIN', NULL, NULL, NULL,
                       N'Thành công (không mong đợi)');
END TRY
BEGIN CATCH
    INSERT #KQ VALUES ('M-02', N'TRUNCATE partition 2 khi có index không aligned (như PK cũ)', N'CHECKIN', NULL, NULL, NULL,
                       N'LỖI ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE());
END CATCH
DROP INDEX IX_CHECKIN_KhongAligned ON dbo.CHECKIN;
GO

-- =====================================================================
-- M-02c. CÓ partition, mọi index aligned: TRUNCATE partition tháng 01/2026 (partition 2)
-- =====================================================================
DECLARE @t DATETIME2(7), @n BIGINT, @log BIGINT;
SELECT @n = rows FROM sys.partitions
WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND index_id = 1 AND partition_number = 2;
SET @t = SYSDATETIME();
BEGIN TRAN;
    TRUNCATE TABLE dbo.CHECKIN WITH (PARTITIONS (2));
    SELECT @log = SUM(dt.database_transaction_log_bytes_used) / 1024
    FROM sys.dm_tran_database_transactions dt
    JOIN sys.dm_tran_current_transaction ct ON ct.transaction_id = dt.transaction_id
    WHERE dt.database_id = DB_ID();
COMMIT;
INSERT #KQ VALUES ('M-02', N'Xóa tháng 01/2026 bằng TRUNCATE ... WITH (PARTITIONS (2))', N'CHECKIN',
                   @n, DATEDIFF(MILLISECOND, @t, SYSDATETIME()), @log, N'Thao tác metadata: chỉ dealloc trang của partition');
GO

-- Kiểm tra: tháng 01 đã hết ở cả 2 bảng, các tháng khác giữ nguyên
INSERT #KQ
SELECT 'KT', N'Số dòng còn lại tháng 01/2026', N'CHECKIN', COUNT_BIG(*), NULL, NULL, NULL
FROM dbo.CHECKIN WHERE TGVao >= '2026-01-01' AND TGVao < '2026-02-01';
INSERT #KQ
SELECT 'KT', N'Số dòng còn lại tháng 01/2026', N'CHECKIN_KhongPartition', COUNT_BIG(*), NULL, NULL, NULL
FROM dbo.CHECKIN_KhongPartition WHERE TGVao >= '2026-01-01' AND TGVao < '2026-02-01';
INSERT #KQ
SELECT 'KT', N'Tổng số dòng còn lại', N'CHECKIN', COUNT_BIG(*), NULL, NULL, NULL FROM dbo.CHECKIN;
INSERT #KQ
SELECT 'KT', N'Tổng số dòng còn lại', N'CHECKIN_KhongPartition', COUNT_BIG(*), NULL, NULL, NULL FROM dbo.CHECKIN_KhongPartition;

SELECT Ma, ThaoTac, Bang, SoDong, ThoiGian_ms, Log_KB, GhiChu FROM #KQ;
GO
