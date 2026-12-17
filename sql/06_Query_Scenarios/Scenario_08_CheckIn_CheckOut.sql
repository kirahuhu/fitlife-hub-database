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
-- Relevant Function: fn_KiemTraQuyenCheckIn(@MaHV, @MaCN, @ThoiDiem)
-- Relevant Indexes: CI_CHECKIN_TGVao (partitioned), IX_CHECKIN_CNVao, IX_CHECKIN_ChuaRa (filtered), UK_HOIVIEN_MaThe, UK_HOIVIEN_SoDT
-- Target: < 50ms tại giờ cao điểm
-- ---------------------------------------------------------------------
-- Cập nhật 2026-12-17: script tự chạy được từ đầu đến cuối.
--   * Dùng HV0003 (HV0001 trong seed là 'Ngưng hoạt động'); nếu HV0003 chưa
--     có gói dùng được tại CN001 thì 8.0 tự lập + thanh toán HĐ gói Gym GV001.
--   * Không truyền SYSDATETIME() trực tiếp vào tham số SP (T-SQL không cho);
--     gán vào biến trước.
--   * sp_CheckOut nhận (@MaHV, @MaCN, @TGRa) và tự tìm lượt chưa check-out.
-- Ghi chú: script GHI DỮ LIỆU THẬT (CHECKIN, có thể cả hóa đơn/gói).
-- =====================================================================

USE FitLifeHub;
GO
SET NOCOUNT ON;

-- =====================================================================
-- 8.0 Chuẩn bị: HV0003 có gói dùng được tại CN001, không có lượt đang mở
-- =====================================================================
DECLARE @Now DATETIME2 = SYSDATETIME();

IF NOT EXISTS (SELECT 1 FROM dbo.fn_KiemTraQuyenCheckIn(N'HV0003', N'CN001', @Now) WHERE HasRight = 1)
BEGIN
    PRINT N'HV0003 chưa có gói dùng được tại CN001 -> lập + thanh toán HĐ GV001';
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV001', 1);
    DECLARE @HD TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
    INSERT INTO @HD EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0003', @MaNV = N'NV0001', @MaCN = N'CN001', @ChiTiet = @ChiTiet, @GiamGia = 0;
    DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @HD);
    DECLARE @TT TABLE (MaHD CHAR(10), TrangThai NVARCHAR(20), TongTien DECIMAL(15,0), SoDiem INT, SoGoi INT, SoStock INT);
    INSERT INTO @TT EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt';
END

-- Nếu chạy lại script khi HV0003 còn lượt chưa ra -> đóng lượt cũ trước
IF EXISTS (SELECT 1 FROM dbo.CHECKIN WHERE MaHV = N'HV0003' AND TGRa IS NULL)
BEGIN
    DECLARE @CO TABLE (MaCheckIn BIGINT, MaHV CHAR(10), TGVao DATETIME2, TGRa DATETIME2, SoDong INT);
    INSERT INTO @CO EXEC dbo.sp_CheckOut @MaHV = N'HV0003', @MaCN = NULL, @TGRa = @Now;
    PRINT N'Đã đóng lượt check-in cũ của HV0003';
END
GO

-- =====================================================================
-- 8.1 Kiểm tra quyền Check-in (Function)
-- Input: @MaHV, @MaCN, @ThoiDiem
-- Output: HasRight, MaDKG, MaGoi, LyDo
-- =====================================================================
DECLARE @ThoiDiem_CheckIn DATETIME2 = SYSDATETIME();

SELECT N'HV0003 @ CN001' AS TruongHop, * FROM dbo.fn_KiemTraQuyenCheckIn(N'HV0003', N'CN001', @ThoiDiem_CheckIn)
UNION ALL
SELECT N'HV0002 @ CN001', * FROM dbo.fn_KiemTraQuyenCheckIn(N'HV0002', N'CN001', @ThoiDiem_CheckIn);
GO

