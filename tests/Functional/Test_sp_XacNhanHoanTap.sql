-- =====================================================================
-- File: tests/Functional/Test_sp_XacNhanHoanTap.sql
-- Mục tiêu: Test sp_XacNhanHoanTap (xác nhận hoàn thành buổi PT, giảm SoBuoiConLai, ghi điểm đánh giá)
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB30, RB31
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
-- SETUP: Tạo hóa đơn gói PT 1-1 (GV007) và DANGKYGOI tương ứng.
-- Chạy 1 lần trong transaction ngoài để persist fixture.
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    -- Tạo hóa đơn cho gói PT 1-1 (GV007)
    DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV007', 1);

    DECLARE @Invoice TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet, @GiamGia = 0;

    DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);
    DECLARE @Gia007 DECIMAL(12,0) = (SELECT GiaTien FROM dbo.GOIDICHVU WHERE MaGoi = N'GV007');
    DECLARE @NgayBD DATE = CAST(SYSDATETIME() AS DATE);

    DECLARE @MaDKG1 CHAR(10) = N'DG' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), NEXT VALUE FOR dbo.Seq_MaDKG, 0), 8);

    INSERT INTO dbo.DANGKYGOI
        (MaDKG, MaHV, MaGoi, MaHD, NgayBD, NgayHetHan, SoBuoiConLai, GiaBan, TrangThai)
    VALUES
        (@MaDKG1, N'HV0001', N'GV007', @MaHD, @NgayBD, DATEADD(MONTH, 30, @NgayBD), 10, @Gia007, N'Đang hoạt động');

    -- Thanh toán để kích hoạt DKG
    EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt', @SoTienNhan = NULL;

    COMMIT TRANSACTION;
    PRINT N'[SETUP] Fixture created: MaHD=' + @MaHD + N', MaDKG=' + @MaDKG1 + N', SoBuoiConLai=10';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 1: Xác nhận hoàn thành hợp lệ (TrangThai = 'Đã đặt', điểm 5)
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaDKG CHAR(10);
    SELECT TOP 1 @MaDKG = MaDKG
    FROM dbo.DANGKYGOI
    WHERE MaHV = N'HV0001'
      AND MaGoi IN (SELECT MaGoi FROM dbo.GOIPT)
      AND TrangThai = N'Đang hoạt động'
      AND NgayHetHan > CAST(SYSDATETIME() AS DATE);

    DECLARE @Lot1 DATETIME2 = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));
    SET @Lot1 = DATEADD(HOUR, 18, @Lot1); -- 18:00

    -- Đặt lịch
    DECLARE @KQ TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
    INSERT INTO @KQ
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001',
        @NgayGioTap = @Lot1, @ThoiLuongPhut = 60;

    DECLARE @MaLH CHAR(10) = (SELECT MaLH FROM @KQ);
    -- Giả lập buổi tập đã diễn ra (RB30): lùi lịch về quá khứ
    UPDATE dbo.LICHHENPT SET NgayGioTap = DATEADD(DAY, -14, NgayGioTap) WHERE MaLH = @MaLH;
    PRINT N'[Case 1] Created schedule: MaLH=' + @MaLH;

    -- Xác nhận hoàn thành với điểm 5
    DECLARE @KQ_XacNhan TABLE (MaLH CHAR(10), MaDKG CHAR(10), SoBuoiConLaiMoi INT, DiemDanhGia TINYINT);
    INSERT INTO @KQ_XacNhan
    EXEC dbo.sp_XacNhanHoanTap @MaLH = @MaLH, @DiemDanhGia = 5;

    IF (SELECT TrangThai FROM dbo.LICHHENPT WHERE MaLH = @MaLH) <> N'Đã hoàn thành'
        THROW 59991, N'Case 1: Trạng thái không phải Đã hoàn thành.', 1;

    IF (SELECT DiemDanhGia FROM dbo.LICHHENPT WHERE MaLH = @MaLH) <> 5
        THROW 59992, N'Case 1: Điểm đánh giá không phải 5.', 1;

    DECLARE @SoBuoiConLai INT = (SELECT SoBuoiConLai FROM dbo.DANGKYGOI WHERE MaDKG = (SELECT MaDKG FROM dbo.LICHHENPT WHERE MaLH = @MaLH));
    IF @SoBuoiConLai <> 9
        THROW 59993, N'Case 1: SoBuoiConLai không giảm từ 10 xuống 9.', 1;

    IF (SELECT SoBuoiConLaiMoi FROM @KQ_XacNhan) <> 9
        THROW 59994, N'Case 1: Kết quả trả về SoBuoiConLaiMoi không phải 9.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 1 PASS: Xác nhận hoàn thành hợp lệ -> TrangThai=Đã hoàn thành, SoBuoiConLai=9, DiemDanhGia=5.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 2: Xác nhận hoàn thành với điểm 1 (thấp nhất) -> hợp lệ
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    -- Tạo fixture riêng cho Case 2 (tạo DKG mới)
    DECLARE @ChiTiet2 dbo.TTp_ChiTietHoaDon;
    INSERT INTO @ChiTiet2 (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV007', 1);

    DECLARE @Invoice2 TABLE (MaHD CHAR(10) NOT NULL, TongTien DECIMAL(15,0) NOT NULL, SoDong INT NOT NULL);
    INSERT INTO @Invoice2 EXEC dbo.sp_LapHoaDon
        @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
        @ChiTiet = @ChiTiet2, @GiamGia = 0;

    DECLARE @MaHD2 CHAR(10) = (SELECT MaHD FROM @Invoice2);
    DECLARE @Gia007_2 DECIMAL(12,0) = (SELECT GiaTien FROM dbo.GOIDICHVU WHERE MaGoi = N'GV007');
    DECLARE @NgayBD2 DATE = CAST(SYSDATETIME() AS DATE);

    DECLARE @MaDKG2 CHAR(10) = N'DG' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), NEXT VALUE FOR dbo.Seq_MaDKG, 0), 8);

    SET QUOTED_IDENTIFIER ON;
    SET ANSI_NULLS ON;

    INSERT INTO dbo.DANGKYGOI
        (MaDKG, MaHV, MaGoi, MaHD, NgayBD, NgayHetHan, SoBuoiConLai, GiaBan, TrangThai)
    VALUES
        (@MaDKG2, N'HV0001', N'GV007', @MaHD2, @NgayBD2, DATEADD(MONTH, 30, @NgayBD2), 10, @Gia007_2, N'Đang hoạt động');

    EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD2, @HinhThucTT = N'Tiền mặt', @SoTienNhan = NULL;

    -- Đặt lịch
    DECLARE @Lot2 DATETIME2 = DATEADD(DAY, 2, CAST(SYSDATETIME() AS DATE));
    SET @Lot2 = DATEADD(HOUR, 10, @Lot2);

    DECLARE @KQ2 TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
    INSERT INTO @KQ2
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG2, @MaPT = N'NV0001', @MaCN = N'CN001',
        @NgayGioTap = @Lot2, @ThoiLuongPhut = 60;

    DECLARE @MaLH2 CHAR(10) = (SELECT MaLH FROM @KQ2);
    -- Giả lập buổi tập đã diễn ra (RB30): lùi lịch về quá khứ
    UPDATE dbo.LICHHENPT SET NgayGioTap = DATEADD(DAY, -14, NgayGioTap) WHERE MaLH = @MaLH2;

    -- Xác nhận hoàn thành với điểm 1
    DECLARE @KQ_XacNhan2 TABLE (MaLH CHAR(10), MaDKG CHAR(10), SoBuoiConLaiMoi INT, DiemDanhGia TINYINT);
    INSERT INTO @KQ_XacNhan2
    EXEC dbo.sp_XacNhanHoanTap @MaLH = @MaLH2, @DiemDanhGia = 1;

    IF (SELECT DiemDanhGia FROM dbo.LICHHENPT WHERE MaLH = @MaLH2) <> 1
        THROW 59991, N'Case 2: Điểm đánh giá không phải 1.', 1;

    DECLARE @SoBuoiConLai2 INT = (SELECT SoBuoiConLai FROM dbo.DANGKYGOI WHERE MaDKG = (SELECT MaDKG FROM dbo.LICHHENPT WHERE MaLH = @MaLH2));
    IF @SoBuoiConLai2 <> 9
        THROW 59992, N'Case 2: SoBuoiConLai không giảm từ 10 xuống 9.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 2 PASS: Xác nhận hoàn thành điểm 1 -> TrangThai=Đã hoàn thành, SoBuoiConLai=9, DiemDanhGia=1.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 3: Điểm đánh giá = 0 -> 63001 (phải 1-5)
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaDKG CHAR(10);
    SELECT TOP 1 @MaDKG = MaDKG
    FROM dbo.DANGKYGOI
    WHERE MaHV = N'HV0001'
      AND MaGoi IN (SELECT MaGoi FROM dbo.GOIPT)
      AND TrangThai = N'Đang hoạt động'
      AND NgayHetHan > CAST(SYSDATETIME() AS DATE);

    DECLARE @Lot3 DATETIME2 = DATEADD(DAY, 3, CAST(SYSDATETIME() AS DATE));
    SET @Lot3 = DATEADD(HOUR, 14, @Lot3);

    DECLARE @KQ3 TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
    INSERT INTO @KQ3
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001',
        @NgayGioTap = @Lot3, @ThoiLuongPhut = 60;

    DECLARE @MaLH3 CHAR(10) = (SELECT MaLH FROM @KQ3);

    BEGIN TRY
        EXEC dbo.sp_XacNhanHoanTap @MaLH = @MaLH3, @DiemDanhGia = 0;
        THROW 59997, N'Case 3: Kỳ vọng lỗi 63001 nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 63001 THROW;
        IF (SELECT TrangThai FROM dbo.LICHHENPT WHERE MaLH = @MaLH3) <> N'Đã đặt'
            THROW 59998, N'Case 3: Trạng thái bị thay đổi dù lỗi.', 1;
    END CATCH;

    ROLLBACK TRANSACTION;
    PRINT N'Case 3 PASS: Điểm đánh giá = 0 -> 63001, không thay đổi dữ liệu.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 4: Điểm đánh giá = 6 -> 63001 (phải 1-5)
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaDKG CHAR(10);
    SELECT TOP 1 @MaDKG = MaDKG
    FROM dbo.DANGKYGOI
    WHERE MaHV = N'HV0001'
      AND MaGoi IN (SELECT MaGoi FROM dbo.GOIPT)
      AND TrangThai = N'Đang hoạt động'
      AND NgayHetHan > CAST(SYSDATETIME() AS DATE);

    DECLARE @Lot4 DATETIME2 = DATEADD(DAY, 4, CAST(SYSDATETIME() AS DATE));
    SET @Lot4 = DATEADD(HOUR, 16, @Lot4);

    DECLARE @KQ4 TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
    INSERT INTO @KQ4
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001',
        @NgayGioTap = @Lot4, @ThoiLuongPhut = 60;

    DECLARE @MaLH4 CHAR(10) = (SELECT MaLH FROM @KQ4);

    BEGIN TRY
        EXEC dbo.sp_XacNhanHoanTap @MaLH = @MaLH4, @DiemDanhGia = 6;
        THROW 59997, N'Case 4: Kỳ vọng lỗi 63001 nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 63001 THROW;
        IF (SELECT TrangThai FROM dbo.LICHHENPT WHERE MaLH = @MaLH4) <> N'Đã đặt'
            THROW 59998, N'Case 4: Trạng thái bị thay đổi dù lỗi.', 1;
    END CATCH;

    ROLLBACK TRANSACTION;
    PRINT N'Case 4 PASS: Điểm đánh giá = 6 -> 63001, không thay đổi dữ liệu.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 5: Lịch không tồn tại -> 63002
