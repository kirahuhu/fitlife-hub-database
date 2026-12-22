-- =====================================================================
-- File: tests/Constraints/Test_trg_GOIDICHVU_GoiPT.sql
-- Mục tiêu: Test trigger trg_GOIDICHVU_GoiPT (RB10)
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB10
-- Trạng thái: SOURCE ONLY — script để review; chưa chạy.
-- An toàn: Test trong transaction + ROLLBACK.
-- =====================================================================

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
SET XACT_ABORT ON;
USE FitLifeHub;
GO

IF OBJECT_ID(N'tempdb..#Baseline') IS NOT NULL DROP TABLE #Baseline;
CREATE TABLE #Baseline
(
    GP INT NOT NULL,
    GPPT INT NOT NULL
);
INSERT INTO #Baseline (GP, GPPT)
SELECT (SELECT COUNT(*) FROM dbo.GOIDICHVU),
       (SELECT COUNT(*) FROM dbo.GOIPT);
GO

PRINT N'=== Test trg_GOIDICHVU_GoiPT (RB10) ===';

-- =====================================================================
-- Case 1: INSERT gói PT 1-1 KHÔNG có GOIPT -> thành công (trigger chỉ kiểm tra khi UPDATE)
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.GOIDICHVU (MaGoi, TenGoi, LoaiGoi, ThoiHan, GiaTien, TrangThaiKD)
    VALUES (N'GPTEST01', N'Gói Test PT 1-1', N'PT 1-1', 30, 500000, N'Đang kinh doanh');

    -- INSERT thành công vì trigger chỉ kiểm tra khi UPDATE
    -- RB10 được kiểm tra khi UPDATE LoaiGoi từ PT 1-1 sang khác (Case 4)
    PRINT N'Case 1 PASS: INSERT PT 1-1 không có GOIPT -> thành công (trigger chỉ kiểm tra UPDATE).';

    -- Dọn dọn
    DELETE FROM dbo.GOIDICHVU WHERE MaGoi = N'GPTEST01';
END TRY
BEGIN CATCH
    THROW;
END CATCH;

IF @@TRANCOUNT > 0 COMMIT TRANSACTION;
GO

-- =====================================================================
-- Case 2: INSERT gói PT 1-1 CÓ GOIPT -> thành công
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.GOIDICHVU (MaGoi, TenGoi, LoaiGoi, ThoiHan, GiaTien, TrangThaiKD)
    VALUES (N'GPTEST02', N'Gói Test PT 1-1 có GOIPT', N'PT 1-1', 30, 500000, N'Đang kinh doanh');

    INSERT INTO dbo.GOIPT (MaGoi, SoBuoiPT)
    VALUES (N'GPTEST02', 10);

    PRINT N'Case 2 PASS: INSERT PT 1-1 có GOIPT -> thành công.';
END TRY
BEGIN CATCH
    THROW;
END CATCH;

-- Dọn dọn
DELETE FROM dbo.GOIPT WHERE MaGoi = N'GPTEST02';
DELETE FROM dbo.GOIDICHVU WHERE MaGoi = N'GPTEST02';
IF @@TRANCOUNT > 0 COMMIT TRANSACTION;
GO

-- =====================================================================
-- Case 3: INSERT gói KHÔNG phải PT 1-1 CÓ GOIPT -> thành công (trigger chỉ kiểm tra khi UPDATE)
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    -- INSERT GOIDICHVU trước (vì GOIPT có FK tới GOIDICHVU)
    INSERT INTO dbo.GOIDICHVU (MaGoi, TenGoi, LoaiGoi, ThoiHan, GiaTien, TrangThaiKD)
    VALUES (N'GPTEST03', N'Gói Test Gym có GOIPT', N'Gym', 30, 300000, N'Đang kinh doanh');

    INSERT INTO dbo.GOIPT (MaGoi, SoBuoiPT)
    VALUES (N'GPTEST03', 5);

    -- INSERT thành công vì trigger chỉ kiểm tra khi UPDATE
    -- RB10 được kiểm tra khi UPDATE LoaiGoi từ PT 1-1 sang khác (Case 4)
    PRINT N'Case 3 PASS: INSERT Gym có GOIPT -> thành công (trigger chỉ kiểm tra UPDATE).';

    -- Dọn dọn
    DELETE FROM dbo.GOIPT WHERE MaGoi = N'GPTEST03';
    DELETE FROM dbo.GOIDICHVU WHERE MaGoi = N'GPTEST03';
