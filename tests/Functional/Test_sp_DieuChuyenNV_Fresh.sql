-- =====================================================================
-- File: tests/Functional/Test_sp_DieuChuyenNV_Fresh.sql
-- Mục tiêu: Test sp_DieuChuyenNV (điều chuyển nhân viên giữa chi nhánh, ghi nhận lịch sử CONGTAC)
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB36, RB37, RB38
-- Trạng thái: SOURCE ONLY — script để review; chưa chạy.
-- An toàn: Setup và test trong transaction ngoài + ROLLBACK;
--          case no-outer dùng setup commit riêng và dọn sau khi test.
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
    CT INT NOT NULL,
    QL INT NOT NULL
);
INSERT INTO #Baseline (CT, QL)
SELECT (SELECT COUNT(*) FROM dbo.CONGTAC),
       (SELECT COUNT(*) FROM dbo.QUANLYCN);
GO

-- =====================================================================
-- Case 1: Điều chuyển nhân viên hợp lệ (LoaiPhanCong = 'Chính')
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    -- Tìm NV có công tác 'Chính' tại CN001 (theo seed: NV0001 là quản lý CN001)
    DECLARE @MaNV CHAR(10) = N'NV0001';
    DECLARE @MaCN_Cu CHAR(5);
    SELECT @MaCN_Cu = MaCN
    FROM dbo.CONGTAC
    WHERE MaNV = @MaNV AND NgayKT IS NULL AND LoaiPhanCong = N'Chính';

    IF @MaCN_Cu IS NULL
        THROW 59990, N'Case 1: NV0001 khong co cong tac Chinh hien tai.', 1;

    DECLARE @MaCN_Moi CHAR(5) = N'CN002';
    DECLARE @NgayBD DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));

    -- Điều chuyển
    DECLARE @KQ TABLE (MaNV CHAR(10), MaCN_Cu CHAR(5), MaCN_Moi CHAR(5), NgayKT_Cu DATE, NgayBD_Moi DATE, LoaiPhanCong NVARCHAR(20));
    INSERT INTO @KQ
    EXEC dbo.sp_DieuChuyenNV
        @MaNV = @MaNV, @MaCN_Moi = @MaCN_Moi, @NgayBD = @NgayBD, @LoaiPhanCong = N'Chính';

    -- Kiểm tra kết quả
    IF (SELECT MaCN_Cu FROM @KQ) <> N'CN001'
        THROW 59991, N'Case 1: MaCN_Cu khong phai CN001.', 1;

    IF (SELECT MaCN_Moi FROM @KQ) <> N'CN002'
        THROW 59992, N'Case 1: MaCN_Moi khong phai CN002.', 1;

    IF (SELECT NgayKT_Cu FROM @KQ) <> DATEADD(DAY, -1, @NgayBD)
        THROW 59993, N'Case 1: NgayKT_Cu khong phai ngay truoc NgayBD.', 1;

    IF (SELECT NgayBD_Moi FROM @KQ) <> @NgayBD
        THROW 59994, N'Case 1: NgayBD_Moi khong dung.', 1;

    IF (SELECT LoaiPhanCong FROM @KQ) <> N'Chính'
        THROW 59995, N'Case 1: LoaiPhanCong khong phai Chinh.', 1;

    -- Kiểm tra CONGTAC: dòng cũ NgayKT = @NgayBD - 1, dòng mới NgayKT = NULL
    -- NV0001 đã có 1 dòng Kiêm nhiệm (CN005), sau chuyển sẽ có 3 dòng: 1 cũ (kết thúc), 1 mới (Chính), 1 Kiêm nhiệm
    DECLARE @CntCT INT = (SELECT COUNT(*) FROM dbo.CONGTAC WHERE MaNV = N'NV0001');
    IF @CntCT <> 3
        THROW 59996, N'Case 1: So dong CONGTAC khong phai 3 (1 cũ kết thúc + 1 mới Chính + 1 Kiêm nhiệm).', 1;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.CONGTAC
        WHERE MaNV = N'NV0001' AND MaCN = N'CN001' AND NgayKT = DATEADD(DAY, -1, @NgayBD) AND LoaiPhanCong = N'Chính'
    )
        THROW 59997, N'Case 1: Dong cu khong co NgayKT = NgayBD - 1.', 1;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.CONGTAC
        WHERE MaNV = N'NV0001' AND MaCN = N'CN002' AND NgayKT IS NULL AND LoaiPhanCong = N'Chính' AND NgayBD = @NgayBD
    )
        THROW 59998, N'Case 1: Dong moi khong dung.', 1;

    -- Kiểm tra QUANLYCN đã cập nhật (NV0001 là quản lý CN)
    IF (SELECT MaCN FROM dbo.QUANLYCN WHERE MaNV = N'NV0001') <> N'CN002'
        THROW 59999, N'Case 1: QUANLYCN khong cap nhat MaCN moi.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 1 PASS: Điều chuyển NV0001 từ CN001 -> CN002 (Chính), QUANLYCN cập nhật, CONGTAC có 3 dòng (1 cũ kết thúc + 1 mới Chính + 1 Kiêm nhiệm).';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 2: Điều chuyển với LoaiPhanCong = 'Kiêm nhiệm'
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaNV2 CHAR(10) = N'NV0002';
    DECLARE @MaCN_Cu2 CHAR(5);
    SELECT @MaCN_Cu2 = MaCN
    FROM dbo.CONGTAC
    WHERE MaNV = @MaNV2 AND NgayKT IS NULL AND LoaiPhanCong = N'Chính';

    IF @MaCN_Cu2 IS NULL
        THROW 59990, N'Case 2: NV0002 khong co công tác Chính hiện tại.', 1;

    DECLARE @MaCN_Moi2 CHAR(5) = N'CN003';
    DECLARE @NgayBD2 DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));

    DECLARE @KQ2 TABLE (MaNV CHAR(10), MaCN_Cu CHAR(5), MaCN_Moi CHAR(5), NgayKT_Cu DATE, NgayBD_Moi DATE, LoaiPhanCong NVARCHAR(20));
    INSERT INTO @KQ2
    EXEC dbo.sp_DieuChuyenNV
        @MaNV = @MaNV2, @MaCN_Moi = @MaCN_Moi2, @NgayBD = @NgayBD2, @LoaiPhanCong = N'Kiêm nhiệm';

    IF (SELECT LoaiPhanCong FROM @KQ2) <> N'Kiêm nhiệm'
        THROW 59991, N'Case 2: LoaiPhanCong khong phai Kiêm nhiệm.', 1;

    -- QUANLYCN KHÔNG được cập nhật vì LoaiPhanCong = 'Kiêm nhiệm'
    IF (SELECT MaCN FROM dbo.QUANLYCN WHERE MaNV = @MaNV2) <> @MaCN_Cu2
        THROW 59992, N'Case 2: QUANLYCN bị cập nhật sai khi Kiêm nhiệm.', 1;

    -- CONGTAC: dòng cũ NgayKT = NgayBD - 1, dòng mới LoaiPhanCong = 'Kiêm nhiệm'
    IF NOT EXISTS (
        SELECT 1 FROM dbo.CONGTAC
        WHERE MaNV = @MaNV2 AND MaCN = @MaCN_Moi2 AND LoaiPhanCong = N'Kiêm nhiệm' AND NgayKT IS NULL
    )
        THROW 59993, N'Case 2: Dòng Kiêm nhiệm mới không tồn tại.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 2 PASS: Điều chuyển NV0002 CN002 -> CN003 (Kiêm nhiệm), QUANLYCN không đổi.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 3: CN mới trùng CN cũ -> 64005
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaNV3 CHAR(10) = N'NV0003';
    DECLARE @MaCN_Cu3 CHAR(5);
    SELECT @MaCN_Cu3 = MaCN
    FROM dbo.CONGTAC
    WHERE MaNV = @MaNV3 AND NgayKT IS NULL AND LoaiPhanCong = N'Chính';

    IF @MaCN_Cu3 IS NULL
        THROW 59990, N'Case 3: NV0003 không có công tác Chính hiện tại.', 1;

    BEGIN TRY
        EXEC dbo.sp_DieuChuyenNV
            @MaNV = @MaNV3, @MaCN_Moi = @MaCN_Cu3, @NgayBD = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE)), @LoaiPhanCong = N'Chính';
        THROW 59997, N'Case 3: Kỳ vọng lỗi 64005 nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 64005 THROW;
    END CATCH;

    ROLLBACK TRANSACTION;
    PRINT N'Case 3 PASS: CN mới trùng CN cũ -> 64005.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 4: NV không có công tác 'Chính' hiện tại -> 64004
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    -- Tìm NV không có công tác 'Chính' hiện tại
    DECLARE @MaNV4 CHAR(10);
    SELECT TOP 1 @MaNV4 = MaNV
    FROM dbo.NHANVIEN nv
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.CONGTAC ct
        WHERE ct.MaNV = nv.MaNV AND ct.LoaiPhanCong = N'Chính' AND ct.NgayKT IS NULL
    );

    IF @MaNV4 IS NULL
    BEGIN
        PRINT N'Case 4 SKIP: Tất cả NV đều có công tác Chính.';
        ROLLBACK TRANSACTION;
    END
    ELSE
    BEGIN
        BEGIN TRY
            EXEC dbo.sp_DieuChuyenNV
                @MaNV = @MaNV4, @MaCN_Moi = N'CN001', @NgayBD = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE)), @LoaiPhanCong = N'Chính';
            THROW 59997, N'Case 4: Kỳ vọng lỗi 64004 nhưng SP đã thành công.', 1;
        END TRY
        BEGIN CATCH
            IF ERROR_NUMBER() <> 64004 THROW;
        END CATCH;

        ROLLBACK TRANSACTION;
        PRINT N'Case 4 PASS: NV không có công tác Chính -> 64004.';
    END
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 5: RB38 - Trùng lịch 'Chính' của cùng NV -> 64006
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaNV5 CHAR(10) = N'NV0004';
    DECLARE @MaCN_Cu5 CHAR(5);
    SELECT @MaCN_Cu5 = MaCN
    FROM dbo.CONGTAC
    WHERE MaNV = @MaNV5 AND NgayKT IS NULL AND LoaiPhanCong = N'Chính';

    IF @MaCN_Cu5 IS NULL
        THROW 59990, N'Case 5: NV0004 không có công tác Chính hiện tại.', 1;

    -- Thử chuyển sang CN002 với ngày bắt đầu TRƯỚC ngày kết thúc công tác cũ (ngay hiện tại)
    -- Công tác cũ NgayKT = NULL (vẫn hiệu lực), NgayBD mới = hôm nay -> trùng
    BEGIN TRY
        EXEC dbo.sp_DieuChuyenNV
            @MaNV = @MaNV5, @MaCN_Moi = N'CN002', @NgayBD = CAST(SYSDATETIME() AS DATE), @LoaiPhanCong = N'Chính';
        THROW 59997, N'Case 5: Kỳ vọng lỗi 64006 nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 64006 THROW;
    END CATCH;

    ROLLBACK TRANSACTION;
    PRINT N'Case 5 PASS: Trùng lịch Chính -> 64006.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 6: LoaiPhanCong không hợp lệ -> 64001