-- =====================================================================
BEGIN TRY
    EXEC dbo.sp_XacNhanHoanTap @MaLH = N'LH99999999', @DiemDanhGia = 5;
    THROW 59997, N'Case 5: Kỳ vọng lỗi 63002 nhưng SP đã thành công.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 63002 THROW;
    PRINT N'Case 5 PASS: Lịch không tồn tại -> 63002.';
END CATCH;
GO

-- =====================================================================
-- Case 6: Lịch ở trạng thái không phải 'Đã đặt' (ví dụ 'Đã hoàn thành') -> 63003
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaDKG CHAR(10);
    SELECT TOP 1 @MaDKG = MaDKG
    FROM dbo.DANGKYGOI
    WHERE MaHV = N'HV0001'
      AND MaGoi IN (SELECT MaGoi FROM dbo.GOIPT)
      AND TrangThai = N'Đang hoạt động'
      AND NgayHetHan > CAST(SYSDATETIME() AS DATE);

    DECLARE @Lot6 DATETIME2 = DATEADD(DAY, 5, CAST(SYSDATETIME() AS DATE));
    SET @Lot6 = DATEADD(HOUR, 10, @Lot6);

    DECLARE @KQ6 TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
    INSERT INTO @KQ6
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001',
        @NgayGioTap = @Lot6, @ThoiLuongPhut = 60;

    DECLARE @MaLH6 CHAR(10) = (SELECT MaLH FROM @KQ6);
    -- Giả lập buổi tập đã diễn ra (RB30): lùi lịch về quá khứ
    UPDATE dbo.LICHHENPT SET NgayGioTap = DATEADD(DAY, -14, NgayGioTap) WHERE MaLH = @MaLH6;

    -- Xác nhận hoàn thành lần 1
    EXEC dbo.sp_XacNhanHoanTap @MaLH = @MaLH6, @DiemDanhGia = 5;

    -- Thử xác nhận lần 2 -> phải lỗi 63003
    BEGIN TRY
        EXEC dbo.sp_XacNhanHoanTap @MaLH = @MaLH6, @DiemDanhGia = 4;
        THROW 59997, N'Case 6: Kỳ vọng lỗi 63003 nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 63003 THROW;
        IF (SELECT TrangThai FROM dbo.LICHHENPT WHERE MaLH = @MaLH6) <> N'Đã hoàn thành'
            THROW 59998, N'Case 6: Trạng thái bị thay đổi dù lỗi.', 1;
    END CATCH;

    ROLLBACK TRANSACTION;
    PRINT N'Case 6 PASS: Lịch đã hoàn thành -> 63003, không thay đổi dữ liệu.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 7: Transaction ngoài + xác nhận hợp lệ -> SP không commit, giữ transaction mở
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaDKG CHAR(10);
    SELECT TOP 1 @MaDKG = MaDKG
    FROM dbo.DANGKYGOI
    WHERE MaHV = N'HV0001'
      AND MaGoi IN (SELECT MaGoi FROM dbo.GOIPT)
      AND TrangThai = N'Đang hoạt động'
      AND NgayHetHan > CAST(SYSDATETIME() AS DATE);

    DECLARE @Lot7 DATETIME2 = DATEADD(DAY, 6, CAST(SYSDATETIME() AS DATE));
    SET @Lot7 = DATEADD(HOUR, 10, @Lot7);

    DECLARE @KQ7 TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
    INSERT INTO @KQ7
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001',
        @NgayGioTap = @Lot7, @ThoiLuongPhut = 60;

    DECLARE @MaLH7 CHAR(10) = (SELECT MaLH FROM @KQ7);
    -- Giả lập buổi tập đã diễn ra (RB30): lùi lịch về quá khứ
    UPDATE dbo.LICHHENPT SET NgayGioTap = DATEADD(DAY, -14, NgayGioTap) WHERE MaLH = @MaLH7;

    -- Xác nhận trong transaction ngoài
    DECLARE @KQ_XacNhan7 TABLE (MaLH CHAR(10), MaDKG CHAR(10), SoBuoiConLaiMoi INT, DiemDanhGia TINYINT);
    INSERT INTO @KQ_XacNhan7
    EXEC dbo.sp_XacNhanHoanTap @MaLH = @MaLH7, @DiemDanhGia = 5;

    IF @@TRANCOUNT <> 1 OR XACT_STATE() <> 1
        THROW 59999, N'Case 7: SP phải không commit transaction ngoài.', 1;

    ROLLBACK TRANSACTION;
    PRINT N'Case 7 PASS: Transaction ngoài + xác nhận hợp lệ -> SP không commit, @@TRANCOUNT=1, XACT_STATE=1.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 8: Không transaction ngoài + xác nhận hợp lệ -> SP tự commit, @@TRANCOUNT=0
