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
-- =====================================================================

USE FitLifeHub;
GO

-- =====================================================================
-- 7.1 Chuẩn bị: Tạo DKG PT 1-1 cho HV0001 (chạy 1 lần)
-- =====================================================================
-- Giả sử đã có HD PT 1-1 đã thanh toán -> DKG tồn tại
-- Kiểm tra DKG PT 1-1 hoạt động
SELECT * FROM dbo.DANGKYGOI
WHERE MaHV = N'HV0001'
  AND MaGoi IN (SELECT MaGoi FROM dbo.GOIPT)
  AND TrangThai = N'Đang hoạt động'
  AND NgayHetHan > CAST(SYSDATETIME() AS DATE);
GO

-- =====================================================================
-- 7.2 Đặt lịch PT hợp lệ (Happy Path)
-- Input: MaDKG (PT 1-1), MaPT (NV0001), MaCN, NgayGioTap, ThoiLuongPhut=60
-- Output: MaLH, TrangThai='Đã đặt'
-- =====================================================================
DECLARE @MaDKG_Valid CHAR(10);
SELECT TOP 1 @MaDKG_Valid = MaDKG
FROM dbo.DANGKYGOI
WHERE MaHV = N'HV0001'
  AND MaGoi IN (SELECT MaGoi FROM dbo.GOIPT)
  AND TrangThai = N'Đang hoạt động'
  AND NgayHetHan > CAST(SYSDATETIME() AS DATE);

IF @MaDKG_Valid IS NOT NULL
BEGIN
    DECLARE @KQ_7_2 TABLE (
        MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10),
        MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20)
    );
    INSERT INTO @KQ_7_2
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG_Valid,
        @MaPT = N'NV0001',  -- PT tồn tại, có CONGTAC tại CN001
        @MaCN = N'CN001',
        @NgayGioTap = '2026-12-20T18:00:00',
        @ThoiLuongPhut = 60;

    SELECT * FROM @KQ_7_2;
END
GO

-- =====================================================================
-- 7.3 Đặt lịch chồng lấn cùng PT (Expected: Error 53008)
-- Input: Cùng MaPT, NgayGioTap overlap (cùng giờ)
-- =====================================================================
DECLARE @MaDKG_Overlap CHAR(10) = @MaDKG_Valid; -- Cùng DKG hoặc DKG khác cùng PT

BEGIN TRY
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG_Overlap,
        @MaPT = N'NV0001',
        @MaCN = N'CN001',
        @NgayGioTap = '2026-12-20T18:00:00',  -- Cùng giờ với case 7.2
        @ThoiLuongPhut = 60;
    PRINT N'UNEXPECTED: Should have thrown overlap error';
END TRY
BEGIN CATCH
    PRINT N'Expected Error: ' + ERROR_MESSAGE();
END CATCH
GO

-- =====================================================================
-- 7.4 Đặt lịch PT khác cùng giờ (OK - PT khác nhau)
-- Input: MaPT = NV0002 (PT khác), cùng giờ
-- =====================================================================
BEGIN TRY
    DECLARE @KQ_7_4 TABLE (
        MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10),
        MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20)
    );
    INSERT INTO @KQ_7_4
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG_Valid,
        @MaPT = N'NV0002',  -- PT khác
        @MaCN = N'CN001',
        @NgayGioTap = '2026-12-20T18:00:00',
        @ThoiLuongPhut = 60;

    SELECT * FROM @KQ_7_4;
END TRY
BEGIN CATCH
    PRINT N'Error: ' + ERROR_MESSAGE();
END CATCH
GO

-- =====================================================================
-- 7.5 Đặt lịch ngoài giờ hoạt động CN (Expected: Error 53007)
-- Input: NgayGioTap = 05:00 (trước GioMo 06:00)
-- =====================================================================
BEGIN TRY
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG_Valid,
        @MaPT = N'NV0001',
        @MaCN = N'CN001',
        @NgayGioTap = '2026-12-20T05:00:00',  -- Trước 06:00
        @ThoiLuongPhut = 60;
    PRINT N'UNEXPECTED: Should have thrown outside hours error';
END TRY
BEGIN CATCH
    PRINT N'Expected Error: ' + ERROR_MESSAGE();
END CATCH
GO

-- =====================================================================
-- 7.6 DKG hết hạn / không PT 1-1 / hết buổi (Expected: Error 53002/53003/53004)
-- =====================================================================
-- Test các case negative khác (tương tự pattern trên)
GO

-- =====================================================================
-- 7.7 Tra cứu lịch PT của một PT trong khoảng thời gian
-- Input: @MaPT, @TuNgay, @DenNgay
-- Output: Danh sách lịch PT có CN, trạng thái
-- =====================================================================
DECLARE @MaPT_Lookup CHAR(10) = N'NV0001';
DECLARE @TuNgay_Lookup DATE = '2026-12-01';
DECLARE @DenNgay_Lookup DATE = '2026-12-31';

SELECT
    lh.MaLH,
    lh.MaDKG,
    dk.MaHV,
    hv.HoTen AS TenHV,
    lh.MaPT,
    pt.HoTen AS TenPT,
    lh.MaCN,
    cn.TenCN,
    lh.NgayGioTap,
    lh.TrangThai,
    lh.DiemDanhGia
FROM dbo.LICHHENPT lh
JOIN dbo.DANGKYGOI dk ON dk.MaDKG = lh.MaDKG
JOIN dbo.HOIVIEN hv ON hv.MaHV = dk.MaHV
JOIN dbo.NHANVIEN pt ON pt.MaNV = lh.MaPT
JOIN dbo.CHINHANH cn ON cn.MaCN = lh.MaCN
WHERE lh.MaPT = @MaPT_Lookup
  AND CAST(lh.NgayGioTap AS DATE) BETWEEN @TuNgay_Lookup AND @DenNgay_Lookup
ORDER BY lh.NgayGioTap;
GO

-- =====================================================================
-- 7.8 Kiểm tra CONGTAC của PT tại thời điểm (dùng function)
-- Input: @MaPT, @NgayGioTap
-- Output: MaCN công tác, loại phân công
-- =====================================================================
DECLARE @MaPT_Func CHAR(10) = N'NV0001';
DECLARE @NgayGioTap_Func DATETIME2 = '2026-12-20T18:00:00';

SELECT * FROM dbo.fn_LayChiNhanhTheoThoiDiem(@MaPT_Func, CAST(@NgayGioTap_Func AS DATE));
GO

-- =====================================================================
-- Validation Instructions:
-- 1. Chạy từng block riêng biệt (mỗi case = 1 transaction)
-- 2. Verify RB23: DKG PT 1-1, hoạt động, trong hạn, SoBuoiConLai > 0
-- 3. Verify RB24: Gói mới nối tiếp (pending trigger)
-- 4. Verify RB26: Điều kiện đặt lịch đầy đủ
-- 5. Verify RB27: PT phải có CONGTAC tại CN đúng ngày (fn_LayChiNhanhTheoThoiDiem)
-- 6. Verify RB28: Không chồng lấn - sp_getapplock serialize + trigger guard
-- 7. Verify RB28: Thời lượng PT mặc định 60ph (giả định, cần nhóm xác nhận)
-- 8. sp_getapplock @Resource='PT_'+@MaPT serialize concurrency
-- 8. IX_LICHHENPT_PT (filtered MaPT,NgayGioTap WHERE TrangThai<>'Hủy') supports overlap check
-- 9. trg_LICHHENPT_KhongTrungLich guards direct DML (60min assumption)
-- =====================================================================