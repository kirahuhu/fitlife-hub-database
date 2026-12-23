-- =====================================================================
-- File: 27_sp_HoiVien_CRUD.sql
-- Mục tiêu: Quy trình 3 "Quản lý và Đăng ký Hội viên" - thêm, cập nhật,
--           ngưng hồ sơ hội viên (web gọi qua SP, không ghi bảng trực tiếp).
-- Database: FitLifeHub (SQL Server 2022+)
-- RB Mapping: RB01 (mã duy nhất; họ tên, SĐT không trống)
--             RB02 (SĐT, CCCD, mã thẻ không trùng hội viên khác)
--             RB03 (hạng trong miền Silver/Gold/Platinum)
--             RB04 (hội viên mới: DiemLoyalty = 0, ChiTieuNam = 0; dữ liệu
--                   tổng hợp không sửa từ ngoài)
-- Mã lỗi: 67001-67008
--   67001 Họ tên hoặc số điện thoại trống (RB01)
--   67002 Thiếu CCCD, ngày sinh hoặc mã thẻ
--   67003 Sai định dạng / miền giá trị
--   67004 Số điện thoại đã thuộc hội viên khác (RB02)
--   67005 CCCD đã thuộc hội viên khác (RB02)
--   67006 Mã thẻ đã thuộc hội viên khác (RB02)
--   67007 Hội viên không tồn tại
--   67008 Không cấp được mã hội viên mới
-- =====================================================================
-- Ghi chú:
--   - Mỗi SP chỉ có 1 lệnh ghi (INSERT hoặc UPDATE 1 dòng) nên tự nguyên tử,
--     không cần transaction riêng. Kiểm tra trùng trước để báo đúng mã lỗi;
--     nếu 2 phiên cùng ghi một giá trị thì UNIQUE (UK_HOIVIEN_*) chặn và SP
--     đổi lỗi 2627/2601 sang 67004-67006.
--   - Không xóa cứng: hội viên còn hóa đơn, check-in, gói (quy trình 3:
--     "không làm mất lịch sử giao dịch") -> sp_NgungHoiVien chỉ đổi TrangThai.
--   - Mã mới: 'HV' + 8 chữ số, mã thẻ mặc định 'MT' + 10 chữ số, cùng số thứ
--     tự lấy từ dbo.Seq_MaHV (sequence bắt đầu sau số lớn nhất đang có).
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

-- =====================================================================
-- 1. Sequence cấp mã hội viên
-- =====================================================================
IF OBJECT_ID(N'dbo.Seq_MaHV', N'SO') IS NULL
BEGIN
    DECLARE @BatDau BIGINT = 1 + ISNULL((
        SELECT MAX(x.So)
        FROM (
            SELECT TRY_CAST(SUBSTRING(MaHV, 3, 8) AS BIGINT) AS So
            FROM dbo.HOIVIEN WHERE MaHV LIKE 'HV[0-9]%'
            UNION ALL
            SELECT TRY_CAST(SUBSTRING(MaThe, 3, 18) AS BIGINT)
            FROM dbo.HOIVIEN WHERE MaThe LIKE 'MT[0-9]%'
        ) AS x
        WHERE x.So < 99999999), 0);

    DECLARE @Lenh NVARCHAR(400) =
        N'CREATE SEQUENCE dbo.Seq_MaHV AS INT START WITH ' + CAST(@BatDau AS NVARCHAR(20)) +
        N' INCREMENT BY 1 MINVALUE 1 MAXVALUE 99999999 NO CYCLE CACHE 50;';
    EXEC sys.sp_executesql @Lenh;
    PRINT CONCAT(N'Đã tạo sequence dbo.Seq_MaHV, bắt đầu từ ', @BatDau, N'.');
END
GO