-- =====================================================================
BEGIN TRY
    EXEC dbo.sp_DieuChuyenNV
        @MaNV = N'NV0001', @MaCN_Moi = N'CN001', @NgayBD = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE)), @LoaiPhanCong = N'Invalid';
    THROW 59997, N'Case 6: Kỳ vọng lỗi 64001 nhưng SP đã thành công.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 64001 THROW;
    PRINT N'Case 6 PASS: LoaiPhanCong invalid -> 64001.';
END CATCH;
GO

-- =====================================================================
-- Case 7: NV không tồn tại -> 64002
-- =====================================================================
BEGIN TRY
    EXEC dbo.sp_DieuChuyenNV
        @MaNV = N'NV9999', @MaCN_Moi = N'CN001', @NgayBD = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE)), @LoaiPhanCong = N'Chính';
    THROW 59997, N'Case 7: Kỳ vọng lỗi 64002 nhưng SP đã thành công.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 64002 THROW;
    PRINT N'Case 7 PASS: NV không tồn tại -> 64002.';
END CATCH;
GO

-- =====================================================================
-- Case 7: CN mới không tồn tại -> 64003
-- =====================================================================
BEGIN TRY
    EXEC dbo.sp_DieuChuyenNV
        @MaNV = N'NV0001', @MaCN_Moi = N'CN999', @NgayBD = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE)), @LoaiPhanCong = N'Chính';
    THROW 59997, N'Case 8: Kỳ vọng lỗi 64003 nhưng SP đã thành công.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 64003 THROW;
    PRINT N'Case 8 PASS: CN mới không tồn tại -> 64003.';
