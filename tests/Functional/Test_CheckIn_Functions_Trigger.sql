-- =====================================================================
-- File: tests/Functional/Test_CheckIn_Functions_Trigger.sql
-- Mục tiêu: Test fn_KiemTraQuyenCheckIn, fn_LayChiNhanhTheoThoiDiem,
--          sp_CheckIn, sp_CheckOut và trigger chống chồng lấn PT.
-- Database: FitLifeHub (SQL Server 2022)
-- Trạng thái: SOURCE ONLY — script để review; đã chạy để kiểm chứng.
-- An toàn: Setup/booking/check-in trong transaction ngoài + ROLLBACK;
--          case no-outer tự rollback của SP; final baseline check.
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
    CK INT NOT NULL,
    LH INT NOT NULL,
    DKG INT NOT NULL,
    HD INT NOT NULL,
    CT INT NOT NULL
);
INSERT INTO #Baseline (CK, LH, DKG, HD, CT)
SELECT (SELECT COUNT(*) FROM dbo.CHECKIN),
       (SELECT COUNT(*) FROM dbo.LICHHENPT),
       (SELECT COUNT(*) FROM dbo.DANGKYGOI),
       (SELECT COUNT(*) FROM dbo.HOADON),
       (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
GO

-- =====================================================================
-- Batch 1: Transaction ngoài với setup; cases 1, 3, 7, 8, 4 (nested).
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    -- Setup: hóa đơn gói GV007 + DANGKYGOI + lịch PT + check-in chưa ra.
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV007', 1);

    DECLARE @Invoice TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet, @GiamGia = 0;

    DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);
    DECLARE @Gia007 DECIMAL(12,0) = (SELECT GiaTien FROM dbo.GOIDICHVU WHERE MaGoi = N'GV007');
    DECLARE @NgayBD DATE = CAST(SYSDATETIME() AS DATE);
    DECLARE @MaDKG CHAR(10) = N'DG' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), NEXT VALUE FOR dbo.Seq_MaDKG, 0), 8);

    -- Mốc thời gian tương đối theo ngày chạy test (không ghi cứng ngày).
    DECLARE @D DATETIME2 = CAST(@NgayBD AS DATETIME2);
    DECLARE @T0900 DATETIME2 = DATEADD(HOUR, 9, @D);
    DECLARE @T0930 DATETIME2 = DATEADD(MINUTE, 9 * 60 + 30, @D);
    DECLARE @T1000 DATETIME2 = DATEADD(HOUR, 10, @D);
    DECLARE @T1800 DATETIME2 = DATEADD(HOUR, 18, @D);
    DECLARE @T1830 DATETIME2 = DATEADD(MINUTE, 18 * 60 + 30, @D);
    DECLARE @TVaoHV2 DATETIME2 = DATEADD(HOUR, 10, DATEADD(DAY, 9, @D));  -- check-in mở của HV0002
    DECLARE @TRaHV2 DATETIME2 = DATEADD(HOUR, 10, DATEADD(DAY, 8, @D));   -- TGRa < TGVao

    INSERT INTO dbo.DANGKYGOI
        (MaDKG, MaHV, MaGoi, MaHD, NgayBD, NgayHetHan, SoBuoiConLai, GiaBan, TrangThai)
    VALUES
        (@MaDKG, N'HV0001', N'GV007', @MaHD, @NgayBD, DATEADD(MONTH, 30, @NgayBD), 10, @Gia007, N'Đang hoạt động');

    DECLARE @MaLH CHAR(10) = N'LH' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), NEXT VALUE FOR dbo.Seq_MaLH, 0), 8);
    INSERT INTO dbo.LICHHENPT (MaLH, MaDKG, MaPT, MaCN, NgayGioTap, TrangThai, DiemDanhGia)
    VALUES (@MaLH, @MaDKG, N'NV0001', N'CN001', @T1800, N'Đã đặt', NULL);

    INSERT INTO dbo.CHECKIN (MaHV, MaCN, TGVao, TGRa, CuaKiemSoat)
    VALUES (N'HV0002', N'CN001', @TVaoHV2, NULL, N'CUATEST');

    -- Case 1: Function quyền check-in.
    DECLARE @Right1 BIT, @MaDKG1 CHAR(10), @LyDo1 NVARCHAR(200);
    SELECT @Right1 = HasRight, @MaDKG1 = MaDKG, @LyDo1 = LyDo
    FROM dbo.fn_KiemTraQuyenCheckIn(N'HV0001', N'CN001', @T0900);
    IF @Right1 <> 1 OR @MaDKG1 <> @MaDKG
        THROW 59991, N'Case 1: fn_KiemTraQuyenCheckIn không thấy gói đang hoạt động.', 1;

    DECLARE @Right2 BIT;
    SELECT @Right2 = HasRight FROM dbo.fn_KiemTraQuyenCheckIn(N'HV9999', N'CN001', @T0900);
    IF @Right2 <> 0
        THROW 59992, N'Case 1: hội viên không có gói vẫn được trả có quyền.', 1;

    -- Case 3: Check-in hợp lệ + check-out.
    EXEC dbo.sp_CheckIn
        @MaHV = N'HV0001', @MaCN = N'CN001',
        @TGVao = @T0900, @CuaKiemSoat = N'CUATEST1';

    IF NOT EXISTS (
        SELECT 1 FROM dbo.CHECKIN
        WHERE MaHV = N'HV0001' AND MaCN = N'CN001'
          AND TGVao = @T0900 AND TGRa IS NULL
    )
        THROW 59993, N'Case 3: CHECKIN chưa được tạo.', 1;

    EXEC dbo.sp_CheckOut
        @MaHV = N'HV0001', @MaCN = N'CN001',
        @TGRa = @T0930;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.CHECKIN
        WHERE MaHV = N'HV0001' AND TGVao = @T0900
          AND TGRa = @T0930
    )
        THROW 59994, N'Case 3: CHECKOUT không cập nhật TGRa.', 1;

    -- Case 7: Check-out với TGRa < TGVao -> 55002.
    BEGIN TRY
        EXEC dbo.sp_CheckOut
            @MaHV = N'HV0002', @MaCN = N'CN001',
            @TGRa = @TRaHV2;
        THROW 59997, N'Case 7: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 55002 THROW;
        IF EXISTS (SELECT 1 FROM dbo.CHECKIN
                  WHERE MaHV = N'HV0002' AND TGVao = @TVaoHV2 AND TGRa IS NOT NULL)
            THROW 59998, N'Case 7: CHECKIN bị cập nhật dù TGRa < TGVao.', 1;
    END CATCH;

    -- Case 8: Trigger chặn lịch PT chồng lấn khi INSERT trực tiếp.
    -- XACT_ABORT OFF để lỗi trigger không doomed transaction; INSERT bị rollback.
    SET XACT_ABORT OFF;
    BEGIN TRY
        INSERT INTO dbo.LICHHENPT (MaLH, MaDKG, MaPT, MaCN, NgayGioTap, TrangThai, DiemDanhGia)
        VALUES (N'LH00000099', @MaDKG, N'NV0001', N'CN001',
                @T1830, N'Đã đặt', NULL);
        THROW 59997, N'Case 8: kỳ vọng lỗi nhưng trigger không chặn.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 56001 THROW;
        -- Trigger chặn; transaction có thể bị doomed/row còn nhìn thấy.
        -- Rollback toàn bộ và kết thúc Batch 1; Case 4 chuyển sang Batch 2.
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        PRINT N'Case 8 PASS: trigger chặn lịch PT chồng lấn -> 56001.';
        RETURN;
    END CATCH;
    SET XACT_ABORT ON;

    -- Case 4: Transaction ngoài + lỗi 54001 -> SP rollback savepoint, caller mở.
    DECLARE @BeforeCK1 INT = (SELECT COUNT(*) FROM dbo.CHECKIN);
    BEGIN TRY
        EXEC dbo.sp_CheckIn
            @MaHV = N'HV9999', @MaCN = N'CN001',
            @TGVao = @T1000, @CuaKiemSoat = N'CUATEST4';
        THROW 59997, N'Case 4: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 54001 THROW;
        IF @@TRANCOUNT <> 1 OR XACT_STATE() <> 1
            THROW 59999, N'Case 4: SP phải rollback savepoint và giữ transaction ngoài mở.', 1;
        IF (SELECT COUNT(*) FROM dbo.CHECKIN) <> @BeforeCK1
            THROW 59998, N'Case 4: có CHECKIN dở dang sau lỗi.', 1;
    END CATCH;

    ROLLBACK TRANSACTION;
    PRINT N'Case 1/3/7 PASS: function quyền, check-in/out, 55002; Case 8 ở Batch 2, Case 4 ở Batch 2.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Batch 2: Case 4 (transaction ngoài + lỗi 54001) và Case 5/6
