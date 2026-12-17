-- =====================================================================
-- File: Scenario_07_DatLichPT_ChongOverlap.sql
-- Scenario ID: UC-07
-- Business Process: Q7 – Đặt lịch PT
-- Actor: Hội viên, PT, Lễ tân
-- Mục đích: Đặt lịch PT 1-1, kiểm tra overlap, concurrency control
-- =====================================================================
-- Required Tables:
--   DANGKYGOI, GOIDICHVU, GOIPT, HLV, CHINHANH, CONGTAC, LICHHENPT
-- Relevant SP: sp_DatLichPT, fn_LayChiNhanhTheoThoiDiem
-- Relevant Trigger: trg_LICHHENPT_KhongTrungLich
-- Relevant RB: RB23, RB24, RB26, RB27, RB28
-- Relevant Indexes: IX_LICHHENPT_PT (filtered), IX_LICHHENPT_DKG, IX_LICHHENPT_CN
-- Concurrency: sp_getapplock @Resource='PT_'+@MaPT
-- ---------------------------------------------------------------------
-- Cập nhật 2026-12-17: script tự chạy được từ đầu đến cuối.
--   * Dùng HV0003 (HV0001 trong seed là 'Ngưng hoạt động'); nếu HV0003
--     chưa có gói PT 1-1 đang hoạt động thì 7.1 tự lập + thanh toán HĐ GV007.
--   * Ngày tập tính theo ngày hiện tại (ngày gần nhất từ mai trở đi mà
--     NV0001/NV0013 còn trống 18:00), lưu trong bảng tạm #S7.
--   * PT cùng chi nhánh CN001: NV0001, NV0013 (NV0002 công tác CN002 -> 53012).
-- Ghi chú: script GHI DỮ LIỆU THẬT (lịch hẹn, có thể cả hóa đơn/gói).
-- =====================================================================

USE FitLifeHub;
GO
SET NOCOUNT ON;

-- =====================================================================
-- 7.1 Chuẩn bị: DKG PT 1-1 đang hoạt động của HV0003 + chọn khung giờ trống
-- =====================================================================
IF OBJECT_ID('tempdb..#S7') IS NOT NULL DROP TABLE #S7;
CREATE TABLE #S7 (MaDKG CHAR(10), MaDKG_Gym CHAR(10), NgayGioTap DATETIME2);

DECLARE @MaDKG CHAR(10);
SELECT TOP (1) @MaDKG = k.MaDKG
FROM dbo.DANGKYGOI k
JOIN dbo.GOIDICHVU g ON g.MaGoi = k.MaGoi
WHERE k.MaHV = N'HV0003'
  AND g.LoaiGoi = N'PT 1-1'
  AND k.TrangThai = N'Đang hoạt động'
  AND k.SoBuoiConLai > 0
  AND k.NgayBD <= DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE))
  AND k.NgayHetHan > DATEADD(DAY, 7, CAST(SYSDATETIME() AS DATE))
ORDER BY k.NgayBD;

IF @MaDKG IS NULL
BEGIN
    PRINT N'HV0003 chưa có gói PT 1-1 -> lập + thanh toán HĐ GV007';
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV007', 1);
    DECLARE @HD TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
    INSERT INTO @HD EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0003', @MaNV = N'NV0001', @MaCN = N'CN001', @ChiTiet = @ChiTiet, @GiamGia = 0;
    DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @HD);
    DECLARE @TT TABLE (MaHD CHAR(10), TrangThai NVARCHAR(20), TongTien DECIMAL(15,0), SoDiem INT, SoGoi INT, SoStock INT);
    INSERT INTO @TT EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt';
    SELECT @MaDKG = MaDKG FROM dbo.DANGKYGOI WHERE MaHD = @MaHD;
END

-- Ngày gần nhất (từ mai) mà cả NV0001 và NV0013 chưa có lịch 18:00
DECLARE @Ngay DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));
WHILE EXISTS (SELECT 1 FROM dbo.LICHHENPT
              WHERE MaPT IN (N'NV0001', N'NV0013') AND TrangThai <> N'Hủy'
                AND NgayGioTap >= DATEADD(HOUR, 17, CAST(@Ngay AS DATETIME2))
                AND NgayGioTap <  DATEADD(HOUR, 19, CAST(@Ngay AS DATETIME2)))
    SET @Ngay = DATEADD(DAY, 1, @Ngay);

-- Một DKG không phải PT (Gym) của HV0003, dùng cho case 53003
DECLARE @MaDKG_Gym CHAR(10) = (
    SELECT TOP (1) k.MaDKG FROM dbo.DANGKYGOI k JOIN dbo.GOIDICHVU g ON g.MaGoi = k.MaGoi
    WHERE k.MaHV = N'HV0003' AND g.LoaiGoi <> N'PT 1-1' AND k.TrangThai = N'Đang hoạt động');