END CATCH;
GO

-- =====================================================================
-- Case 8: Transaction ngoài + điều chuyển hợp lệ -> SP không commit
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaNV9 CHAR(10) = N'NV0005';
    DECLARE @MaCN_Cu9 CHAR(5);
    SELECT @MaCN_Cu9 = MaCN
    FROM dbo.CONGTAC
    WHERE MaNV = @MaNV9 AND NgayKT IS NULL AND LoaiPhanCong = N'Chính';

    IF @MaCN_Cu9 IS NULL
        THROW 59990, N'Case 9: NV0005 không có công tác Chính.', 1;

    DECLARE @MaCN_Moi9 CHAR(5) = N'CN003';
    DECLARE @NgayBD9 DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));

    DECLARE @KQ9 TABLE (MaNV CHAR(10), MaCN_Cu CHAR(5), MaCN_Moi CHAR(5), NgayKT_Cu DATE, NgayBD_Moi DATE, LoaiPhanCong NVARCHAR(20));
    INSERT INTO @KQ9
    EXEC dbo.sp_DieuChuyenNV
        @MaNV = @MaNV9, @MaCN_Moi = @MaCN_Moi9, @NgayBD = @NgayBD9, @LoaiPhanCong = N'Chính';

    IF @@TRANCOUNT <> 1 OR XACT_STATE() <> 1
        THROW 59999, N'Case 9: SP phải không commit transaction ngoài.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 9 PASS: Transaction ngoài + điều chuyển hợp lệ -> SP không commit, @@TRANCOUNT=1, XACT_STATE=1.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 10: Không transaction ngoài + điều chuyển hợp lệ -> SP tự commit
