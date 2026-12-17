-- =====================================================================
-- File: tests/Performance/LoadTest_10k_CheckIn.sql
-- Mục tiêu: Load test 10.000 check-in đồng thời (giờ cao điểm simulation)
-- Test Case: TC-LOAD-01
-- Target: Avg latency < 50ms, 99th percentile < 100ms, 0 deadlock
-- =====================================================================
-- Yêu cầu: Cần fixture HV có DKG hoạt động tại nhiều CN
-- Chạy: Sử dụng sqlcmd với multiple connections hoặc tool load test
-- =====================================================================

USE FitLifeHub;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- =====================================================================
-- SETUP: Tạo fixture data cho load test (chạy 1 lần)
-- =====================================================================
/*
-- Tạo 100 HV có DKG hoạt động tại 12 CN
-- Chạy script này 1 lần trước load test

-- 1. Tạo HV test (HV_LOAD_001..HV_LOAD_100)
DECLARE @i INT = 1;
WHILE @i <= 100
BEGIN
    INSERT INTO dbo.HOIVIEN (MaHV, HoTen, SoDT, Email, CCCD, GioiTinh, NgaySinh, NgayDangKy, TrangThai, MaThe, HangTV, DiemLoyalty, ChiTieuNam)
    VALUES (
        N'HV_LOAD_' + RIGHT('000' + CAST(@i AS VARCHAR), 3),
        N'HV Load Test ' + CAST(@i AS VARCHAR),
        N'099' + RIGHT('0000000' + CAST(@i AS VARCHAR), 7),
        N'hvload' + CAST(@i AS VARCHAR) + N'@test.com',
        N'009' + RIGHT('000000000' + CAST(@i AS VARCHAR), 9),
        N'Nam',
        DATEADD(YEAR, -25, GETDATE()),
        CAST(SYSDATETIME() AS DATE),
        N'Đang hoạt động',
        N'MT_LOAD_' + RIGHT('000000000' + CAST(@i AS VARCHAR), 3),
        N'Silver',
        0, 0
    );
    SET @i += 1;
END

-- 2. Tạo DKG Gym (GV001) cho 100 HV tại 12 CN (round-robin)
DECLARE @hv_idx INT = 1, @cn_idx INT = 1;
WHILE @hv_idx <= 100
BEGIN
    DECLARE @MaHV CHAR(10) = N'HV_LOAD_' + RIGHT('000' + CAST(@hv_idx AS VARCHAR), 3);
    DECLARE @MaCN CHAR(5) = N'CN' + RIGHT('00' + CAST(@cn_idx AS VARCHAR), 3);
    
    -- Tạo HD Gym
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV001', 1);
    
    DECLARE @Invoice TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
    INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
        @MaHV = @MaHV, @MaNV = N'NV0001', @MaCN = @MaCN,
        @ChiTiet = @ChiTiet, @GiamGia = 0;
    
    DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);
    EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt', @SoTienNhan = NULL;
    
    SET @hv_idx += 1;
    SET @cn_idx = CASE WHEN @cn_idx = 12 THEN 1 ELSE @cn_idx + 1 END;
END
*/
GO

-- =====================================================================
-- LOAD TEST QUERY (Chạy bằng tool load test với 100 connections đồng thời)
-- Mỗi connection chạy loop 100 lần = 10,000 check-in total
-- =====================================================================
/*
-- Mỗi connection chạy script này (tham số hóa @MaHV, @MaCN)
DECLARE @MaHV CHAR(10) = N'HV_LOAD_001'; -- Thay đổi per connection
DECLARE @MaCN CHAR(5) = N'CN001';        -- Thay đổi per connection

DECLARE @iter INT = 0;
WHILE @iter < 100
BEGIN
    DECLARE @start DATETIME2 = SYSDATETIME();
    
    BEGIN TRY
        DECLARE @KQ TABLE (MaCheckIn BIGINT, HasRight BIT, MaDKG CHAR(10), MaGoi CHAR(10), LyDo NVARCHAR(100));
        INSERT INTO @KQ
        EXEC dbo.sp_CheckIn
            @MaHV = @MaHV,
            @MaCN = @MaCN,
            @TGVao = SYSDATETIME(),
            @CuaKiemSoat = N'QR_LOAD';
        
        DECLARE @elapsed_ms INT = DATEDIFF(MILLISECOND, @start, SYSDATETIME());
        -- Log: @iter, @elapsed_ms, SUCCESS
    END TRY
    BEGIN CATCH
        DECLARE @elapsed_ms INT = DATEDIFF(MILLISECOND, @start, SYSDATETIME());
        -- Log: @iter, @elapsed_ms, ERROR: ERROR_MESSAGE()
    END CATCH
    
    SET @iter += 1;
    -- WAITFOR DELAY '00:00:00.010'; -- 10ms delay giữa các request
END
*/
GO

-- =====================================================================
-- VERIFICATION QUERIES (Chạy sau load test)
-- =====================================================================
/*
-- 1. Tổng số check-in tạo ra
SELECT COUNT(*) FROM dbo.CHECKIN WHERE MaHV LIKE N'HV_LOAD_%';
-- Expected: 10,000

-- 2. Thống kê latency (cần log table từ load test tool)
-- Avg latency, 99th percentile

-- 3. Kiểm tra deadlock
-- SELECT * FROM sys.dm_os_waiting_tasks WHERE wait_type LIKE '%LOCK%';

-- 4. Kiểm tra không có check-in trùng (RB32)
SELECT MaHV, MaCN, COUNT(*) AS OpenCheckIns
FROM dbo.CHECKIN
WHERE MaHV LIKE N'HV_LOAD_%' AND TGRa IS NULL
GROUP BY MaHV, MaCN
HAVING COUNT(*) > 1;
-- Expected: 0 rows

-- 5. Partition elimination check
-- Execution plan của query lịch sử check-in có dùng partition elimination không?
*/
GO

-- =====================================================================
-- CLEANUP (Chạy sau load test)
-- =====================================================================
/*
DELETE FROM dbo.CHECKIN WHERE MaHV LIKE N'HV_LOAD_%';
DELETE FROM dbo.DANGKYGOI WHERE MaHV LIKE N'HV_LOAD_%';
DELETE FROM dbo.CHITIETBANHANG WHERE MaHD IN (SELECT MaHD FROM dbo.HOADON WHERE MaHV LIKE N'HV_LOAD_%');
DELETE FROM dbo.HOADON WHERE MaHV LIKE N'HV_LOAD_%';
DELETE FROM dbo.HOIVIEN WHERE MaHV LIKE N'HV_LOAD_%';
*/
GO