-- =====================================================================
BEGIN TRY
    DECLARE @MaDKG CHAR(10);
    SELECT TOP 1 @MaDKG = MaDKG
    FROM dbo.DANGKYGOI
    WHERE MaHV = N'HV0001'
      AND MaGoi IN (SELECT MaGoi FROM dbo.GOIPT)
      AND TrangThai = N'Đang hoạt động'
      AND NgayHetHan > CAST(SYSDATETIME() AS DATE);

    DECLARE @Lot8 DATETIME2 = DATEADD(DAY, 7, CAST(SYSDATETIME() AS DATE));
    SET @Lot8 = DATEADD(HOUR, 16, @Lot8);

    DECLARE @KQ8 TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
    BEGIN TRANSACTION;
    INSERT INTO @KQ8
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001',
        @NgayGioTap = @Lot8, @ThoiLuongPhut = 60;
    COMMIT TRANSACTION;

    DECLARE @MaLH8 CHAR(10) = (SELECT MaLH FROM @KQ8);
    -- Giả lập buổi tập đã diễn ra (RB30): lùi lịch về quá khứ
    UPDATE dbo.LICHHENPT SET NgayGioTap = DATEADD(DAY, -14, NgayGioTap) WHERE MaLH = @MaLH8;

    BEGIN TRY
        EXEC dbo.sp_XacNhanHoanTap @MaLH = @MaLH8, @DiemDanhGia = 5;
        IF @@TRANCOUNT <> 0 OR XACT_STATE() <> 0
            THROW 59999, N'Case 8: SP phải tự commit và để @@TRANCOUNT=0/XACT_STATE=0.', 1;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH;

    -- Dọn dọn lịch đã xác nhận
    DELETE FROM dbo.LICHHENPT WHERE MaLH = @MaLH8;
    PRINT N'Case 8 PASS: Không transaction ngoài + xác nhận hợp lệ -> SP tự commit, @@TRANCOUNT=0/XACT_STATE=0.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Case 9: Lỗi làm transaction doomed (trigger THROW) khi không có transaction ngoài
