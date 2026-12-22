-- =====================================================================
-- File: tests/Functional/Test_sp_DatLichPT.sql
-- Mục tiêu: Test sp_DatLichPT (đặt lịch PT 1-1, chồng lấn theo PT, giờ,
--          gói hết hạn/không phải PT, transaction/savepoint).
-- Database: FitLifeHub (SQL Server 2022)
-- Trạng thái: SOURCE ONLY — script để review; đã chạy để kiểm chứng.
-- An toàn: Setup và booking hợp lệ trong transaction ngoài + ROLLBACK;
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
    LH INT NOT NULL,
    DKG INT NOT NULL,
    HD INT NOT NULL,
    CT INT NOT NULL
);
INSERT INTO #Baseline (LH, DKG, HD, CT)
SELECT (SELECT COUNT(*) FROM dbo.LICHHENPT),
       (SELECT COUNT(*) FROM dbo.DANGKYGOI),
       (SELECT COUNT(*) FROM dbo.HOADON),
       (SELECT COUNT(*) FROM dbo.CHITIETBANHANG);
GO

-- =====================================================================
-- Case 1-6: Setup trong transaction ngoài; các case lỗi dùng savepoint.
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    -- Tạo hóa đơn cho gói GV007 và DANGKYGOI tương ứng.
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV007', 1);

    DECLARE @Invoice TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet, @GiamGia = 0;

    DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);
    DECLARE @Gia007 DECIMAL(12,0) = (SELECT GiaTien FROM dbo.GOIDICHVU WHERE MaGoi = N'GV007');
    DECLARE @Gia008 DECIMAL(12,0) = (SELECT GiaTien FROM dbo.GOIDICHVU WHERE MaGoi = N'GV008');
    DECLARE @Gia001 DECIMAL(12,0) = (SELECT GiaTien FROM dbo.GOIDICHVU WHERE MaGoi = N'GV001');
    DECLARE @NgayBD DATE = CAST(SYSDATETIME() AS DATE);

    DECLARE @MaDKG1 CHAR(10) = N'DG' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), NEXT VALUE FOR dbo.Seq_MaDKG, 0), 8);
    DECLARE @MaDKGExp CHAR(10) = N'DG' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), NEXT VALUE FOR dbo.Seq_MaDKG, 0), 8);
    DECLARE @MaDKGNonPT CHAR(10) = N'DG' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), NEXT VALUE FOR dbo.Seq_MaDKG, 0), 8);

    INSERT INTO dbo.DANGKYGOI
        (MaDKG, MaHV, MaGoi, MaHD, NgayBD, NgayHetHan, SoBuoiConLai, GiaBan, TrangThai)
    VALUES
        (@MaDKG1, N'HV0001', N'GV007', @MaHD, @NgayBD, DATEADD(MONTH, 30, @NgayBD), 10, @Gia007, N'Đang hoạt động'),
        (@MaDKGExp, N'HV0001', N'GV008', @MaHD, '2020-01-01', '2020-01-02', 12, @Gia008, N'Đang hoạt động'),
        (@MaDKGNonPT, N'HV0001', N'GV001', @MaHD, @NgayBD, DATEADD(MONTH, 30, @NgayBD), NULL, @Gia001, N'Đang hoạt động');

    -- Ngày tập tính tương đối (hôm nay + 3) để test không hết hạn theo thời gian.
    DECLARE @NgayTap DATETIME2 = CAST(DATEADD(DAY, 3, @NgayBD) AS DATETIME2);
    DECLARE @Lot1 DATETIME2 = DATEADD(HOUR, 18, @NgayTap);              -- 18:00
    DECLARE @Lot2 DATETIME2 = DATEADD(MINUTE, 18 * 60 + 30, @NgayTap);  -- 18:30
    DECLARE @LotOtherPT DATETIME2 = @Lot1;                              -- 18:00, PT khác
    DECLARE @LotOutside DATETIME2 = DATEADD(HOUR, 23, @NgayTap);        -- 23:00
    DECLARE @Lot3b DATETIME2 = DATEADD(HOUR, 10, @NgayTap);             -- 10:00
    DECLARE @Lot3c DATETIME2 = DATEADD(MINUTE, 21 * 60 + 30, @NgayTap); -- 21:30

    -- Case 1: Đặt lịch hợp lệ cho NV0001.
    BEGIN TRY
        EXEC dbo.sp_DatLichPT
            @MaDKG = @MaDKG1, @MaPT = N'NV0001', @MaCN = N'CN001',
            @NgayGioTap = @Lot1, @ThoiLuongPhut = 60;

        IF NOT EXISTS (
            SELECT 1 FROM dbo.LICHHENPT
            WHERE MaDKG = @MaDKG1 AND MaPT = N'NV0001' AND MaCN = N'CN001'
              AND NgayGioTap = @Lot1 AND TrangThai = N'Đã đặt'
        )
            THROW 59991, N'Case 1: lịch hợp lệ không được tạo.', 1;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    -- Case 2: Chồng lấn cùng PT -> 53008, SP rollback savepoint, caller mở.
    DECLARE @BeforeLH1 INT = (SELECT COUNT(*) FROM dbo.LICHHENPT);
    BEGIN TRY
        EXEC dbo.sp_DatLichPT
            @MaDKG = @MaDKG1, @MaPT = N'NV0001', @MaCN = N'CN001',
            @NgayGioTap = @Lot2, @ThoiLuongPhut = 60;
        THROW 59997, N'Case 2: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 53008 THROW;
        IF @@TRANCOUNT <> 1 OR XACT_STATE() <> 1
            THROW 59999, N'Case 2: SP phải rollback savepoint và giữ transaction ngoài mở.', 1;
        IF (SELECT COUNT(*) FROM dbo.LICHHENPT) <> @BeforeLH1
            THROW 59998, N'Case 2: có lịch dở dang sau lỗi chồng lấn.', 1;
    END CATCH;

    -- Case 3: Cùng khung giờ nhưng PT khác -> thành công (không chồng lấn theo PT).
    -- (2026-12-17) Đổi NV0002 -> NV0013: theo seed CONGTAC, NV0013 công tác Chính tại CN001,
    -- còn NV0002 ở CN002 nên sẽ bị chặn bởi RB27 (xem Case 3b).
    BEGIN TRY
        EXEC dbo.sp_DatLichPT
            @MaDKG = @MaDKG1, @MaPT = N'NV0013', @MaCN = N'CN001',
            @NgayGioTap = @LotOtherPT, @ThoiLuongPhut = 60;

        IF NOT EXISTS (
            SELECT 1 FROM dbo.LICHHENPT
            WHERE MaDKG = @MaDKG1 AND MaPT = N'NV0013' AND NgayGioTap = @LotOtherPT
              AND TrangThai = N'Đã đặt'
        )
            THROW 59991, N'Case 3: lịch của PT khác không được tạo.', 1;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    -- Case 3b (RB27): PT không công tác tại chi nhánh vào ngày tập -> 53012.
    BEGIN TRY
        EXEC dbo.sp_DatLichPT
            @MaDKG = @MaDKG1, @MaPT = N'NV0002', @MaCN = N'CN001',
            @NgayGioTap = @Lot3b, @ThoiLuongPhut = 60;
        THROW 59997, N'Case 3b: kỳ vọng lỗi 53012 nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 53012 THROW;
        IF @@TRANCOUNT <> 1 OR XACT_STATE() <> 1
            THROW 59999, N'Case 3b: SP phải rollback savepoint và giữ transaction ngoài mở.', 1;
    END CATCH;

    -- Case 3c (RB26): buổi tập bắt đầu trong giờ nhưng kết thúc sau giờ đóng cửa -> 53007.
    -- CN001 đóng cửa 22:00; đặt 21:30 + 60 phút = 22:30.
    BEGIN TRY
        EXEC dbo.sp_DatLichPT
            @MaDKG = @MaDKG1, @MaPT = N'NV0001', @MaCN = N'CN001',
            @NgayGioTap = @Lot3c, @ThoiLuongPhut = 60;
        THROW 59997, N'Case 3c: kỳ vọng lỗi 53007 nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 53007 THROW;
    END CATCH;

    -- Case 4: Ngoài giờ chi nhánh -> 53007.
    BEGIN TRY
        EXEC dbo.sp_DatLichPT
            @MaDKG = @MaDKG1, @MaPT = N'NV0001', @MaCN = N'CN001',
            @NgayGioTap = @LotOutside, @ThoiLuongPhut = 60;
        THROW 59997, N'Case 4: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 53007 THROW;
        IF EXISTS (SELECT 1 FROM dbo.LICHHENPT
                  WHERE MaPT = N'NV0001' AND NgayGioTap = @LotOutside)
            THROW 59998, N'Case 4: có lịch ngoài giờ.', 1;
    END CATCH;

    -- Case 5: Gói PT đã hết hạn -> 53002.
    BEGIN TRY
        EXEC dbo.sp_DatLichPT
            @MaDKG = @MaDKGExp, @MaPT = N'NV0001', @MaCN = N'CN001',
            @NgayGioTap = @Lot1, @ThoiLuongPhut = 60;
        THROW 59997, N'Case 5: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 53002 THROW;
    END CATCH;

    -- Case 6: Gói không phải PT 1-1 -> 53003.
    BEGIN TRY
        EXEC dbo.sp_DatLichPT
            @MaDKG = @MaDKGNonPT, @MaPT = N'NV0001', @MaCN = N'CN001',
            @NgayGioTap = @Lot1, @ThoiLuongPhut = 60;
        THROW 59997, N'Case 6: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 53003 THROW;
    END CATCH;

    ROLLBACK TRANSACTION;
    PRINT N'Case 1-6 PASS: đặt lịch hợp lệ, chồng lấn cùng PT -> 53008, PT khác cùng giờ OK, ngoài giờ -> 53007, gói hết hạn -> 53002, không phải PT 1-1 -> 53003; rollback về baseline.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 7: Không có transaction ngoài + lỗi -> SP tự rollback,
