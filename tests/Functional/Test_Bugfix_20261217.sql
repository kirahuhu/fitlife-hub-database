-- =====================================================================
-- File: tests/Functional/Test_Bugfix_20261217.sql
-- Mục tiêu: Kiểm chứng các lỗi đã sửa ngày 2026-12-17
--   B1. sp_ThanhToanHoaDon: NgayHetHan = NgayBD + ThoiHan NGÀY
--   B2. RB24: gói cùng loại còn hạn -> gói mới nối tiếp (NgayBD = NgayHetHan cũ + 1)
--   B3. RB32: fn_KiemTraQuyenCheckIn kiểm tra chi nhánh có tiện ích của gói
--   B4. trg_HOADON_DaTruKho (16): không trừ kho lần 2 khi deploy cùng SP
--   B5. trg_CHECKIN_BatDau (17): HV gói PT 1-1 check-in được; sp_CheckIn trả MaCheckIn
--   B6. trg_CHECKIN_KhongSuaLog (18): check-out được; sửa TGRa lần 2 / DELETE bị chặn
--   B7. RB26/RB32: dùng được gói trong ngày hết hạn (fn_KiemTraQuyenCheckIn, sp_DatLichPT)
-- An toàn: chạy trong 4 transaction đều ROLLBACK (kể cả CREATE TRIGGER tùy chọn).
--   Lỗi THROW trong trigger làm transaction doomed nên mỗi case âm là thao tác cuối của một transaction.
--   Yêu cầu: 5 bảng giao dịch đang rỗng (DB vừa deploy + seed).
-- Chạy: sqlcmd -S <server> -E -C -b -f 65001 -i tests/Functional/Test_Bugfix_20261217.sql
-- =====================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
SET XACT_ABORT OFF;
USE FitLifeHub;
GO

BEGIN TRANSACTION;
GO

-- Deploy tạm các trigger tùy chọn đã sửa (bị rollback ở cuối).
:r ../../sql/04_Procedures_Functions_Triggers/16_trg_HOADON_DaTruKho.sql
:r ../../sql/04_Procedures_Functions_Triggers/17_trg_CHECKIN_BatDau.sql
:r ../../sql/04_Procedures_Functions_Triggers/18_trg_CHECKIN_KhongSuaLog.sql
GO