--         -> SP phải ném lại đúng lỗi gốc cho caller, không được "nuốt" lỗi.
--         (Dùng trigger tạm trg_TEST_TuChoiHoanTap, xóa ngay sau case.)
-- =====================================================================
IF OBJECT_ID(N'dbo.trg_TEST_TuChoiHoanTap', N'TR') IS NOT NULL DROP TRIGGER dbo.trg_TEST_TuChoiHoanTap;
GO
CREATE TRIGGER dbo.trg_TEST_TuChoiHoanTap ON dbo.LICHHENPT AFTER UPDATE
AS
BEGIN
    IF EXISTS (SELECT 1 FROM inserted WHERE TrangThai = N'Đã hoàn thành')
        THROW 59123, N'Trigger test từ chối xác nhận hoàn tập.', 1;
END;
GO
BEGIN TRY
    DECLARE @MaDKG CHAR(10);
    SELECT TOP 1 @MaDKG = MaDKG
    FROM dbo.DANGKYGOI
    WHERE MaHV = N'HV0001'
      AND MaGoi IN (SELECT MaGoi FROM dbo.GOIPT)
      AND TrangThai = N'Đang hoạt động'
      AND NgayHetHan > CAST(SYSDATETIME() AS DATE);

    DECLARE @Lot9 DATETIME2 = DATEADD(HOUR, 17, CAST(DATEADD(DAY, 8, CAST(SYSDATETIME() AS DATE)) AS DATETIME2));
    DECLARE @KQ9 TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
    INSERT INTO @KQ9
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001',
        @NgayGioTap = @Lot9, @ThoiLuongPhut = 60;
    DECLARE @MaLH9 CHAR(10) = (SELECT MaLH FROM @KQ9);
    -- Giả lập buổi tập đã diễn ra (RB30): lùi lịch về quá khứ
    UPDATE dbo.LICHHENPT SET NgayGioTap = DATEADD(DAY, -14, NgayGioTap) WHERE MaLH = @MaLH9;
    DECLARE @SoBuoiTruoc9 INT = (SELECT SoBuoiConLai FROM dbo.DANGKYGOI WHERE MaDKG = @MaDKG);
    DECLARE @Loi9 INT = 0;

    BEGIN TRY
        EXEC dbo.sp_XacNhanHoanTap @MaLH = @MaLH9, @DiemDanhGia = 5;
    END TRY
    BEGIN CATCH
        SET @Loi9 = ERROR_NUMBER();
    END CATCH;

    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

    IF @Loi9 <> 59123
        THROW 59997, N'Case 9: SP không ném lại lỗi gốc (59123) khi transaction doomed.', 1;
    IF (SELECT TrangThai FROM dbo.LICHHENPT WHERE MaLH = @MaLH9) <> N'Đã đặt'
       OR (SELECT SoBuoiConLai FROM dbo.DANGKYGOI WHERE MaDKG = @MaDKG) <> @SoBuoiTruoc9
        THROW 59998, N'Case 9: Dữ liệu bị thay đổi dù SP báo lỗi.', 1;

    DELETE FROM dbo.LICHHENPT WHERE MaLH = @MaLH9;
    PRINT N'Case 9 PASS: Transaction doomed -> SP ném lại lỗi gốc 59123, dữ liệu không đổi.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    DROP TRIGGER IF EXISTS dbo.trg_TEST_TuChoiHoanTap;
    THROW;
