-- =====================================================================
-- File: tests/Concurrency/Test_CheckIn_Concurrency.sql
-- Mục tiêu: Test concurrency - 2 session cùng check-in cùng HV+CN
-- Test Case: TC-CONC-04
-- Expected: Session A SUCCESS, Session B Error 54002 (Đang có lượt chưa ra)
-- =====================================================================
-- Fixture: HV0001 có DKG hoạt động tại CN001
-- =====================================================================

USE FitLifeHub;
GO

-- =====================================================================
-- SETUP (Chạy 1 lần trước test)
-- =====================================================================
/*
-- Đảm bảo HV0001 có DKG hoạt động tại CN001
-- Seed data đã có HV0001 (trạng thái 'Ngưng hoạt động' - cần sửa hoặc dùng HV khác)
-- Kiểm tra:
SELECT MaHV, TrangThai FROM dbo.HOIVIEN WHERE MaHV = N'HV0001';
-- HV0001 là 'Ngưng hoạt động' trong seed -> cần dùng HV khác hoặc fix

-- Tạo DKG cho HV0003 (Đang hoạt động) tại CN001
-- Giả sử HV0003 có DKG GV001 (Gym) hoạt động
SELECT MaDKG FROM dbo.DANGKYGOI
WHERE MaHV = N'HV0003'
  AND TrangThai = N'Đang hoạt động'
  AND NgayHetHan > CAST(SYSDATETIME() AS DATE);
*/
GO

-- =====================================================================
-- SESSION A (Chạy trước)
-- =====================================================================
/*
SET NOCOUNT ON;
USE FitLifeHub;
GO

DECLARE @MaHV CHAR(10) = N'HV0003'; -- HV có DKG hoạt động
DECLARE @MaCN CHAR(5) = N'CN001';

PRINT N'[Session A] Starting at ' + CONVERT(NVARCHAR, SYSDATETIME(), 121);

DECLARE @KQ TABLE (MaCheckIn BIGINT, HasRight BIT, MaDKG CHAR(10), MaGoi CHAR(10), LyDo NVARCHAR(100));
INSERT INTO @KQ
EXEC dbo.sp_CheckIn
    @MaHV = @MaHV,
    @MaCN = @MaCN,
    @TGVao = SYSDATETIME(),
    @CuaKiemSoat = N'QR001';

SELECT * FROM @KQ;
PRINT N'[Session A] Completed at ' + CONVERT(NVARCHAR, SYSDATETIME(), 121);
*/
GO

-- =====================================================================
-- SESSION B (Chạy sau Session A ~1ms)
-- =====================================================================
/*
SET NOCOUNT ON;
USE FitLifeHub;
GO

DECLARE @MaHV CHAR(10) = N'HV0003';
DECLARE @MaCN CHAR(5) = N'CN001';

WAITFOR DELAY '00:00:00.001';

PRINT N'[Session B] Starting at ' + CONVERT(NVARCHAR, SYSDATETIME(), 121);

BEGIN TRY
    DECLARE @KQ TABLE (MaCheckIn BIGINT, HasRight BIT, MaDKG CHAR(10), MaGoi CHAR(10), LyDo NVARCHAR(100));
    INSERT INTO @KQ
    EXEC dbo.sp_CheckIn
        @MaHV = @MaHV,
        @MaCN = @MaCN,
        @TGVao = SYSDATETIME(),
        @CuaKiemSoat = N'QR001';

    SELECT * FROM @KQ;
    PRINT N'[Session B] UNEXPECTED SUCCESS';
END TRY
BEGIN CATCH
    PRINT N'[Session B] Expected Error: ' + ERROR_MESSAGE();
END CATCH

PRINT N'[Session B] Completed at ' + CONVERT(NVARCHAR, SYSDATETIME(), 121);
*/
GO

-- =====================================================================
-- VERIFICATION
-- =====================================================================
/*
-- Chỉ 1 lượt check-in chưa ra
SELECT COUNT(*) FROM dbo.CHECKIN
WHERE MaHV = @MaHV AND MaCN = @MaCN AND TGRa IS NULL;
-- Expected: 1

-- Kiểm tra trigger trg_CHECKIN_KhongSuaLog (nếu deploy)
-- UPDATE dbo.CHECKIN SET MaHV = N'HV0004' WHERE MaCheckIn = ... -> Should throw 59002
*/
GO

-- =====================================================================
-- CLEANUP
-- =====================================================================
/*
DELETE FROM dbo.CHECKIN WHERE MaHV = @MaHV AND MaCN = @MaCN;
*/
GO