SET XACT_ABORT OFF;
BEGIN TRY
    DECLARE @Today DATE = CAST(SYSDATETIME() AS DATE);
    DECLARE @ct dbo.TTp_ChiTietHoaDon;
    DECLARE @inv TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
    DECLARE @pay TABLE (MaHD CHAR(10), TrangThai NVARCHAR(20), TongTien DECIMAL(15,0), SoDiem INT, SoGoi INT, SoStock INT);
    DECLARE @MaHD1 CHAR(10), @MaHD2 CHAR(10), @MaHD3 CHAR(10);

    -- ---------- B1 + B4: hóa đơn 1 gồm Gym 30 ngày (GV001) + 2 x SP001 tại CN001 ----------
    DECLARE @TonTruoc INT = (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001');
    INSERT INTO @ct VALUES (NULL, N'GV001', 1), (N'SP001', NULL, 2);
    INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = N'HV0002', @MaNV = N'NV0001', @MaCN = N'CN001', @ChiTiet = @ct, @GiamGia = 0;
    SELECT @MaHD1 = MaHD FROM @inv;
    INSERT INTO @pay EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD1, @HinhThucTT = N'Tiền mặt';

    IF NOT EXISTS (SELECT 1 FROM dbo.DANGKYGOI WHERE MaHD = @MaHD1 AND MaGoi = N'GV001'
                   AND NgayBD = @Today AND NgayHetHan = DATEADD(DAY, 30, @Today))
        THROW 59001, N'B1 FAIL: NgayHetHan gói Gym 30 ngày không đúng NgayBD + 30 ngày.', 1;
    PRINT N'B1 PASS: gói 30 ngày hết hạn đúng NgayBD + 30 ngày.';

    IF (SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN = N'CN001' AND MaSP = N'SP001') <> @TonTruoc - 2
        THROW 59004, N'B4 FAIL: tồn kho không giảm đúng 2 (trừ kho trùng hoặc không trừ).', 1;
    PRINT N'B4 PASS: SP + trigger 16 cùng deploy, tồn kho chỉ bị trừ đúng 1 lần.';

    -- ---------- B2: RB24 — mua tiếp Gym (GV002, 90 ngày) khi GV001 còn hạn ----------
    DELETE FROM @ct; DELETE FROM @inv;
    INSERT INTO @ct VALUES (NULL, N'GV002', 1);
    INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = N'HV0002', @MaNV = N'NV0001', @MaCN = N'CN001', @ChiTiet = @ct, @GiamGia = 0;
    SELECT @MaHD2 = MaHD FROM @inv;
    INSERT INTO @pay EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD2, @HinhThucTT = N'Thẻ';

    IF NOT EXISTS (SELECT 1 FROM dbo.DANGKYGOI WHERE MaHD = @MaHD2 AND MaGoi = N'GV002'
                   AND NgayBD = DATEADD(DAY, 31, @Today)
                   AND NgayHetHan = DATEADD(DAY, 90, DATEADD(DAY, 31, @Today)))
        THROW 59002, N'B2 FAIL: gói Gym mới không nối tiếp sau gói Gym còn hạn.', 1;
    PRINT N'B2 PASS: RB24 gói Gym mới bắt đầu = NgayHetHan gói cũ + 1 ngày.';

    -- ---------- B3: RB32 — gói Spa/Sauna (GV011) không dùng được ở CN011 (không có Spa) ----------
    DELETE FROM @ct; DELETE FROM @inv;
    INSERT INTO @ct VALUES (NULL, N'GV011', 1);
    INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = N'HV0003', @MaNV = N'NV0001', @MaCN = N'CN001', @ChiTiet = @ct, @GiamGia = 0;
    SELECT @MaHD3 = MaHD FROM @inv;
    INSERT INTO @pay EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD3, @HinhThucTT = N'VNPay';

    IF (SELECT HasRight FROM dbo.fn_KiemTraQuyenCheckIn(N'HV0003', N'CN001', SYSDATETIME())) <> 1
        THROW 59003, N'B3 FAIL: HV gói Spa bị từ chối ở CN001 (có Spa/Sauna).', 1;
    IF (SELECT HasRight FROM dbo.fn_KiemTraQuyenCheckIn(N'HV0003', N'CN011', SYSDATETIME())) <> 0
        THROW 59003, N'B3 FAIL: HV gói Spa vẫn được vào CN011 (không có Spa/Sauna).', 1;
    PRINT N'B3 PASS: RB32 kiểm tra tiện ích chi nhánh (CN001 cho phép, CN011 từ chối).';

    -- ---------- B5: HV gói PT 1-1 check-in qua trigger 17; sp_CheckIn trả MaCheckIn ----------
    DECLARE @MaHD4 CHAR(10);
    DELETE FROM @ct; DELETE FROM @inv;
    INSERT INTO @ct VALUES (NULL, N'GV007', 1);
    INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = N'HV0004', @MaNV = N'NV0001', @MaCN = N'CN001', @ChiTiet = @ct, @GiamGia = 0;
    SELECT @MaHD4 = MaHD FROM @inv;
    INSERT INTO @pay EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD4, @HinhThucTT = N'Tiền mặt';

    DECLARE @ck TABLE (MaCheckIn BIGINT, MaHV CHAR(10), MaCN CHAR(5), TGVao DATETIME2, TGRa DATETIME2, Cua VARCHAR(10));
    DECLARE @TGVao DATETIME2 = SYSDATETIME();
    INSERT INTO @ck EXEC dbo.sp_CheckIn @MaHV = N'HV0004', @MaCN = N'CN001', @TGVao = @TGVao, @CuaKiemSoat = 'CUA01';
    IF NOT EXISTS (SELECT 1 FROM @ck WHERE MaCheckIn IS NOT NULL)
        THROW 59006, N'B5 FAIL: HV gói PT 1-1 không check-in được hoặc MaCheckIn NULL.', 1;
    PRINT N'B5 PASS: HV gói PT 1-1 check-in qua trigger 17, sp_CheckIn trả MaCheckIn khác NULL.';

    -- ---------- B6: trigger 18 — check-out OK, sửa TGRa lần 2 và DELETE bị chặn ----------
    DECLARE @co TABLE (MaCheckIn BIGINT, MaHV CHAR(10), TGVao DATETIME2, TGRa DATETIME2, SoDong INT);
    INSERT INTO @co EXEC dbo.sp_CheckOut @MaHV = N'HV0004', @MaCN = N'CN001', @TGRa = NULL;
    IF NOT EXISTS (SELECT 1 FROM dbo.CHECKIN WHERE MaHV = N'HV0004' AND TGVao = @TGVao AND TGRa IS NOT NULL)
        THROW 59007, N'B6 FAIL: check-out bị chặn.', 1;

    PRINT N'B6a PASS: check-out thành công khi có trigger 18.';

    -- B6b: sửa TGRa lần 2 -> 59003. Lỗi trong trigger làm transaction doomed,
    --      nên đây là thao tác cuối của transaction A.
    BEGIN TRY
        UPDATE dbo.CHECKIN SET TGRa = DATEADD(HOUR, 3, TGRa) WHERE MaHV = N'HV0004' AND TGVao = @TGVao;
        THROW 59008, N'B6b FAIL: sửa TGRa lần 2 không bị chặn.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 59003 THROW;
        PRINT N'B6b PASS: sửa TGRa lần 2 -> 59003.';
    END CATCH;

    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Transaction B: B4b — trigger 16 chặn reset DaTruKho 1 -> 0
-- =====================================================================
BEGIN TRANSACTION;
GO
:r ../../sql/04_Procedures_Functions_Triggers/16_trg_HOADON_DaTruKho.sql
GO
SET XACT_ABORT OFF;
BEGIN TRY
    DECLARE @ct dbo.TTp_ChiTietHoaDon;
    DECLARE @inv TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
    DECLARE @pay TABLE (MaHD CHAR(10), TrangThai NVARCHAR(20), TongTien DECIMAL(15,0), SoDiem INT, SoGoi INT, SoStock INT);
    DECLARE @MaHD CHAR(10);
    INSERT INTO @ct VALUES (N'SP002', NULL, 1);
    INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = N'HV0005', @MaNV = N'NV0001', @MaCN = N'CN001', @ChiTiet = @ct, @GiamGia = 0;
    SELECT @MaHD = MaHD FROM @inv;
    INSERT INTO @pay EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt';
    BEGIN TRY
        UPDATE dbo.HOADON SET DaTruKho = 0 WHERE MaHD = @MaHD;
        THROW 59005, N'B4b FAIL: reset DaTruKho không bị chặn.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 61001 THROW;
        PRINT N'B4b PASS: reset DaTruKho 1 -> 0 bị chặn (61001).';
    END CATCH;
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Transaction C: B6c — trigger 18 chặn DELETE log check-in
-- =====================================================================
BEGIN TRANSACTION;
GO
:r ../../sql/04_Procedures_Functions_Triggers/18_trg_CHECKIN_KhongSuaLog.sql
GO
SET XACT_ABORT OFF;
BEGIN TRY
    INSERT INTO dbo.CHECKIN (MaHV, MaCN, TGVao, TGRa, CuaKiemSoat)
    VALUES (N'HV0006', N'CN001', '2026-06-01T10:00:00', '2026-06-01T11:00:00', 'CUA01');
    BEGIN TRY
        DELETE FROM dbo.CHECKIN WHERE MaHV = N'HV0006' AND TGVao = '2026-06-01T10:00:00';
        THROW 59009, N'B6c FAIL: DELETE log check-in không bị chặn.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 59001 THROW;
        PRINT N'B6c PASS: DELETE log check-in bị chặn (59001).';
    END CATCH;
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Transaction D: B7 — RB26/RB32 dùng được gói trong NGÀY HẾT HẠN
--   (NgayBD <= ngày dùng <= NgayHetHan), hết hạn từ hôm sau.
-- =====================================================================
BEGIN TRANSACTION;
GO
SET XACT_ABORT OFF;
BEGIN TRY
    DECLARE @Today DATE = CAST(SYSDATETIME() AS DATE);
    DECLARE @ct dbo.TTp_ChiTietHoaDon;
    DECLARE @inv TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
    DECLARE @pay TABLE (MaHD CHAR(10), TrangThai NVARCHAR(20), TongTien DECIMAL(15,0), SoDiem INT, SoGoi INT, SoStock INT);
    DECLARE @lh TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
    DECLARE @MaHD CHAR(10), @MaDKG CHAR(10);

    INSERT INTO @ct VALUES (NULL, N'GV007', 1); -- PT 1-1 30 ngày
    INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = N'HV0004', @MaNV = N'NV0001', @MaCN = N'CN001', @ChiTiet = @ct, @GiamGia = 0;
    SELECT @MaHD = MaHD FROM @inv;
    INSERT INTO @pay EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt';
    SELECT @MaDKG = MaDKG FROM dbo.DANGKYGOI WHERE MaHD = @MaHD;

    -- Giả lập: hôm nay là ngày cuối của gói
    UPDATE dbo.DANGKYGOI SET NgayBD = DATEADD(DAY, -30, @Today), NgayHetHan = @Today WHERE MaDKG = @MaDKG;

    DECLARE @Now DATETIME2 = SYSDATETIME();
    DECLARE @Mai DATETIME2 = DATEADD(DAY, 1, @Now);
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_KiemTraQuyenCheckIn(N'HV0004', N'CN001', @Now) WHERE HasRight = 1 AND MaDKG = @MaDKG)
        THROW 59010, N'B7a FAIL: không check-in được trong ngày hết hạn (RB32).', 1;
    IF EXISTS (SELECT 1 FROM dbo.fn_KiemTraQuyenCheckIn(N'HV0004', N'CN001', @Mai) WHERE HasRight = 1)
        THROW 59011, N'B7b FAIL: vẫn check-in được sau ngày hết hạn.', 1;
    PRINT N'B7a/b PASS: check-in được trong ngày hết hạn, hôm sau bị từ chối.';

    DECLARE @GioTap DATETIME2 = DATEADD(HOUR, 20, CAST(@Today AS DATETIME2)); -- 20:00 hôm nay
    INSERT INTO @lh EXEC dbo.sp_DatLichPT @MaDKG = @MaDKG, @MaPT = N'NV0013', @MaCN = N'CN001', @NgayGioTap = @GioTap;
    IF NOT EXISTS (SELECT 1 FROM @lh WHERE MaDKG = @MaDKG)
        THROW 59012, N'B7c FAIL: không đặt được lịch PT trong ngày hết hạn (RB26).', 1;
    PRINT N'B7c PASS: đặt được lịch PT trong ngày hết hạn.';

    -- Case âm cuối transaction: đặt lịch ngày mai -> 53002
    DECLARE @GioTapMai DATETIME2 = DATEADD(DAY, 1, @GioTap);
    BEGIN TRY
        EXEC dbo.sp_DatLichPT @MaDKG = @MaDKG, @MaPT = N'NV0013', @MaCN = N'CN001', @NgayGioTap = @GioTapMai;
        THROW 59013, N'B7d FAIL: vẫn đặt được lịch PT sau ngày hết hạn.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 53002 THROW;  -- chỉ so mã lỗi, không so câu thông báo (câu có thể đổi)
        PRINT N'B7d PASS: đặt lịch sau ngày hết hạn bị từ chối (53002).';
    END CATCH;
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- Kiểm tra cuối: không để lại trigger tùy chọn / dữ liệu test
IF OBJECT_ID(N'dbo.trg_HOADON_DaTruKho') IS NOT NULL
   OR OBJECT_ID(N'dbo.trg_CHECKIN_BatDau') IS NOT NULL
   OR OBJECT_ID(N'dbo.trg_CHECKIN_KhongSuaLog') IS NOT NULL
   OR EXISTS (SELECT 1 FROM dbo.HOADON) OR EXISTS (SELECT 1 FROM dbo.CHECKIN)
   OR EXISTS (SELECT 1 FROM dbo.DANGKYGOI)
    THROW 59999, N'FAIL: còn sót trigger tùy chọn hoặc dữ liệu test sau ROLLBACK.', 1;
PRINT N'FINAL PASS: B1-B7 đạt; đã ROLLBACK toàn bộ (trigger tùy chọn + dữ liệu test).';
GO
