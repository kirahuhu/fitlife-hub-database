-- =====================================================================
-- File: tests/Functional/Test_Partition_CheckIn.sql
-- Mục tiêu: Kiểm tra thiết kế vật lý CHECKIN sau quyết định D3 (23/12/2026)
--   - Mọi index của CHECKIN aligned trên PS_CheckIn_ByMonth (kể cả PK)
--   - TRUNCATE ... WITH (PARTITIONS) chạy được (trước đây lỗi 3756)
--   - IX_CHECKIN_ChuaRa có TGRa trong INCLUDE
--   - sp_CheckOut vẫn ghi đúng 1 lượt khi lọc theo (MaCheckIn, TGVao)
-- An toàn: mọi thay đổi dữ liệu nằm trong transaction và ROLLBACK.
-- =====================================================================

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET NOCOUNT ON;
SET XACT_ABORT OFF;
USE FitLifeHub;
GO

IF OBJECT_ID(N'tempdb..#KetQua') IS NOT NULL DROP TABLE #KetQua;
CREATE TABLE #KetQua (STT INT IDENTITY, TenCase NVARCHAR(200), KetQua VARCHAR(4), GhiChu NVARCHAR(400));
GO

-- =====================================================================
-- Case 1: không còn index CHECKIN nào nằm ngoài partition scheme
-- Case 2: PK_CHECKIN = (MaCheckIn, TGVao), NONCLUSTERED, trên PS_CheckIn_ByMonth
-- Case 3: IX_CHECKIN_ChuaRa INCLUDE có TGRa, lọc TGRa IS NULL
-- =====================================================================
DECLARE @KhongAligned INT = (
    SELECT COUNT(*) FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID(N'dbo.CHECKIN')
      AND i.data_space_id NOT IN (SELECT data_space_id FROM sys.partition_schemes));
INSERT #KetQua VALUES (N'Case 1: mọi index CHECKIN aligned',
    CASE WHEN @KhongAligned = 0 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Không aligned: ', @KhongAligned));

DECLARE @PkKey NVARCHAR(200) = (
    SELECT STRING_AGG(COL_NAME(ic.object_id, ic.column_id), ',') WITHIN GROUP (ORDER BY ic.key_ordinal)
    FROM sys.indexes i
    JOIN sys.index_columns ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id AND ic.is_included_column = 0
    WHERE i.object_id = OBJECT_ID(N'dbo.CHECKIN') AND i.is_primary_key = 1);
DECLARE @PkDs NVARCHAR(128) = (
    SELECT ds.name FROM sys.indexes i JOIN sys.data_spaces ds ON ds.data_space_id = i.data_space_id
    WHERE i.object_id = OBJECT_ID(N'dbo.CHECKIN') AND i.is_primary_key = 1);
DECLARE @PkType TINYINT = (SELECT type FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND is_primary_key = 1);
INSERT #KetQua VALUES (N'Case 2: PK_CHECKIN (MaCheckIn, TGVao) nonclustered trên PS_CheckIn_ByMonth',
    CASE WHEN @PkKey = N'MaCheckIn,TGVao' AND @PkDs = N'PS_CheckIn_ByMonth' AND @PkType = 2 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(@PkKey, N' / ', @PkDs));

DECLARE @IncChuaRa NVARCHAR(200) = (
    SELECT STRING_AGG(COL_NAME(ic.object_id, ic.column_id), ',') WITHIN GROUP (ORDER BY ic.index_column_id)
    FROM sys.indexes i
    JOIN sys.index_columns ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id AND ic.is_included_column = 1
    WHERE i.object_id = OBJECT_ID(N'dbo.CHECKIN') AND i.name = N'IX_CHECKIN_ChuaRa');
DECLARE @LocChuaRa NVARCHAR(200) = (
    SELECT filter_definition FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'IX_CHECKIN_ChuaRa');
INSERT #KetQua VALUES (N'Case 3: IX_CHECKIN_ChuaRa INCLUDE có TGRa',
    CASE WHEN @IncChuaRa = N'MaHV,CuaKiemSoat,TGRa' AND @LocChuaRa = N'([TGRa] IS NULL)' THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(@IncChuaRa, N' / ', @LocChuaRa));
GO