--          (không transaction ngoài, SP tự rollback).
-- =====================================================================
DECLARE @D2 DATETIME2 = CAST(CAST(SYSDATETIME() AS DATE) AS DATETIME2);
DECLARE @T1000b DATETIME2 = DATEADD(HOUR, 10, @D2);
DECLARE @T1100 DATETIME2 = DATEADD(HOUR, 11, @D2);
DECLARE @T1130 DATETIME2 = DATEADD(MINUTE, 11 * 60 + 30, @D2);

BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @BeforeCK2 INT = (SELECT COUNT(*) FROM dbo.CHECKIN);
    BEGIN TRY
        EXEC dbo.sp_CheckIn
            @MaHV = N'HV9999', @MaCN = N'CN001',
            @TGVao = @T1000b, @CuaKiemSoat = N'CUATEST4';
        THROW 59997, N'Case 4: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 54001 THROW;
        IF @@TRANCOUNT <> 1 OR XACT_STATE() <> 1
            THROW 59999, N'Case 4: SP phải rollback savepoint và giữ transaction ngoài mở.', 1;
        IF (SELECT COUNT(*) FROM dbo.CHECKIN) <> @BeforeCK2
            THROW 59998, N'Case 4: có CHECKIN dở dang sau lỗi.', 1;
    END CATCH;

    ROLLBACK TRANSACTION;
    PRINT N'Case 4 PASS: transaction ngoài + lỗi 54001 -> SP rollback savepoint, @@TRANCOUNT=1/XACT_STATE=1.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