-- =====================================================================
-- 8.2 Check-in thành công (Happy Path)
-- Input: @MaHV, @MaCN, @TGVao, @CuaKiemSoat
-- Output: MaCheckIn (BIGINT IDENTITY)
-- =====================================================================
IF OBJECT_ID('tempdb..#KQ_8_2') IS NOT NULL DROP TABLE #KQ_8_2;
CREATE TABLE #KQ_8_2 (MaCheckIn BIGINT, MaHV CHAR(10), MaCN CHAR(5), TGVao DATETIME2, TGRa DATETIME2, CuaKiemSoat VARCHAR(10));

DECLARE @TGVao DATETIME2 = SYSDATETIME();
INSERT INTO #KQ_8_2
EXEC dbo.sp_CheckIn
    @MaHV = N'HV0003',
    @MaCN = N'CN001',
    @TGVao = @TGVao,
    @CuaKiemSoat = 'QR001';

SELECT * FROM #KQ_8_2;
GO

-- =====================================================================
-- 8.3 Check-in không có quyền (không có gói đang hoạt động)
-- Expected: Error 54001
-- =====================================================================
DECLARE @TGVao DATETIME2 = SYSDATETIME();
BEGIN TRY
    EXEC dbo.sp_CheckIn
        @MaHV = N'HV0002',  -- HV0002 'Ngưng hoạt động', không có gói
        @MaCN = N'CN001',
        @TGVao = @TGVao,
        @CuaKiemSoat = 'QR001';
    PRINT N'UNEXPECTED: 8.3 phải báo lỗi không có quyền';
END TRY
BEGIN CATCH
    PRINT CONCAT(N'Expected Error 8.3 (', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH
GO

-- =====================================================================
-- 8.4 Check-in trùng (đang có lượt chưa check-out)
-- Expected: Error 54002
-- =====================================================================
DECLARE @TGVao DATETIME2 = SYSDATETIME();
BEGIN TRY
    EXEC dbo.sp_CheckIn
        @MaHV = N'HV0003',  -- Vừa check-in ở 8.2, chưa check-out
        @MaCN = N'CN001',
        @TGVao = @TGVao,
        @CuaKiemSoat = 'QR001';
    PRINT N'UNEXPECTED: 8.4 phải báo lỗi check-in trùng';
END TRY
BEGIN CATCH
    PRINT CONCAT(N'Expected Error 8.4 (', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH
GO

-- =====================================================================
-- 8.5 Check-out thành công (lượt của 8.2)
-- Input: @MaHV, @MaCN, @TGRa
-- =====================================================================
DECLARE @TGRa DATETIME2 = SYSDATETIME();
EXEC dbo.sp_CheckOut @MaHV = N'HV0003', @MaCN = N'CN001', @TGRa = @TGRa;

SELECT c.MaCheckIn, c.MaHV, c.MaCN, c.TGVao, c.TGRa
FROM dbo.CHECKIN c JOIN #KQ_8_2 k ON k.MaCheckIn = c.MaCheckIn;
GO

-- =====================================================================
-- 8.6 Check-out lỗi
--   a) Không còn lượt chưa check-out      -> 55001
--   b) TGRa < TGVao (CK_CHECKIN_TGRa/RB34) -> 55002
-- =====================================================================
DECLARE @T DATETIME2 = SYSDATETIME();
BEGIN TRY
    EXEC dbo.sp_CheckOut @MaHV = N'HV0003', @MaCN = N'CN001', @TGRa = @T;
    PRINT N'UNEXPECTED: 8.6a';
END TRY
BEGIN CATCH
    PRINT CONCAT(N'Expected Error 8.6a (', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH

-- b) mở lượt mới, thử check-out với giờ ra sớm hơn giờ vào, rồi check-out đúng
DECLARE @CI TABLE (MaCheckIn BIGINT, MaHV CHAR(10), MaCN CHAR(5), TGVao DATETIME2, TGRa DATETIME2, CuaKiemSoat VARCHAR(10));
SET @T = SYSDATETIME();
INSERT INTO @CI EXEC dbo.sp_CheckIn @MaHV = N'HV0003', @MaCN = N'CN001', @TGVao = @T, @CuaKiemSoat = 'QR002';

