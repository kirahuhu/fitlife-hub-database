-- =====================================================================
-- File: Scenario_08_CheckIn_CheckOut.sql
-- Scenario ID: UC-08
-- Business Process: Q8 – Check-in / Check-out
-- Actor: Hội viên, Thiết bị cổng (QR/RFID), Hệ thống tự động
-- Mục đích: Xác thực quyền, ghi log ra/vào, check-out
-- =====================================================================
-- Required Tables:
--   HOIVIEN, DANGKYGOI, GOIDICHVU, CHINHANH, CHINHANH_TIENICH, CHECKIN
-- Relevant SP: sp_CheckIn, sp_CheckOut
-- Relevant Function: fn_KiemTraQuyenCheckIn
-- Relevant Indexes: CI_CHECKIN_TGVao (partitioned), IX_CHECKIN_CNVao, IX_CHECKIN_ChuaRa (filtered), UK_HOIVIEN_MaThe, UK_HOIVIEN_SoDT
-- Target: < 50ms tại giờ cao điểm
-- =====================================================================

USE FitLifeHub;
GO

-- =====================================================================
-- 8.1 Kiểm tra quyền Check-in (Function)
-- Input: @MaHV, @MaCN, @ThoiDiem
-- Output: HasRight, MaDKG, MaGoi, LyDo
-- =====================================================================
DECLARE @MaHV_CheckIn CHAR(10) = N'HV0001';
DECLARE @MaCN_CheckIn CHAR(5) = N'CN001';
DECLARE @ThoiDiem_CheckIn DATETIME2 = SYSDATETIME();

SELECT * FROM dbo.fn_KiemTraQuyenCheckIn(@MaHV_CheckIn, @MaCN_CheckIn, @ThoiDiem_CheckIn);
GO

-- =====================================================================
-- 8.2 Check-in thành công (Happy Path)
-- Input: @MaHV, @MaCN, @TGVao, @CuaKiemSoat
-- Output: MaCheckIn (BIGINT IDENTITY)
-- =====================================================================
DECLARE @KQ_8_2 TABLE (MaCheckIn BIGINT, HasRight BIT, MaDKG CHAR(10), MaGoi CHAR(10), LyDo NVARCHAR(100));
INSERT INTO @KQ_8_2
EXEC dbo.sp_CheckIn
    @MaHV = N'HV0001',
    @MaCN = N'CN001',
    @TGVao = SYSDATETIME(),
    @CuaKiemSoat = N'QR001';

SELECT * FROM @KQ_8_2;
GO

-- =====================================================================
-- 8.3 Check-in không có quyền (DKG hết hạn / không hoạt động)
-- Expected: Error 54001
-- =====================================================================
BEGIN TRY
    DECLARE @KQ_8_3 TABLE (MaCheckIn BIGINT, HasRight BIT, MaDKG CHAR(10), MaGoi CHAR(10), LyDo NVARCHAR(100));
    INSERT INTO @KQ_8_3
    EXEC dbo.sp_CheckIn
        @MaHV = N'HV0002',  -- HV0002 là 'Ngưng hoạt động' trong seed
        @MaCN = N'CN001',
        @TGVao = SYSDATETIME(),
        @CuaKiemSoat = N'QR001';
    PRINT N'UNEXPECTED: Should have thrown no-right error';
END TRY
BEGIN CATCH
    PRINT N'Expected Error: ' + ERROR_MESSAGE();
END CATCH
GO

-- =====================================================================
-- 8.4 Check-in trùng (đang có lượt chưa check-out)
-- Expected: Error 54002
-- =====================================================================
BEGIN TRY
    DECLARE @KQ_8_4 TABLE (MaCheckIn BIGINT, HasRight BIT, MaDKG CHAR(10), MaGoi CHAR(10), LyDo NVARCHAR(100));
    INSERT INTO @KQ_8_4
    EXEC dbo.sp_CheckIn
        @MaHV = N'HV0001',  -- Vừa check-in ở 8.2, chưa check-out
        @MaCN = N'CN001',
        @TGVao = SYSDATETIME(),
        @CuaKiemSoat = N'QR001';
    PRINT N'UNEXPECTED: Should have thrown duplicate check-in error';
END TRY
BEGIN CATCH
    PRINT N'Expected Error: ' + ERROR_MESSAGE();
END CATCH
GO

-- =====================================================================
-- 8.5 Check-out thành công
-- Input: MaCheckIn (từ 8.2), TGRa
-- =====================================================================
DECLARE @MaCheckIn_Out BIGINT;
SELECT TOP 1 @MaCheckIn_Out = MaCheckIn
FROM @KQ_8_2; -- Trong thực tế lấy từ kết quả 8.2