INSERT INTO #S7 VALUES (@MaDKG, @MaDKG_Gym, DATEADD(HOUR, 18, CAST(@Ngay AS DATETIME2)));

SELECT s.NgayGioTap AS KhungGioDemo, k.MaDKG, k.MaHV, k.MaGoi, k.NgayBD, k.NgayHetHan, k.SoBuoiConLai, k.TrangThai
FROM #S7 s JOIN dbo.DANGKYGOI k ON k.MaDKG = s.MaDKG;
GO

-- =====================================================================
-- 7.2 Đặt lịch PT hợp lệ (Happy Path)
-- Input: MaDKG (PT 1-1), MaPT NV0001 (công tác CN001), 18:00, 60 phút
-- Output: MaLH, TrangThai = 'Đã đặt'
-- =====================================================================
DECLARE @MaDKG CHAR(10), @NgayGioTap DATETIME2;
SELECT @MaDKG = MaDKG, @NgayGioTap = NgayGioTap FROM #S7;

BEGIN TRY
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001',
        @NgayGioTap = @NgayGioTap, @ThoiLuongPhut = 60;
END TRY
BEGIN CATCH
    PRINT CONCAT(N'UNEXPECTED 7.2 (', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH
GO

-- =====================================================================
-- 7.3 Đặt lịch chồng lấn cùng PT (Expected: 53008)
-- Input: cùng NV0001, lệch 30 phút -> overlap với lịch 60 phút ở 7.2
-- =====================================================================
DECLARE @MaDKG CHAR(10), @NgayGioTap DATETIME2;
SELECT @MaDKG = MaDKG, @NgayGioTap = DATEADD(MINUTE, 30, NgayGioTap) FROM #S7;

BEGIN TRY
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001',
        @NgayGioTap = @NgayGioTap, @ThoiLuongPhut = 60;
    PRINT N'UNEXPECTED: 7.3 phải báo lỗi chồng lịch';
END TRY
BEGIN CATCH
    PRINT CONCAT(N'Expected Error 7.3 (', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH
GO

-- =====================================================================
-- 7.4 PT khác cùng chi nhánh, cùng giờ (OK - PT khác nhau)
-- Input: NV0013 (công tác CN001), cùng 18:00
-- =====================================================================
DECLARE @MaDKG CHAR(10), @NgayGioTap DATETIME2;
SELECT @MaDKG = MaDKG, @NgayGioTap = NgayGioTap FROM #S7;

BEGIN TRY
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG, @MaPT = N'NV0013', @MaCN = N'CN001',
        @NgayGioTap = @NgayGioTap, @ThoiLuongPhut = 60;
END TRY
BEGIN CATCH
    PRINT CONCAT(N'UNEXPECTED 7.4 (', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH
GO

-- =====================================================================
-- 7.5 Đặt lịch ngoài giờ hoạt động CN (Expected: 53007)
-- Input: 05:00 (trước GioMo 06:00) và 21:30 + 60 phút (quá GioDong 22:00)
-- =====================================================================
DECLARE @MaDKG CHAR(10), @Ngay DATETIME2, @T1 DATETIME2, @T2 DATETIME2;
SELECT @MaDKG = MaDKG, @Ngay = CAST(CAST(NgayGioTap AS DATE) AS DATETIME2) FROM #S7;
SET @T1 = DATEADD(HOUR, 5, @Ngay);
SET @T2 = DATEADD(MINUTE, 21 * 60 + 30, @Ngay);

BEGIN TRY
    EXEC dbo.sp_DatLichPT @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001', @NgayGioTap = @T1, @ThoiLuongPhut = 60;
    PRINT N'UNEXPECTED: 7.5a phải báo lỗi ngoài giờ';
END TRY
BEGIN CATCH
    PRINT CONCAT(N'Expected Error 7.5a 05:00 (', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH

BEGIN TRY
    EXEC dbo.sp_DatLichPT @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001', @NgayGioTap = @T2, @ThoiLuongPhut = 60;
    PRINT N'UNEXPECTED: 7.5b phải báo lỗi quá giờ đóng cửa';
END TRY
BEGIN CATCH
    PRINT CONCAT(N'Expected Error 7.5b 21:30+60ph (', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH
GO

-- =====================================================================
-- 7.6 Các case từ chối khác
--   a) DKG không tồn tại              -> 53001
--   b) DKG không phải PT 1-1 (Gym)    -> 53003
--   c) PT không công tác tại CN (RB27) -> 53012 (NV0002 chỉ công tác CN002)
-- =====================================================================
DECLARE @MaDKG CHAR(10), @MaDKG_Gym CHAR(10), @T DATETIME2;
SELECT @MaDKG = MaDKG, @MaDKG_Gym = MaDKG_Gym, @T = DATEADD(HOUR, -8, NgayGioTap) FROM #S7; -- 10:00

BEGIN TRY
    EXEC dbo.sp_DatLichPT @MaDKG = N'DG99999999', @MaPT = N'NV0001', @MaCN = N'CN001', @NgayGioTap = @T;
    PRINT N'UNEXPECTED: 7.6a';
END TRY
BEGIN CATCH
    PRINT CONCAT(N'Expected Error 7.6a (', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH

IF @MaDKG_Gym IS NOT NULL
BEGIN
    BEGIN TRY
        EXEC dbo.sp_DatLichPT @MaDKG = @MaDKG_Gym, @MaPT = N'NV0001', @MaCN = N'CN001', @NgayGioTap = @T;
        PRINT N'UNEXPECTED: 7.6b';
    END TRY
    BEGIN CATCH
        PRINT CONCAT(N'Expected Error 7.6b (', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
    END CATCH
END
ELSE
    PRINT N'7.6b bỏ qua: HV0003 chưa có gói Gym (chạy Scenario_06 trước)';

BEGIN TRY
    EXEC dbo.sp_DatLichPT @MaDKG = @MaDKG, @MaPT = N'NV0002', @MaCN = N'CN001', @NgayGioTap = @T;
    PRINT N'UNEXPECTED: 7.6c';
END TRY
BEGIN CATCH
    PRINT CONCAT(N'Expected Error 7.6c (', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH
GO

-- =====================================================================
-- 7.7 Tra cứu lịch PT của một PT trong khoảng thời gian
-- Input: @MaPT, khoảng 30 ngày từ hôm nay
-- Output: Danh sách lịch PT có CN, trạng thái
-- =====================================================================
DECLARE @MaPT_Lookup CHAR(10) = N'NV0001';
DECLARE @TuNgay_Lookup DATE = CAST(SYSDATETIME() AS DATE);
DECLARE @DenNgay_Lookup DATE = DATEADD(DAY, 30, @TuNgay_Lookup);

SELECT
    lh.MaLH, lh.MaDKG, dk.MaHV, hv.HoTen AS TenHV,
    lh.MaPT, pt.HoTen AS TenPT, lh.MaCN, cn.TenCN,
    lh.NgayGioTap, lh.TrangThai, lh.DiemDanhGia
FROM dbo.LICHHENPT lh
JOIN dbo.DANGKYGOI dk ON dk.MaDKG = lh.MaDKG
JOIN dbo.HOIVIEN hv ON hv.MaHV = dk.MaHV
JOIN dbo.NHANVIEN pt ON pt.MaNV = lh.MaPT
JOIN dbo.CHINHANH cn ON cn.MaCN = lh.MaCN
WHERE lh.MaPT = @MaPT_Lookup
  AND lh.NgayGioTap >= @TuNgay_Lookup
  AND lh.NgayGioTap < DATEADD(DAY, 1, @DenNgay_Lookup)
ORDER BY lh.NgayGioTap;
GO

-- =====================================================================
-- 7.8 Kiểm tra CONGTAC của PT tại thời điểm (dùng function)
-- Output: các chi nhánh NV0001 công tác vào ngày tập
-- =====================================================================
DECLARE @MaPT_Func CHAR(10) = N'NV0001';
DECLARE @NgayGioTap_Func DATETIME2 = (SELECT NgayGioTap FROM #S7);

SELECT * FROM dbo.fn_LayChiNhanhTheoThoiDiem(@MaPT_Func, CAST(@NgayGioTap_Func AS DATE));
GO

-- =====================================================================
-- Validation Instructions:
-- 1. Chạy cả file (F5) hoặc từng block theo thứ tự (7.1 tạo #S7)
-- 2. Verify RB23: DKG PT 1-1, hoạt động, trong hạn, SoBuoiConLai > 0
-- 3. Verify RB26: Điều kiện đặt lịch đầy đủ, trong giờ mở cửa (7.5 -> 53007)
-- 4. Verify RB27: PT phải có CONGTAC tại CN đúng ngày (7.6c -> 53012)
-- 5. Verify RB28: Không chồng lấn - sp_getapplock serialize + trigger guard (7.3 -> 53008)
-- 6. Thời lượng PT mặc định 60 phút (giả định, cần nhóm xác nhận)
-- 7. IX_LICHHENPT_PT (filtered MaPT,NgayGioTap WHERE TrangThai<>'Hủy') supports overlap check
-- 8. trg_LICHHENPT_KhongTrungLich guards direct DML (60min assumption)
-- =====================================================================