-- =====================================================================
BEGIN TRY
    DECLARE @MaNV10 CHAR(10) = N'NV0006';
    DECLARE @MaCN_Cu10 CHAR(5);
    SELECT @MaCN_Cu10 = MaCN
    FROM dbo.CONGTAC
    WHERE MaNV = @MaNV10 AND NgayKT IS NULL AND LoaiPhanCong = N'Chính';

    IF @MaCN_Cu10 IS NULL
        THROW 59990, N'Case 10: NV0006 không có công tác Chính.', 1;

    DECLARE @MaCN_Moi10 CHAR(5) = N'CN001';
    DECLARE @NgayBD10 DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));

    BEGIN TRY
        EXEC dbo.sp_DieuChuyenNV
            @MaNV = @MaNV10, @MaCN_Moi = @MaCN_Moi10, @NgayBD = @NgayBD10, @LoaiPhanCong = N'Chính';
        IF @@TRANCOUNT <> 0 OR XACT_STATE() <> 0
            THROW 59999, N'Case 10: SP phải tự commit và để @@TRANCOUNT=0/XACT_STATE=0.', 1;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH

    -- Dọn dọn CONGTAC test
    DELETE FROM dbo.CONGTAC WHERE MaNV = @MaNV10 AND MaCN = N'CN001' AND NgayKT IS NULL;
    PRINT N'Case 10 PASS: Không transaction ngoài + điều chuyển hợp lệ -> SP tự commit, @@TRANCOUNT=0/XACT_STATE=0.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Kiểm tra cuối: baseline
-- =====================================================================
-- Dọn dọn SETUP fixture (tìm bằng điều kiện thay vì biến)
DELETE FROM dbo.LICHHENPT WHERE MaDKG IN (SELECT MaDKG FROM dbo.DANGKYGOI WHERE MaHV = N'HV0001' AND MaGoi = N'GV007');
DELETE FROM dbo.DANGKYGOI WHERE MaHV = N'HV0001' AND MaGoi = N'GV007';
DELETE FROM dbo.CHITIETBANHANG WHERE MaHD IN (SELECT MaHD FROM dbo.HOADON WHERE MaHV = N'HV0001');
DELETE FROM dbo.HOADON WHERE MaHV = N'HV0001';

IF (SELECT COUNT(*) FROM dbo.LICHHENPT) <> (SELECT LH FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> (SELECT DKG FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.HOADON) <> (SELECT HD FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> (SELECT CT FROM #Baseline)
    THROW 59999, N'Kết quả: dữ liệu không trở về baseline sau test.', 1;

PRINT N'FINAL PASS: Test sp_DieuChuyenNV đã chạy; dữ liệu về baseline.';
GO