-- =====================================================================
-- 2. sp_ThemHoiVien - đăng ký hội viên mới
-- =====================================================================
CREATE OR ALTER PROCEDURE dbo.sp_ThemHoiVien
    @HoTen    NVARCHAR(100),
    @SoDT     VARCHAR(10),
    @CCCD     CHAR(12),
    @NgaySinh DATE,
    @Email    VARCHAR(100) = NULL,
    @GioiTinh NVARCHAR(5)  = NULL,
    @MaThe    VARCHAR(20)  = NULL    -- NULL = hệ thống cấp mã thẻ
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT OFF;

    DECLARE @HomNay DATE = CAST(SYSDATETIME() AS DATE),
            @So INT,
            @Lan INT = 0,
            @MaHV CHAR(10),
            @MaTheMoi VARCHAR(20),
            @HangTV VARCHAR(10),
            @Loi INT, @ThongBao NVARCHAR(4000);

    SET @HoTen    = NULLIF(LTRIM(RTRIM(@HoTen)), N'');
    SET @SoDT     = NULLIF(LTRIM(RTRIM(@SoDT)), '');
    SET @CCCD     = NULLIF(LTRIM(RTRIM(@CCCD)), '');
    SET @Email    = NULLIF(LTRIM(RTRIM(@Email)), '');
    SET @GioiTinh = NULLIF(LTRIM(RTRIM(@GioiTinh)), N'');
    SET @MaThe    = NULLIF(LTRIM(RTRIM(@MaThe)), '');

    BEGIN TRY
        -- RB01
        IF @HoTen IS NULL OR @SoDT IS NULL
            THROW 67001, N'Họ tên và số điện thoại không được để trống.', 1;
        IF @CCCD IS NULL OR @NgaySinh IS NULL
            THROW 67002, N'Phải nhập CCCD và ngày sinh.', 1;

        -- Định dạng (cùng điều kiện với CHECK trong 03_Constraints.sql)
        IF @SoDT NOT LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
            THROW 67003, N'Số điện thoại phải gồm đúng 10 chữ số.', 1;
        IF RTRIM(@CCCD) NOT LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
            THROW 67003, N'CCCD phải gồm đúng 12 chữ số.', 1;
        IF @Email IS NOT NULL AND @Email NOT LIKE '%@%'
            THROW 67003, N'Email không hợp lệ (thiếu @).', 1;
        IF @GioiTinh IS NOT NULL AND @GioiTinh NOT IN (N'Nam', N'Nữ', N'Khác')
            THROW 67003, N'Giới tính chỉ nhận Nam, Nữ hoặc Khác.', 1;
        IF @NgaySinh >= @HomNay
            THROW 67003, N'Ngày sinh phải trước ngày đăng ký.', 1;

        -- RB02
        IF EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE SoDT = @SoDT)
            THROW 67004, N'Số điện thoại đã thuộc về hội viên khác.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE CCCD = @CCCD)
            THROW 67005, N'CCCD đã thuộc về hội viên khác.', 1;
        IF @MaThe IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaThe = @MaThe)
            THROW 67006, N'Mã thẻ đã thuộc về hội viên khác.', 1;

        -- RB01: cấp mã mới chưa dùng (bỏ qua số đã bị nhập tay chiếm)
        WHILE 1 = 1
        BEGIN
            SET @Lan += 1;
            IF @Lan > 20
                THROW 67008, N'Không cấp được mã hội viên mới.', 1;

            SET @So = NEXT VALUE FOR dbo.Seq_MaHV;
            SET @MaHV = 'HV' + RIGHT('00000000' + CAST(@So AS VARCHAR(8)), 8);
            SET @MaTheMoi = ISNULL(@MaThe, 'MT' + RIGHT('0000000000' + CAST(@So AS VARCHAR(10)), 10));

            IF NOT EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = @MaHV)
               AND (@MaThe IS NOT NULL OR NOT EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaThe = @MaTheMoi))
                BREAK;
        END

        -- RB03, RB04: hội viên mới chưa có hóa đơn -> chi tiêu 0, hạng theo ngưỡng thấp nhất
        SELECT @HangTV = HangTV FROM dbo.fn_GetHangTVByChiTieu(0);
        SET @HangTV = ISNULL(@HangTV, 'Silver');

        INSERT INTO dbo.HOIVIEN
            (MaHV, HoTen, SoDT, Email, CCCD, GioiTinh, NgaySinh, NgayDangKy,
             TrangThai, MaThe, HangTV, DiemLoyalty, ChiTieuNam)
        VALUES
            (@MaHV, @HoTen, @SoDT, @Email, @CCCD, @GioiTinh, @NgaySinh, @HomNay,
             N'Đang hoạt động', @MaTheMoi, @HangTV, 0, 0);

        SELECT MaHV, HoTen, SoDT, Email, CCCD, GioiTinh, NgaySinh, NgayDangKy,
               TrangThai, MaThe, HangTV, DiemLoyalty, ChiTieuNam
        FROM dbo.HOIVIEN
        WHERE MaHV = @MaHV;
    END TRY
    BEGIN CATCH
        SET @Loi = ERROR_NUMBER();
        SET @ThongBao = ERROR_MESSAGE();
        IF @Loi IN (2601, 2627)
        BEGIN
            IF @ThongBao LIKE N'%UK_HOIVIEN_SoDT%'
                THROW 67004, N'Số điện thoại đã thuộc về hội viên khác.', 1;
            IF @ThongBao LIKE N'%UK_HOIVIEN_CCCD%'
                THROW 67005, N'CCCD đã thuộc về hội viên khác.', 1;
            IF @ThongBao LIKE N'%UK_HOIVIEN_MaThe%'
                THROW 67006, N'Mã thẻ đã thuộc về hội viên khác.', 1;
        END;
        THROW;
    END CATCH;