--         @@TRANCOUNT=0, XACT_STATE=0; dọn setup commit riêng.
-- =====================================================================
BEGIN TRY
    DECLARE @ChiTiet2 dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet2 (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV008', 1);

    DECLARE @Invoice2 TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    BEGIN TRANSACTION;
    INSERT INTO @Invoice2 EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet2, @GiamGia = 0;
    COMMIT TRANSACTION;

    DECLARE @MaHD2 CHAR(10) = (SELECT MaHD FROM @Invoice2);
    DECLARE @MaDKGExp2 CHAR(10) = N'DG' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), NEXT VALUE FOR dbo.Seq_MaDKG, 0), 8);
    INSERT INTO dbo.DANGKYGOI
        (MaDKG, MaHV, MaGoi, MaHD, NgayBD, NgayHetHan, SoBuoiConLai, GiaBan, TrangThai)
    VALUES
        (@MaDKGExp2, N'HV0001', N'GV008', @MaHD2, '2020-01-01', '2020-01-02', 12,
         (SELECT GiaTien FROM dbo.GOIDICHVU WHERE MaGoi = N'GV008'), N'Đang hoạt động');

    DECLARE @BeforeLH2 INT = (SELECT COUNT(*) FROM dbo.LICHHENPT);
    DECLARE @Lot7 DATETIME2 = DATEADD(HOUR, 10, CAST(DATEADD(DAY, 4, CAST(SYSDATETIME() AS DATE)) AS DATETIME2));

    BEGIN TRY
        EXEC dbo.sp_DatLichPT
            @MaDKG = @MaDKGExp2, @MaPT = N'NV0001', @MaCN = N'CN001',
            @NgayGioTap = @Lot7, @ThoiLuongPhut = 60;
        THROW 59997, N'Case 7: kỳ vọng lỗi nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 53002 THROW;
        IF @@TRANCOUNT <> 0 OR XACT_STATE() <> 0
            THROW 59999, N'Case 7: SP phải tự rollback và để @@TRANCOUNT=0/XACT_STATE=0.', 1;
        IF (SELECT COUNT(*) FROM dbo.LICHHENPT) <> @BeforeLH2
            THROW 59998, N'Case 7: có lịch dở dang sau lỗi.', 1;
    END CATCH;

    -- Dọn setup commit riêng.
    DELETE FROM dbo.LICHHENPT WHERE MaDKG = @MaDKGExp2;
    DELETE FROM dbo.DANGKYGOI WHERE MaDKG = @MaDKGExp2;
    DELETE FROM dbo.CHITIETBANHANG WHERE MaHD = @MaHD2;
    DELETE FROM dbo.HOADON WHERE MaHD = @MaHD2;

    PRINT N'Case 7 PASS: không có transaction ngoài + gói hết hạn -> 53002, SP tự rollback, @@TRANCOUNT=0/XACT_STATE=0; dọn setup.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Kiểm tra cuối: baseline
-- =====================================================================
IF (SELECT COUNT(*) FROM dbo.LICHHENPT) <> (SELECT LH FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> (SELECT DKG FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.HOADON) <> (SELECT HD FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> (SELECT CT FROM #Baseline)
    THROW 59999, N'Kết quả: dữ liệu không trở về baseline sau test.', 1;

PRINT N'FINAL PASS: 7 case sp_DatLichPT đã chạy; dữ liệu về baseline.';
GO