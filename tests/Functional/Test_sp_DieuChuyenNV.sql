-- =====================================================================
-- File: tests/Functional/Test_sp_DieuChuyenNV.sql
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
    QL INT NOT NULL,
    CTMo INT NOT NULL,      -- số dòng công tác đang mở (NgayKT NULL)
    QLSum INT NULL          -- checksum (MaNV, MaCN) của QUANLYCN
);
INSERT INTO #Baseline (CT, QL, CTMo, QLSum)
SELECT (SELECT COUNT(*) FROM dbo.CONGTAC),
       (SELECT COUNT(*) FROM dbo.QUANLYCN),
       (SELECT COUNT(*) FROM dbo.CONGTAC WHERE NgayKT IS NULL),
       (SELECT CHECKSUM_AGG(CHECKSUM(MaNV, MaCN)) FROM dbo.QUANLYCN);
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
        THROW 59990, N'Case 1: NV0001 không có công tác Chính hiện tại.', 1;

    DECLARE @MaCN_Moi CHAR(5) = N'CN002';
    DECLARE @NgayBD DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));

    -- Điều chuyển
    DECLARE @KQ TABLE (MaNV CHAR(10), MaCN_Cu CHAR(5), MaCN_Moi CHAR(5), NgayKT_Cu DATE, NgayBD_Moi DATE, LoaiPhanCong NVARCHAR(20));
    INSERT INTO @KQ
    EXEC dbo.sp_DieuChuyenNV
        @MaNV = @MaNV, @MaCN_Moi = @MaCN_Moi, @NgayBD = @NgayBD, @LoaiPhanCong = N'Chính';

    -- Kiểm tra kết quả
    IF (SELECT MaCN_Cu FROM @KQ) <> N'CN001'
        THROW 59991, N'Case 1: MaCN_Cu không phải CN001.', 1;

    IF (SELECT MaCN_Moi FROM @KQ) <> N'CN002'
        THROW 59992, N'Case 1: MaCN_Moi không phải CN002.', 1;

    IF (SELECT NgayKT_Cu FROM @KQ) <> DATEADD(DAY, -1, @NgayBD)
        THROW 59993, N'Case 1: NgayKT_Cu không phải ngày trước NgayBD.', 1;

    IF (SELECT NgayBD_Moi FROM @KQ) <> @NgayBD
        THROW 59994, N'Case 1: NgayBD_Moi không đúng.', 1;

    IF (SELECT LoaiPhanCong FROM @KQ) <> N'Chính'
        THROW 59995, N'Case 1: LoaiPhanCong không phải Chính.', 1;

    -- Kiểm tra CONGTAC: dòng cũ NgayKT = @NgayBD - 1, dòng mới NgayKT = NULL
    -- NV0001 đã có 1 dòng Kiêm nhiệm (CN005), sau chuyển sẽ có 3 dòng: 1 cũ (kết thúc), 1 mới (Chính), 1 Kiêm nhiệm
    DECLARE @CntCT INT = (SELECT COUNT(*) FROM dbo.CONGTAC WHERE MaNV = N'NV0001');
    IF @CntCT <> 3
        THROW 59996, N'Case 1: Số dòng CONGTAC không phải 3 (1 cũ kết thúc + 1 mới Chính + 1 Kiêm nhiệm).', 1;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.CONGTAC
        WHERE MaNV = N'NV0001' AND MaCN = N'CN001' AND NgayKT = DATEADD(DAY, -1, @NgayBD) AND LoaiPhanCong = N'Chính'
    )
        THROW 59997, N'Case 1: Dòng cũ không có NgayKT = NgayBD - 1.', 1;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.CONGTAC
        WHERE MaNV = N'NV0001' AND MaCN = N'CN002' AND NgayKT IS NULL AND LoaiPhanCong = N'Chính' AND NgayBD = @NgayBD
    )
        THROW 59998, N'Case 1: Dòng mới không đúng.', 1;

    -- Kiểm tra QUANLYCN đã cập nhật (NV0001 là quản lý CN)
    IF (SELECT MaCN FROM dbo.QUANLYCN WHERE MaNV = N'NV0001') <> N'CN002'
        THROW 59999, N'Case 1: QUANLYCN không cập nhật MaCN mới.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 1 PASS: Điều chuyển NV0001 từ CN001 -> CN002 (Chính), QUANLYCN cập nhật, CONGTAC có 2 dòng.';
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
    DECLARE @MaNV2 CHAR(10) = N'NV0002'; -- NV0002 tại CN002 (theo seed)
    DECLARE @MaCN_Cu2 CHAR(5);
    SELECT @MaCN_Cu2 = MaCN
    FROM dbo.CONGTAC
    WHERE MaNV = @MaNV2 AND NgayKT IS NULL AND LoaiPhanCong = N'Chính';

    IF @MaCN_Cu2 IS NULL
        THROW 59990, N'Case 2: NV0002 không có công tác Chính hiện tại.', 1;

    DECLARE @MaCN_Moi2 CHAR(5) = N'CN003';
    DECLARE @NgayBD2 DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));

    DECLARE @KQ2 TABLE (MaNV CHAR(10), MaCN_Cu CHAR(5), MaCN_Moi CHAR(5), NgayKT_Cu DATE, NgayBD_Moi DATE, LoaiPhanCong NVARCHAR(20));
    INSERT INTO @KQ2
    EXEC dbo.sp_DieuChuyenNV
        @MaNV = @MaNV2, @MaCN_Moi = @MaCN_Moi2, @NgayBD = @NgayBD2, @LoaiPhanCong = N'Kiêm nhiệm';

    IF (SELECT LoaiPhanCong FROM @KQ2) <> N'Kiêm nhiệm'
        THROW 59991, N'Case 2: LoaiPhanCong không phải Kiêm nhiệm.', 1;

    -- QUANLYCN KHÔNG được cập nhật vì LoaiPhanCong = 'Kiêm nhiệm'
    IF (SELECT MaCN FROM dbo.QUANLYCN WHERE MaNV = @MaNV2) <> @MaCN_Cu2
        THROW 59992, N'Case 2: QUANLYCN bị cập nhật sai khi Kiêm nhiệm.', 1;

    -- CONGTAC: có dòng 'Kiêm nhiệm' mới đang mở
    IF NOT EXISTS (
        SELECT 1 FROM dbo.CONGTAC
        WHERE MaNV = @MaNV2 AND MaCN = @MaCN_Moi2 AND LoaiPhanCong = N'Kiêm nhiệm' AND NgayKT IS NULL
    )
        THROW 59993, N'Case 2: Dòng Kiêm nhiệm mới không tồn tại.', 1;

    -- D2: dòng 'Chính' ở CN cũ vẫn mở, kết quả không báo kết thúc dòng nào
    IF NOT EXISTS (
        SELECT 1 FROM dbo.CONGTAC
        WHERE MaNV = @MaNV2 AND MaCN = @MaCN_Cu2 AND LoaiPhanCong = N'Chính' AND NgayKT IS NULL
    )
        THROW 59994, N'Case 2: Kiêm nhiệm đã kết thúc sai dòng Chính.', 1;
    IF EXISTS (SELECT 1 FROM @KQ2 WHERE NgayKT_Cu IS NOT NULL OR MaCN_Cu <> @MaCN_Cu2)
        THROW 59995, N'Case 2: Kết quả trả về sai (NgayKT_Cu phải NULL, MaCN_Cu = CN Chính).', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 2 PASS: NV0002 kiêm nhiệm CN003, dòng Chính CN002 giữ nguyên, QUANLYCN không đổi (D2).';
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

    DECLARE @NgayBD DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));
    BEGIN TRY
        EXEC dbo.sp_DieuChuyenNV
            @MaNV = @MaNV3, @MaCN_Moi = @MaCN_Cu3, @NgayBD = @NgayBD, @LoaiPhanCong = N'Chính';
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
            DECLARE @NgayBD2 DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));
            EXEC dbo.sp_DieuChuyenNV
                @MaNV = @MaNV4, @MaCN_Moi = N'CN001', @NgayBD = @NgayBD2, @LoaiPhanCong = N'Chính';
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
-- Tình huống: NV0001 đang Chính tại CN001 (NgayKT NULL) và đã có sẵn một phân công 'Chính'
-- khác tại CN003 trong khoảng [hôm nay + 10, hôm nay + 20] (đã lên lịch trước).
-- Điều chuyển NV0001 sang CN002 từ ngày mai -> khoảng mới [ngày mai, NULL) giao với
-- [hôm nay + 10, hôm nay + 20] -> RB38 bị vi phạm -> 64006.
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaNV5 CHAR(10) = N'NV0001';
    DECLARE @Nay5 DATE = CAST(SYSDATETIME() AS DATE);

    IF NOT EXISTS (SELECT 1 FROM dbo.CONGTAC
                   WHERE MaNV = @MaNV5 AND NgayKT IS NULL AND LoaiPhanCong = N'Chính')
        THROW 59990, N'Case 5: NV0001 không có công tác Chính hiện tại.', 1;

    INSERT INTO dbo.CONGTAC (MaNV, MaCN, NgayBD, NgayKT, LoaiPhanCong)
    VALUES (@MaNV5, N'CN003', DATEADD(DAY, 10, @Nay5), DATEADD(DAY, 20, @Nay5), N'Chính');

    BEGIN TRY
        DECLARE @NgayBD5 DATE = DATEADD(DAY, 1, @Nay5);
        EXEC dbo.sp_DieuChuyenNV
            @MaNV = @MaNV5, @MaCN_Moi = N'CN002', @NgayBD = @NgayBD5, @LoaiPhanCong = N'Chính';
        THROW 59997, N'Case 5: Kỳ vọng lỗi 64006 nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 64006 THROW;
    END CATCH;

    -- SP chạy trong transaction ngoài: lỗi phải được rollback về savepoint, dòng Chính cũ vẫn mở.
    IF NOT EXISTS (SELECT 1 FROM dbo.CONGTAC
                   WHERE MaNV = @MaNV5 AND MaCN = N'CN001' AND LoaiPhanCong = N'Chính' AND NgayKT IS NULL)
        THROW 59998, N'Case 5: Dòng Chính cũ bị thay đổi dù SP báo lỗi.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 5 PASS: Phân công Chính mới chồng lấn phân công Chính khác -> 64006 (RB38).';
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
            DECLARE @NgayBD6 DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));
            EXEC dbo.sp_DieuChuyenNV
                @MaNV = N'NV0001', @MaCN_Moi = N'CN002', @NgayBD = @NgayBD6, @LoaiPhanCong = N'Invalid';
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
            DECLARE @NgayBD7 DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));
            EXEC dbo.sp_DieuChuyenNV
                @MaNV = N'NV9999', @MaCN_Moi = N'CN001', @NgayBD = @NgayBD7, @LoaiPhanCong = N'Chính';
    THROW 59997, N'Case 7: Kỳ vọng lỗi 64002 nhưng SP đã thành công.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 64002 THROW;
    PRINT N'Case 7 PASS: NV không tồn tại -> 64002.';