-- Giả sử đã có MaCheckIn từ case 8.2
-- DECLARE @MaCheckIn_Out BIGINT = <value từ 8.2>;
-- EXEC dbo.sp_CheckOut @MaCheckIn = @MaCheckIn_Out, @TGRa = SYSDATETIME();

-- Demo với MaCheckIn giả định (cần thay bằng giá trị thực)
-- EXEC dbo.sp_CheckOut @MaCheckIn = 1, @TGRa = SYSDATETIME();
GO

-- =====================================================================
-- 8.6 Check-out lỗi: MaCheckIn không tồn tại / đã check-out / TGRa < TGVao
-- Expected: Error 55001/55002/55003
-- =====================================================================
-- Test các case negative (pattern tương tự)
GO

-- =====================================================================
-- 8.7 Tra cứu lịch sử check-in của HV (Partition Elimination)
-- Input: @MaHV, @TuNgay, @DenNgay
-- Output: Log ra/và có partition elimination trên TGVao
-- =====================================================================
DECLARE @MaHV_History CHAR(10) = N'HV0001';
DECLARE @TuNgay_Hist DATE = '2026-12-01';
DECLARE @DenNgay_Hist DATE = '2026-12-31';

SELECT
    c.MaCheckIn,
    c.MaHV,
    c.MaCN,
    cn.TenCN,
    c.TGVao,
    c.TGRa,
    c.CuaKiemSoat,
    CASE WHEN c.TGRa IS NULL THEN N'Đang trong phòng' ELSE N'Đã ra' END AS TrangThai,
    DATEDIFF(MINUTE, c.TGVao, ISNULL(c.TGRa, SYSDATETIME())) AS ThoiGianTaiPhong_Phut
FROM dbo.CHECKIN c
JOIN dbo.CHINHANH cn ON cn.MaCN = c.MaCN
WHERE c.MaHV = @MaHV_History
  AND c.TGVao >= @TuNgay_Hist
  AND c.TGVao < DATEADD(DAY, 1, @DenNgay_Hist)
ORDER BY c.TGVao DESC;
GO

-- =====================================================================
-- 8.8 Thống kê check-in theo CN/ngày/giờ (dùng view)
-- Output: SoLanVao, SoLanDangTrongPhong theo CN/ngày/giờ
-- =====================================================================
SELECT * FROM dbo.vw_Checkin_Stats
WHERE Ngay = CAST(SYSDATETIME() AS DATE)
ORDER BY MaCN, Gio;
GO

-- =====================================================================
-- 8.9 Tra cứu HV đang trong phòng (chưa check-out) - Filtered Index
-- Input: @MaCN
-- Output: HV đang ở trong phòng
-- =====================================================================
DECLARE @MaCN_Current CHAR(5) = N'CN001';

SELECT
    c.MaCheckIn,
    c.MaHV,
    hv.HoTen,
    c.TGVao,
    c.CuaKiemSoat,
    DATEDIFF(MINUTE, c.TGVao, SYSDATETIME()) AS DangTaiPhong_Phut
FROM dbo.CHECKIN c
JOIN dbo.HOIVIEN hv ON hv.MaHV = c.MaHV
WHERE c.MaCN = @MaCN_Current
  AND c.TGRa IS NULL
ORDER BY c.TGVao;
GO

-- =====================================================================
-- Validation Instructions:
-- 1. Chạy từng block riêng biệt
-- 2. Verify RB32: Check-in < 50ms (UK_HOIVIEN_MaThe/SODT seek, fn_KiemTraQuyenCheckIn inline TVF)
-- 3. Verify RB33: HV/CN tồn tại, DKG hoạt động, CN cung cấp dịch vụ
-- 4. Verify RB34: TGRa >= TGVao (CK_CHECKIN_TGRa), sp_CheckOut validates
-- 5. Verify RB35: Log bất biến (pending trigger trg_CHECKIN_KhongSuaLog)
-- 6. Partition Elimination: Query 8.7 trên CHECKIN partitioned chỉ scan 1 partition tháng
-- 7. IX_CHECKIN_ChuaRa (filtered TGRa IS NULL) supports 8.9
-- 8. IX_CHECKIN_CNVao supports 8.7, 8.9
-- 9. CI_CHECKIN_TGVao (partitioned clustered) stores data by TGVao
-- 10. UK_HOIVIEN_MaThe, UK_HOIVIEN_SoDT support check-in lookup < 50ms
-- =====================================================================