END TRY
BEGIN CATCH
    THROW;
END CATCH;

IF @@TRANCOUNT > 0 COMMIT TRANSACTION;
GO

-- =====================================================================
-- Case 4: UPDATE LoaiGoi từ PT 1-1 sang khác KHI VẪN CÓ GOIPT -> 62003
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    -- Tạo gói PT 1-1 có GOIPT (INSERT GOIDICHVU trước vì GOIPT có FK tới GOIDICHVU)
    INSERT INTO dbo.GOIDICHVU (MaGoi, TenGoi, LoaiGoi, ThoiHan, GiaTien, TrangThaiKD)
    VALUES (N'GPTEST04', N'Gói Test PT->Gym', N'PT 1-1', 30, 500000, N'Đang kinh doanh');

    INSERT INTO dbo.GOIPT (MaGoi, SoBuoiPT)
    VALUES (N'GPTEST04', 8);

    -- Cập nhật LoaiGoi sang Gym (vẫn còn GOIPT)
    UPDATE dbo.GOIDICHVU
    SET LoaiGoi = N'Gym'
    WHERE MaGoi = N'GPTEST04';
    THROW 59997, N'Case 4: Kỳ vọng lỗi 62003 nhưng UPDATE đã thành công.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 62003 THROW;
    PRINT N'Case 4 PASS: UPDATE PT 1-1 -> Gym khi còn GOIPT -> 62003.';
END CATCH;

IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

-- =====================================================================
-- Case 5: UPDATE LoaiGoi từ PT 1-1 sang khác SAU KHI XÓA GOIPT -> thành công
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    -- Tạo gói PT 1-1 có GOIPT (INSERT GOIDICHVU trước)
    INSERT INTO dbo.GOIDICHVU (MaGoi, TenGoi, LoaiGoi, ThoiHan, GiaTien, TrangThaiKD)
    VALUES (N'GPTEST05', N'Gói Test PT->Gym sau xóa GOIPT', N'PT 1-1', 30, 500000, N'Đang kinh doanh');

    INSERT INTO dbo.GOIPT (MaGoi, SoBuoiPT)
    VALUES (N'GPTEST05', 6);

    -- Xóa GOIPT trước
    DELETE FROM dbo.GOIPT WHERE MaGoi = N'GPTEST05';

    -- Cập nhật LoaiGoi sang Gym
    UPDATE dbo.GOIDICHVU
    SET LoaiGoi = N'Gym'
    WHERE MaGoi = N'GPTEST05';

    PRINT N'Case 5 PASS: Xóa GOIPT rồi UPDATE PT 1-1 -> Gym -> thành công.';
END TRY
BEGIN CATCH
    THROW;
END CATCH

-- Dọn dọn
DELETE FROM dbo.GOIDICHVU WHERE MaGoi = N'GPTEST05';
IF @@TRANCOUNT > 0 COMMIT TRANSACTION;
GO

-- =====================================================================
-- Case 6: INSERT gói PT 1-1 với SoBuoiPT <= 0 -> CHECK constraint (nếu có)
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.GOIPT (MaGoi, SoBuoiPT)
    VALUES (N'GPTEST06', 0);
    THROW 59997, N'Case 6: Kỳ vọng lỗi CHECK SoBuoiPT > 0 nhưng INSERT đã thành công.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 547 PRINT N'Case 6 PASS: SoBuoiPT = 0 -> CHECK constraint violation.';
    ELSE THROW;
END CATCH;

IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
GO

-- =====================================================================
-- Kiểm tra cuối: baseline
-- =====================================================================
IF (SELECT COUNT(*) FROM dbo.GOIDICHVU) <> (SELECT GP FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.GOIPT) <> (SELECT GPPT FROM #Baseline)
    THROW 59999, N'Kết quả: dữ liệu không trở về baseline sau test.', 1;

PRINT N'FINAL PASS: Test trg_GOIDICHVU_GoiPT (RB10) đã chạy; dữ liệu về baseline.';
GO