END CATCH;
GO

-- =====================================================================
-- Case 8: CN mới không tồn tại -> 64003
-- =====================================================================
DECLARE @NgayBD8 DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));
BEGIN TRY
    EXEC dbo.sp_DieuChuyenNV
        @MaNV = N'NV0001', @MaCN_Moi = N'CN999', @NgayBD = @NgayBD8, @LoaiPhanCong = N'Chính';
    THROW 59997, N'Case 8: Kỳ vọng lỗi 64003 nhưng SP đã thành công.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 64003 THROW;
    PRINT N'Case 8 PASS: CN mới không tồn tại -> 64003.';
END CATCH;
GO

-- =====================================================================
-- Case 9: Transaction ngoài + điều chuyển hợp lệ -> SP không commit
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaNV9 CHAR(10) = N'NV0005'; -- NV có công tác Chính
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

    -- Dọn CONGTAC test: xóa dòng mới và mở lại dòng Chính cũ (SP đã ghi NgayKT = @NgayBD10 - 1),
    -- trả QUANLYCN về chi nhánh cũ nếu NV là quản lý.
    DELETE FROM dbo.CONGTAC WHERE MaNV = @MaNV10 AND MaCN = @MaCN_Moi10 AND NgayBD = @NgayBD10;
    UPDATE dbo.CONGTAC SET NgayKT = NULL
    WHERE MaNV = @MaNV10 AND MaCN = @MaCN_Cu10 AND LoaiPhanCong = N'Chính'
      AND NgayKT = DATEADD(DAY, -1, @NgayBD10);
    UPDATE dbo.QUANLYCN SET MaCN = @MaCN_Cu10 WHERE MaNV = @MaNV10 AND MaCN = @MaCN_Moi10;
    PRINT N'Case 10 PASS: Không transaction ngoài + điều chuyển hợp lệ -> SP tự commit, @@TRANCOUNT=0/XACT_STATE=0.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 11: NgayBD mới không sau NgayBD công tác Chính hiện tại -> 64008 (RB37)