DECLARE @TGRaSai DATETIME2 = DATEADD(MINUTE, -10, @T);
BEGIN TRY
    EXEC dbo.sp_CheckOut @MaHV = N'HV0003', @MaCN = N'CN001', @TGRa = @TGRaSai;
    PRINT N'UNEXPECTED: 8.6b';
END TRY
BEGIN CATCH
    PRINT CONCAT(N'Expected Error 8.6b (', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH

DECLARE @CO TABLE (MaCheckIn BIGINT, MaHV CHAR(10), TGVao DATETIME2, TGRa DATETIME2, SoDong INT);
SET @T = SYSDATETIME();
INSERT INTO @CO EXEC dbo.sp_CheckOut @MaHV = N'HV0003', @MaCN = N'CN001', @TGRa = @T;
GO

-- =====================================================================
-- 8.7 Tra cứu lịch sử check-in của HV (Partition Elimination)
-- Input: @MaHV, tháng hiện tại
-- Output: Log ra/vào; plan chỉ đọc partition của tháng hiện tại
-- =====================================================================
DECLARE @MaHV_History CHAR(10) = N'HV0003';
DECLARE @TuNgay_Hist DATE = DATEFROMPARTS(YEAR(SYSDATETIME()), MONTH(SYSDATETIME()), 1);
DECLARE @DenNgay_Hist DATE = EOMONTH(@TuNgay_Hist);

SELECT
    c.MaCheckIn, c.MaHV, c.MaCN, cn.TenCN, c.TGVao, c.TGRa, c.CuaKiemSoat,
    CASE WHEN c.TGRa IS NULL THEN N'Đang trong phòng' ELSE N'Đã ra' END AS TrangThai,
    DATEDIFF(MINUTE, c.TGVao, ISNULL(c.TGRa, SYSDATETIME())) AS ThoiGianTaiPhong_Phut,
    $PARTITION.PF_CheckIn_ByMonth(c.TGVao) AS PartitionNo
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
-- Output: HV đang ở trong phòng (sau 8.6 phải rỗng với HV0003)
-- =====================================================================
DECLARE @MaCN_Current CHAR(5) = N'CN001';

SELECT
    c.MaCheckIn, c.MaHV, hv.HoTen, c.TGVao, c.CuaKiemSoat,
    DATEDIFF(MINUTE, c.TGVao, SYSDATETIME()) AS DangTaiPhong_Phut
FROM dbo.CHECKIN c
JOIN dbo.HOIVIEN hv ON hv.MaHV = c.MaHV
WHERE c.MaCN = @MaCN_Current
  AND c.TGRa IS NULL
ORDER BY c.TGVao;
GO

-- =====================================================================
-- Validation Instructions:
-- 1. Chạy cả file (F5) hoặc từng block theo thứ tự (8.2 tạo #KQ_8_2)
-- 2. Verify RB32: HV có gói hoạt động (NgayBD <= TGVao <= NgayHetHan) và CN cung
--    cấp tiện ích của gói (fn_KiemTraQuyenCheckIn, 8.1/8.3 -> 54001)
-- 3. Verify RB33: HV/CN tồn tại, lưu đủ HV, CN, TGVao, cửa kiểm soát (8.2)
-- 4. Verify RB34: TGRa >= TGVao (CK_CHECKIN_TGRa), sp_CheckOut validates (8.6b -> 55002)
-- 5. Verify RB35: Log bất biến (trigger tùy chọn trg_CHECKIN_KhongSuaLog)
-- 6. Partition Elimination: Query 8.7 trên CHECKIN partitioned chỉ scan 1 partition tháng
-- 7. IX_CHECKIN_ChuaRa (filtered TGRa IS NULL) supports 8.4, 8.9
-- 8. IX_CHECKIN_CNVao supports 8.7, 8.9
-- 9. CI_CHECKIN_TGVao (partitioned clustered) stores data by TGVao
-- 10. UK_HOIVIEN_MaThe, UK_HOIVIEN_SoDT support check-in lookup < 50ms
-- =====================================================================
