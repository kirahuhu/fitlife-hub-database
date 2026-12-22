-- =====================================================================
-- File: tests/Constraints/Test_trg_GOIDICHVU_GoiPT.sql
-- Mục tiêu: Test trigger trg_GOIDICHVU_GoiPT + trg_GOIPT_ChiGoiPT (RB10)
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB10
-- An toàn: Mỗi case chạy trong transaction riêng và ROLLBACK; kiểm tra baseline cuối file.
-- Mã lỗi: 65001..65004 (xem 15c_trg_GOIDICHVU_GoiPT.sql).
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

PRINT N'=== Test RB10: trg_GOIDICHVU_GoiPT + trg_GOIPT_ChiGoiPT ===';

-- =====================================================================
-- Case 1: Tạo gói PT 1-1 đúng quy trình (GOIDICHVU + GOIPT cùng giao dịch) -> thành công
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.GOIDICHVU (MaGoi, TenGoi, LoaiGoi, ThoiHan, GiaTien, TrangThaiKD)
    VALUES (N'GPTEST01', N'Gói Test PT 1-1', N'PT 1-1', 30, 500000, N'Đang kinh doanh');
    INSERT INTO dbo.GOIPT (MaGoi, SoBuoiPT) VALUES (N'GPTEST01', 10);

    -- Sửa gói (giá) sau khi đã có GOIPT -> không bị chặn
    UPDATE dbo.GOIDICHVU SET GiaTien = 550000 WHERE MaGoi = N'GPTEST01';

    ROLLBACK TRANSACTION;
    PRINT N'Case 1 PASS: Tạo gói PT 1-1 kèm GOIPT rồi sửa giá -> thành công.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 2: Gói PT 1-1 chưa có GOIPT mà bị UPDATE -> 65001
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.GOIDICHVU (MaGoi, TenGoi, LoaiGoi, ThoiHan, GiaTien, TrangThaiKD)
    VALUES (N'GPTEST02', N'Gói Test PT 1-1 thiếu GOIPT', N'PT 1-1', 30, 500000, N'Đang kinh doanh');

    UPDATE dbo.GOIDICHVU SET GiaTien = 600000 WHERE MaGoi = N'GPTEST02';
    THROW 59997, N'Case 2: Kỳ vọng lỗi 65001 nhưng UPDATE đã thành công.', 1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() <> 65001 THROW;
    PRINT N'Case 2 PASS: UPDATE gói PT 1-1 chưa có GOIPT -> 65001.';
END CATCH;
GO

-- =====================================================================
-- Case 3: Thêm GOIPT cho gói không phải PT 1-1 -> 65004
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.GOIDICHVU (MaGoi, TenGoi, LoaiGoi, ThoiHan, GiaTien, TrangThaiKD)
    VALUES (N'GPTEST03', N'Gói Test Gym', N'Gym', 30, 300000, N'Đang kinh doanh');

    INSERT INTO dbo.GOIPT (MaGoi, SoBuoiPT) VALUES (N'GPTEST03', 5);
    THROW 59997, N'Case 3: Kỳ vọng lỗi 65004 nhưng INSERT GOIPT đã thành công.', 1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() <> 65004 THROW;
    PRINT N'Case 3 PASS: INSERT GOIPT cho gói Gym -> 65004.';
END CATCH;
GO

-- =====================================================================
-- Case 4: Đổi LoaiGoi PT 1-1 -> Gym khi vẫn còn GOIPT -> 65003
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.GOIDICHVU (MaGoi, TenGoi, LoaiGoi, ThoiHan, GiaTien, TrangThaiKD)
    VALUES (N'GPTEST04', N'Gói Test PT->Gym', N'PT 1-1', 30, 500000, N'Đang kinh doanh');
    INSERT INTO dbo.GOIPT (MaGoi, SoBuoiPT) VALUES (N'GPTEST04', 8);

    UPDATE dbo.GOIDICHVU SET LoaiGoi = N'Gym' WHERE MaGoi = N'GPTEST04';
    THROW 59997, N'Case 4: Kỳ vọng lỗi 65003 nhưng UPDATE đã thành công.', 1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() <> 65003 THROW;
    PRINT N'Case 4 PASS: UPDATE PT 1-1 -> Gym khi còn GOIPT -> 65003.';
END CATCH;
GO

-- =====================================================================
-- Case 5: Xóa GOIPT rồi đổi LoaiGoi PT 1-1 -> Gym -> thành công
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.GOIDICHVU (MaGoi, TenGoi, LoaiGoi, ThoiHan, GiaTien, TrangThaiKD)
    VALUES (N'GPTEST05', N'Gói Test PT->Gym sau xóa GOIPT', N'PT 1-1', 30, 500000, N'Đang kinh doanh');
    INSERT INTO dbo.GOIPT (MaGoi, SoBuoiPT) VALUES (N'GPTEST05', 6);

    DELETE FROM dbo.GOIPT WHERE MaGoi = N'GPTEST05';
    UPDATE dbo.GOIDICHVU SET LoaiGoi = N'Gym' WHERE MaGoi = N'GPTEST05';

    ROLLBACK TRANSACTION;
    PRINT N'Case 5 PASS: Xóa GOIPT rồi UPDATE PT 1-1 -> Gym -> thành công.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 6: Gói PT 1-1 với SoBuoiPT = 0 -> CHECK CK_GOIPT_SoBuoiPT (547)
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.GOIDICHVU (MaGoi, TenGoi, LoaiGoi, ThoiHan, GiaTien, TrangThaiKD)
    VALUES (N'GPTEST06', N'Gói Test PT 0 buổi', N'PT 1-1', 30, 500000, N'Đang kinh doanh');

    INSERT INTO dbo.GOIPT (MaGoi, SoBuoiPT) VALUES (N'GPTEST06', 0);
    THROW 59997, N'Case 6: Kỳ vọng lỗi CHECK SoBuoiPT > 0 nhưng INSERT đã thành công.', 1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() <> 547 OR ERROR_MESSAGE() NOT LIKE N'%CK_GOIPT_SoBuoiPT%' THROW;
    PRINT N'Case 6 PASS: SoBuoiPT = 0 -> CHECK CK_GOIPT_SoBuoiPT.';
END CATCH;
GO

-- =====================================================================
-- Case 7: Dữ liệu seed hiện có thỏa RB10 (mọi gói PT 1-1 có GOIPT, gói khác không có)
-- =====================================================================
IF EXISTS (SELECT 1 FROM dbo.GOIDICHVU g
           WHERE g.LoaiGoi = N'PT 1-1' AND NOT EXISTS (SELECT 1 FROM dbo.GOIPT p WHERE p.MaGoi = g.MaGoi))
   OR EXISTS (SELECT 1 FROM dbo.GOIPT p JOIN dbo.GOIDICHVU g ON g.MaGoi = p.MaGoi
              WHERE g.LoaiGoi <> N'PT 1-1')
    THROW 59996, N'Case 7: Dữ liệu GOIDICHVU/GOIPT hiện có vi phạm RB10.', 1;
PRINT N'Case 7 PASS: Dữ liệu hiện có thỏa RB10.';
GO

-- =====================================================================
-- Kiểm tra cuối: baseline
-- =====================================================================
IF (SELECT COUNT(*) FROM dbo.GOIDICHVU) <> (SELECT GP FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.GOIPT) <> (SELECT GPPT FROM #Baseline)
    THROW 59999, N'Kết quả: dữ liệu không trở về baseline sau test.', 1;

PRINT N'FINAL PASS: Test RB10 đã chạy; dữ liệu về baseline.';
GO