--          (NV0001 Chính tại CN001 từ 2024-02-07; chuyển với NgayBD = 2024-01-01
--           sẽ làm dòng cũ có NgayKT < NgayBD.)
-- =====================================================================
DECLARE @NgayBD11 DATE = '2024-01-01';
BEGIN TRY
    EXEC dbo.sp_DieuChuyenNV
        @MaNV = N'NV0001', @MaCN_Moi = N'CN002', @NgayBD = @NgayBD11, @LoaiPhanCong = N'Chính';
    THROW 59997, N'Case 11: Kỳ vọng lỗi 64008 nhưng SP đã thành công.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 64008 THROW;
    IF @@TRANCOUNT <> 0
        THROW 59998, N'Case 11: SP để lại transaction mở sau lỗi.', 1;
    PRINT N'Case 11 PASS: NgayBD mới trước NgayBD công tác cũ -> 64008, không để lại transaction.';
END CATCH;
GO

-- =====================================================================
-- Case 12: Kiêm nhiệm tại chính chi nhánh đang làm 'Chính' -> 64005 (D2)
-- =====================================================================
DECLARE @MaCN12 CHAR(5), @NgayBD12 DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));
SELECT @MaCN12 = MaCN FROM dbo.CONGTAC
WHERE MaNV = N'NV0002' AND NgayKT IS NULL AND LoaiPhanCong = N'Chính';
BEGIN TRY
    EXEC dbo.sp_DieuChuyenNV
        @MaNV = N'NV0002', @MaCN_Moi = @MaCN12, @NgayBD = @NgayBD12, @LoaiPhanCong = N'Kiêm nhiệm';
    THROW 59997, N'Case 12: Kỳ vọng lỗi 64005 nhưng SP đã thành công.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 64005 THROW;
    IF @@TRANCOUNT <> 0
        THROW 59998, N'Case 12: SP để lại transaction mở sau lỗi.', 1;
    PRINT N'Case 12 PASS: Kiêm nhiệm tại chi nhánh đang làm Chính -> 64005.';
END CATCH;
GO

-- =====================================================================
-- Kiểm tra cuối: baseline
-- =====================================================================
IF (SELECT COUNT(*) FROM dbo.CONGTAC) <> (SELECT CT FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.QUANLYCN) <> (SELECT QL FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.CONGTAC WHERE NgayKT IS NULL) <> (SELECT CTMo FROM #Baseline)
   OR (SELECT CHECKSUM_AGG(CHECKSUM(MaNV, MaCN)) FROM dbo.QUANLYCN) <> (SELECT QLSum FROM #Baseline)
    THROW 59999, N'Kết quả: dữ liệu không trở về baseline sau test.', 1;

PRINT N'FINAL PASS: Test sp_DieuChuyenNV đã chạy; dữ liệu về baseline.';
GO