END;
GO

-- =====================================================================
-- 3. sp_CapNhatHoiVien - sửa thông tin cá nhân / trạng thái hồ sơ
--    Tham số NULL = giữ nguyên. Email hoặc GioiTinh truyền '' = xóa giá trị.
--    Không có tham số cho DiemLoyalty, ChiTieuNam, HangTV (RB04: chỉ thay
--    đổi qua thanh toán và job xét hạng), MaHV, NgayDangKy.
-- =====================================================================
CREATE OR ALTER PROCEDURE dbo.sp_CapNhatHoiVien
    @MaHV      CHAR(10),
    @HoTen     NVARCHAR(100) = NULL,
    @SoDT      VARCHAR(10)   = NULL,
    @Email     VARCHAR(100)  = NULL,
    @CCCD      CHAR(12)      = NULL,
    @GioiTinh  NVARCHAR(5)   = NULL,
    @NgaySinh  DATE          = NULL,
    @MaThe     VARCHAR(20)   = NULL,
    @TrangThai NVARCHAR(20)  = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT OFF;

    DECLARE @NgayDangKy DATE,
            @Loi INT, @ThongBao NVARCHAR(4000);

    -- Chuỗi rỗng: HoTen/SoDT/CCCD/MaThe -> báo lỗi; Email/GioiTinh -> xóa.
    SET @HoTen     = LTRIM(RTRIM(@HoTen));
    SET @SoDT      = LTRIM(RTRIM(@SoDT));
    SET @CCCD      = LTRIM(RTRIM(@CCCD));
    SET @MaThe     = LTRIM(RTRIM(@MaThe));
    SET @Email     = LTRIM(RTRIM(@Email));
    SET @GioiTinh  = LTRIM(RTRIM(@GioiTinh));
    SET @TrangThai = LTRIM(RTRIM(@TrangThai));

    BEGIN TRY
        SELECT @NgayDangKy = NgayDangKy FROM dbo.HOIVIEN WHERE MaHV = @MaHV;
        IF @@ROWCOUNT = 0
            THROW 67007, N'Hội viên không tồn tại.', 1;

        -- RB01
        IF @HoTen = N'' OR @SoDT = ''
            THROW 67001, N'Họ tên và số điện thoại không được để trống.', 1;
        IF @CCCD = '' OR @MaThe = ''
            THROW 67002, N'CCCD và mã thẻ không được để trống.', 1;

        -- Định dạng
        IF @SoDT IS NOT NULL AND @SoDT NOT LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
            THROW 67003, N'Số điện thoại phải gồm đúng 10 chữ số.', 1;
        IF @CCCD IS NOT NULL AND RTRIM(@CCCD) NOT LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
            THROW 67003, N'CCCD phải gồm đúng 12 chữ số.', 1;
        IF @Email <> '' AND @Email NOT LIKE '%@%'
            THROW 67003, N'Email không hợp lệ (thiếu @).', 1;
        IF @GioiTinh <> N'' AND @GioiTinh NOT IN (N'Nam', N'Nữ', N'Khác')
            THROW 67003, N'Giới tính chỉ nhận Nam, Nữ hoặc Khác.', 1;
        IF @NgaySinh IS NOT NULL AND @NgaySinh >= @NgayDangKy
            THROW 67003, N'Ngày sinh phải trước ngày đăng ký.', 1;
        IF @TrangThai IS NOT NULL AND @TrangThai NOT IN (N'Đang hoạt động', N'Ngưng hoạt động')
            THROW 67003, N'Trạng thái chỉ nhận Đang hoạt động hoặc Ngưng hoạt động.', 1;

        -- RB02: không đổi thành giá trị đã thuộc hội viên khác
        IF @SoDT IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE SoDT = @SoDT AND MaHV <> @MaHV)
            THROW 67004, N'Số điện thoại đã thuộc về hội viên khác.', 1;
        IF @CCCD IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE CCCD = @CCCD AND MaHV <> @MaHV)
            THROW 67005, N'CCCD đã thuộc về hội viên khác.', 1;
        IF @MaThe IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaThe = @MaThe AND MaHV <> @MaHV)
            THROW 67006, N'Mã thẻ đã thuộc về hội viên khác.', 1;

        UPDATE dbo.HOIVIEN
        SET HoTen     = ISNULL(@HoTen, HoTen),
            SoDT      = ISNULL(@SoDT, SoDT),
            CCCD      = ISNULL(@CCCD, CCCD),
            MaThe     = ISNULL(@MaThe, MaThe),
            Email     = CASE WHEN @Email IS NULL THEN Email
                             WHEN @Email = '' THEN NULL ELSE @Email END,
            GioiTinh  = CASE WHEN @GioiTinh IS NULL THEN GioiTinh
                             WHEN @GioiTinh = N'' THEN NULL ELSE @GioiTinh END,
            NgaySinh  = ISNULL(@NgaySinh, NgaySinh),
            TrangThai = ISNULL(@TrangThai, TrangThai)
        WHERE MaHV = @MaHV;

        SELECT MaHV, HoTen, SoDT, Email, CCCD, GioiTinh, NgaySinh, NgayDangKy,
               TrangThai, MaThe, HangTV, DiemLoyalty, ChiTieuNam
        FROM dbo.HOIVIEN
        WHERE MaHV = @MaHV;
    END TRY
    BEGIN CATCH
        SET @Loi = ERROR_NUMBER();
        SET @ThongBao = ERROR_MESSAGE();
        IF @Loi IN (2601, 2627)
        BEGIN
            IF @ThongBao LIKE N'%UK_HOIVIEN_SoDT%'
                THROW 67004, N'Số điện thoại đã thuộc về hội viên khác.', 1;
            IF @ThongBao LIKE N'%UK_HOIVIEN_CCCD%'
                THROW 67005, N'CCCD đã thuộc về hội viên khác.', 1;
            IF @ThongBao LIKE N'%UK_HOIVIEN_MaThe%'
                THROW 67006, N'Mã thẻ đã thuộc về hội viên khác.', 1;
        END;
        THROW;
    END CATCH;
END;
GO

-- =====================================================================
-- 4. sp_NgungHoiVien - "xóa" hội viên = chuyển Ngưng hoạt động (xóa mềm)
--    Gọi lại lần nữa không lỗi (DaNgungTruocDo = 1).
-- =====================================================================
CREATE OR ALTER PROCEDURE dbo.sp_NgungHoiVien
    @MaHV CHAR(10)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT OFF;

    DECLARE @SoDong INT;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHV = @MaHV)
            THROW 67007, N'Hội viên không tồn tại.', 1;

        UPDATE dbo.HOIVIEN
        SET TrangThai = N'Ngưng hoạt động'
        WHERE MaHV = @MaHV
          AND TrangThai <> N'Ngưng hoạt động';
        SET @SoDong = @@ROWCOUNT;

        SELECT MaHV, TrangThai,
               CAST(CASE WHEN @SoDong = 0 THEN 1 ELSE 0 END AS BIT) AS DaNgungTruocDo
        FROM dbo.HOIVIEN
        WHERE MaHV = @MaHV;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH;
END;
GO

PRINT N'[OK] 27_sp_HoiVien_CRUD (RB01-RB04).';
GO