END CATCH;
GO
DROP TRIGGER IF EXISTS dbo.trg_TEST_TuChoiHoanTap;
GO

-- =====================================================================
-- Case 10: Buổi tập chưa diễn ra -> 63005 (RB30), không trừ buổi
-- =====================================================================
BEGIN TRANSACTION;
BEGIN TRY
    DECLARE @MaDKG CHAR(10);
    SELECT TOP 1 @MaDKG = MaDKG
    FROM dbo.DANGKYGOI
    WHERE MaHV = N'HV0001'
      AND MaGoi IN (SELECT MaGoi FROM dbo.GOIPT)
      AND TrangThai = N'Đang hoạt động'
      AND NgayHetHan > CAST(SYSDATETIME() AS DATE);

    DECLARE @Lot10 DATETIME2 = DATEADD(HOUR, 15, CAST(DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE)) AS DATETIME2));
    DECLARE @KQ10 TABLE (MaLH CHAR(10), MaDKG CHAR(10), MaPT CHAR(10), MaCN CHAR(5), NgayGioTap DATETIME2, TrangThai NVARCHAR(20));
    INSERT INTO @KQ10
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG, @MaPT = N'NV0001', @MaCN = N'CN001',
        @NgayGioTap = @Lot10, @ThoiLuongPhut = 60;

    DECLARE @MaLH10 CHAR(10) = (SELECT MaLH FROM @KQ10);
    DECLARE @SoBuoiTruoc10 INT = (SELECT SoBuoiConLai FROM dbo.DANGKYGOI WHERE MaDKG = @MaDKG);

    BEGIN TRY
        EXEC dbo.sp_XacNhanHoanTap @MaLH = @MaLH10, @DiemDanhGia = 5;
        THROW 59997, N'Case 10: Kỳ vọng lỗi 63005 nhưng SP đã thành công.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 63005 THROW;
        IF (SELECT TrangThai FROM dbo.LICHHENPT WHERE MaLH = @MaLH10) <> N'Đã đặt'
           OR (SELECT SoBuoiConLai FROM dbo.DANGKYGOI WHERE MaDKG = @MaDKG) <> @SoBuoiTruoc10
            THROW 59998, N'Case 10: Dữ liệu bị thay đổi dù lỗi.', 1;
    END CATCH;

    ROLLBACK TRANSACTION;
    PRINT N'Case 10 PASS: Buổi tập chưa diễn ra -> 63005, không trừ buổi.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- Dọn dọn SETUP fixture
-- =====================================================================
DELETE FROM dbo.LICHHENPT WHERE MaDKG IN (SELECT MaDKG FROM dbo.DANGKYGOI WHERE MaHV = N'HV0001' AND MaGoi = N'GV007');
DELETE FROM dbo.DANGKYGOI WHERE MaHV = N'HV0001' AND MaGoi = N'GV007';
DELETE FROM dbo.CHITIETBANHANG WHERE MaHD IN (SELECT MaHD FROM dbo.HOADON WHERE MaHV = N'HV0001');
DELETE FROM dbo.HOADON WHERE MaHV = N'HV0001';

-- =====================================================================
-- Kiểm tra cuối: baseline
-- =====================================================================
IF (SELECT COUNT(*) FROM dbo.LICHHENPT) <> (SELECT LH FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.DANGKYGOI) <> (SELECT DKG FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.HOADON) <> (SELECT HD FROM #Baseline)
   OR (SELECT COUNT(*) FROM dbo.CHITIETBANHANG) <> (SELECT CT FROM #Baseline)
    THROW 59999, N'Kết quả: dữ liệu không trở về baseline sau test.', 1;

PRINT N'FINAL PASS: Test sp_XacNhanHoanTap đã chạy; dữ liệu về baseline.';
GO