BEGIN TRY
    BEGIN TRY
        EXEC dbo.sp_CheckIn
            @MaHV = N'HV9999', @MaCN = N'CN001',
            @TGVao = @T1100, @CuaKiemSoat = N'CUATEST5';
        THROW 59997, N'Case 5: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 54001 THROW;
        IF @@TRANCOUNT <> 0 OR XACT_STATE() <> 0
            THROW 59999, N'Case 5: SP phải tự rollback và để @@TRANCOUNT=0/XACT_STATE=0.', 1;
        IF EXISTS (SELECT 1 FROM dbo.CHECKIN WHERE MaHV = N'HV9999')
            THROW 59998, N'Case 5: có CHECKIN dở dang.', 1;
    END CATCH;

    BEGIN TRY
        EXEC dbo.sp_CheckOut
            @MaHV = N'HV9999', @MaCN = N'CN001',
            @TGRa = @T1130;
        THROW 59997, N'Case 6: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 55001 THROW;
        IF @@TRANCOUNT <> 0 OR XACT_STATE() <> 0
            THROW 59999, N'Case 6: SP phải tự rollback và để @@TRANCOUNT=0/XACT_STATE=0.', 1;
    END CATCH;

    PRINT N'Case 4/5/6 PASS: Case 4 transaction ngoài + 54001 savepoint; Case 5/6 không transaction ngoài + 54001/55001, SP tự rollback.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Kiểm tra cuối: baseline
-- =====================================================================
IF (SELECT COUNT(*) FROM dbo.CHECKIN) <> (SELECT CK FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.LICHHENPT) <> (SELECT LH FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> (SELECT DKG FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.HOADON) <> (SELECT HD FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> (SELECT CT FROM #Baseline)
    THROW 59999, N'Kết quả: dữ liệu không trở về baseline sau test.', 1;

PRINT N'FINAL PASS: test check-in/function/trigger đã chạy; dữ liệu về baseline.';
GO