-- =====================================================================
-- Case 4: TRUNCATE đúng 1 partition (tháng 01/2026), tháng khác giữ nguyên
-- =====================================================================
DECLARE @Kq TABLE (TenCase NVARCHAR(200), KetQua VARCHAR(4), GhiChu NVARCHAR(400));
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @P INT = $PARTITION.PF_CheckIn_ByMonth(CAST('2026-01-15' AS DATETIME2));
    DECLARE @TruocKhac BIGINT, @SauThang BIGINT, @SauKhac BIGINT, @Lenh NVARCHAR(200);

    INSERT INTO dbo.CHECKIN (MaHV, MaCN, TGVao, TGRa, CuaKiemSoat)
    VALUES (N'HV0003', N'CN001', '2026-01-10T08:00:00', '2026-01-10T09:30:00', 'CUA01'),
           (N'HV0004', N'CN001', '2026-01-20T18:00:00', '2026-01-20T19:00:00', 'CUA01'),
           (N'HV0005', N'CN002', '2026-02-05T07:00:00', '2026-02-05T08:00:00', 'CUA02');

    SELECT @TruocKhac = COUNT_BIG(*) FROM dbo.CHECKIN WHERE $PARTITION.PF_CheckIn_ByMonth(TGVao) <> @P;

    SET @Lenh = N'TRUNCATE TABLE dbo.CHECKIN WITH (PARTITIONS (' + CAST(@P AS NVARCHAR(10)) + N'));';
    EXEC sys.sp_executesql @Lenh;

    SELECT @SauThang = COUNT_BIG(*) FROM dbo.CHECKIN WHERE TGVao >= '2026-01-01' AND TGVao < '2026-02-01';
    SELECT @SauKhac  = COUNT_BIG(*) FROM dbo.CHECKIN WHERE $PARTITION.PF_CheckIn_ByMonth(TGVao) <> @P;

    INSERT @Kq VALUES (N'Case 4: TRUNCATE ... WITH (PARTITIONS) chỉ xóa tháng 01/2026',
        CASE WHEN @SauThang = 0 AND @SauKhac = @TruocKhac THEN 'PASS' ELSE 'FAIL' END,
        CONCAT(N'Partition ', @P, N'; còn lại tháng 01: ', @SauThang, N'; tháng khác ', @TruocKhac, N' -> ', @SauKhac));
END TRY
BEGIN CATCH
    INSERT @Kq VALUES (N'Case 4: TRUNCATE ... WITH (PARTITIONS) chỉ xóa tháng 01/2026', 'FAIL',
        CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()));
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #KetQua (TenCase, KetQua, GhiChu) SELECT TenCase, KetQua, GhiChu FROM @Kq;
GO

-- =====================================================================
-- Case 5: check-out cập nhật đúng lượt đang mở (lọc MaCheckIn + TGVao)
-- =====================================================================
DECLARE @Kq TABLE (TenCase NVARCHAR(200), KetQua VARCHAR(4), GhiChu NVARCHAR(400));
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @Vao DATETIME2 = DATEADD(HOUR, -2, SYSDATETIME()),
            @Ra DATETIME2 = DATEADD(MINUTE, -5, SYSDATETIME());
    DECLARE @CO TABLE (MaCheckIn BIGINT, MaHV CHAR(10), TGVao DATETIME2, TGRa DATETIME2, SoDong INT);

    INSERT INTO dbo.CHECKIN (MaHV, MaCN, TGVao, TGRa, CuaKiemSoat)
    VALUES (N'HV0006', N'CN001', DATEADD(DAY, -3, @Vao), DATEADD(DAY, -3, @Ra), 'CUA01'),
           (N'HV0006', N'CN001', @Vao, NULL, 'CUA01');

    INSERT INTO @CO EXEC dbo.sp_CheckOut @MaHV = N'HV0006', @MaCN = N'CN001', @TGRa = @Ra;

    INSERT @Kq VALUES (N'Case 5: sp_CheckOut ghi TGRa cho đúng lượt đang mở',
        CASE WHEN (SELECT SoDong FROM @CO) = 1
              AND (SELECT TGVao FROM @CO) = @Vao
              AND NOT EXISTS (SELECT 1 FROM dbo.CHECKIN WHERE MaHV = N'HV0006' AND TGRa IS NULL)
              AND (SELECT COUNT(*) FROM dbo.CHECKIN WHERE MaHV = N'HV0006' AND TGRa = @Ra) = 1
             THEN 'PASS' ELSE 'FAIL' END, NULL);
END TRY
BEGIN CATCH
    INSERT @Kq VALUES (N'Case 5: sp_CheckOut ghi TGRa cho đúng lượt đang mở', 'FAIL',
        CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()));
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #KetQua (TenCase, KetQua, GhiChu) SELECT TenCase, KetQua, GhiChu FROM @Kq;
GO

-- =====================================================================
-- Tổng kết
-- =====================================================================
SELECT STT, KetQua, TenCase, GhiChu FROM #KetQua ORDER BY STT;

DECLARE @Fail INT = (SELECT COUNT(*) FROM #KetQua WHERE KetQua = 'FAIL'),
        @Tong INT = (SELECT COUNT(*) FROM #KetQua),
        @SoCaseCanCo INT = 5;
IF @Tong <> @SoCaseCanCo
BEGIN
    PRINT CONCAT(N'=== Test_Partition_CheckIn: FAIL - chỉ ghi nhận ', @Tong, N'/', @SoCaseCanCo, N' case ===');
    THROW 59901, N'Test_Partition_CheckIn thiếu case.', 1;
END
IF @Fail = 0
    PRINT CONCAT(N'=== Test_Partition_CheckIn: PASS ', @Tong, N'/', @Tong, N' ===');
ELSE
BEGIN
    PRINT CONCAT(N'=== Test_Partition_CheckIn: FAIL ', @Fail, N'/', @Tong, N' ===');
    THROW 59900, N'Test_Partition_CheckIn có case FAIL.', 1;
END
GO
