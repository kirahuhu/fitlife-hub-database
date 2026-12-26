-- =============================================
-- File: 02_CreateTables.sql
-- Mục tiêu: Tạo 16 bảng chính thức theo thiết kế mức vật lý
-- Thứ tự chạy: 3/7
-- AN TOÀN:
--   - Không DROP TABLE, không tự động CREATE lại bảng đang tồn tại.
--   - Nếu bảng đã tồn tại, kiểm tra cấu trúc (tên cột, kiểu, độ dài,
--     precision/scale, NULL/NOT NULL, IDENTITY, cột khóa) và THROW
--     lỗi cụ thể nếu lệch. Xử lý riêng, không tự tạo lại.
--   - Bảng chưa tồn tại -> CREATE.
-- Lưu ý: Chỉ định nghĩa cột, IDENTITY, DEFAULT.
--        PK, FK, UNIQUE, CHECK được bổ sung trong 03_Constraints.sql.
-- =============================================

USE FitLifeHub;
GO

-- =============================================
-- Bước 0: Xác minh cấu trúc các bảng ĐÃ tồn tại (nếu có)
-- Dùng INFORMATION_SCHEMA.COLUMNS (độ dài logic, precision/scale, nullability)
-- và COLUMNPROPERTY cho IDENTITY.
-- - CharLen: độ dài logic ký tự (NVARCHAR(100) -> 100).
-- - NumPrec/NumScale: cho INT/BIGINT/DECIMAL/TINYINT (bit/date/time/datetime2
--   không so sánh precision để tránh khác biệt phiên bản; chỉ so kiểu + NULL).
-- =============================================
DECLARE @expected TABLE (
    [Table]     NVARCHAR(128),
    [Col]       NVARCHAR(128),
    [DataType]  NVARCHAR(128),
    [CharLen]   INT,
    [NumPrec]   INT,
    [NumScale]  INT,
    [Nullable]  BIT,
    [IsIdentity] BIT
);

INSERT @expected ([Table],[Col],[DataType],[CharLen],[NumPrec],[NumScale],[Nullable],[IsIdentity]) VALUES
-- HOIVIEN
(N'HOIVIEN',N'MaHV',N'char',10,NULL,NULL,0,0),
(N'HOIVIEN',N'HoTen',N'nvarchar',100,NULL,NULL,0,0),
(N'HOIVIEN',N'SoDT',N'varchar',10,NULL,NULL,0,0),
(N'HOIVIEN',N'Email',N'varchar',100,NULL,NULL,1,0),
(N'HOIVIEN',N'CCCD',N'char',12,NULL,NULL,0,0),
(N'HOIVIEN',N'GioiTinh',N'nvarchar',5,NULL,NULL,1,0),
(N'HOIVIEN',N'NgaySinh',N'date',NULL,NULL,NULL,0,0),
(N'HOIVIEN',N'NgayDangKy',N'date',NULL,NULL,NULL,0,0),
(N'HOIVIEN',N'TrangThai',N'nvarchar',20,NULL,NULL,0,0),
(N'HOIVIEN',N'MaThe',N'varchar',20,NULL,NULL,0,0),
(N'HOIVIEN',N'HangTV',N'varchar',10,NULL,NULL,0,0),
(N'HOIVIEN',N'DiemLoyalty',N'int',NULL,10,0,0,0),
(N'HOIVIEN',N'ChiTieuNam',N'decimal',NULL,15,0,0,0),
-- DANGKYGOI
(N'DANGKYGOI',N'MaDKG',N'char',10,NULL,NULL,0,0),
(N'DANGKYGOI',N'MaHV',N'char',10,NULL,NULL,0,0),
(N'DANGKYGOI',N'MaGoi',N'char',10,NULL,NULL,0,0),
(N'DANGKYGOI',N'MaHD',N'char',10,NULL,NULL,0,0),
(N'DANGKYGOI',N'NgayBD',N'date',NULL,NULL,NULL,0,0),
(N'DANGKYGOI',N'NgayHetHan',N'date',NULL,NULL,NULL,0,0),
(N'DANGKYGOI',N'SoBuoiConLai',N'int',NULL,10,0,1,0),
(N'DANGKYGOI',N'GiaBan',N'decimal',NULL,12,0,0,0),
(N'DANGKYGOI',N'TrangThai',N'nvarchar',20,NULL,NULL,0,0),
-- CHECKIN
(N'CHECKIN',N'MaCheckIn',N'bigint',NULL,19,0,0,1),
(N'CHECKIN',N'MaHV',N'char',10,NULL,NULL,0,0),
(N'CHECKIN',N'MaCN',N'char',5,NULL,NULL,0,0),
(N'CHECKIN',N'TGVao',N'datetime2',NULL,NULL,NULL,0,0),
(N'CHECKIN',N'TGRa',N'datetime2',NULL,NULL,NULL,1,0),
(N'CHECKIN',N'CuaKiemSoat',N'varchar',10,NULL,NULL,0,0),
-- LICHHENPT
(N'LICHHENPT',N'MaLH',N'char',10,NULL,NULL,0,0),
(N'LICHHENPT',N'MaDKG',N'char',10,NULL,NULL,0,0),
(N'LICHHENPT',N'MaPT',N'char',10,NULL,NULL,0,0),
(N'LICHHENPT',N'MaCN',N'char',5,NULL,NULL,0,0),
(N'LICHHENPT',N'NgayGioTap',N'datetime2',NULL,NULL,NULL,0,0),
(N'LICHHENPT',N'TrangThai',N'nvarchar',20,NULL,NULL,0,0),
(N'LICHHENPT',N'DiemDanhGia',N'tinyint',NULL,3,0,1,0),
-- HOADON
(N'HOADON',N'MaHD',N'char',10,NULL,NULL,0,0),
(N'HOADON',N'MaHV',N'char',10,NULL,NULL,0,0),
(N'HOADON',N'MaNV',N'char',10,NULL,NULL,0,0),
(N'HOADON',N'MaCN',N'char',5,NULL,NULL,0,0),
(N'HOADON',N'NgayLap',N'datetime2',NULL,NULL,NULL,0,0),
(N'HOADON',N'GiamGia',N'decimal',NULL,12,0,0,0),
(N'HOADON',N'HinhThucTT',N'nvarchar',20,NULL,NULL,1,0),
(N'HOADON',N'TongTien',N'decimal',NULL,15,0,0,0),
(N'HOADON',N'TrangThai',N'nvarchar',20,NULL,NULL,0,0),
(N'HOADON',N'DaTruKho',N'bit',NULL,NULL,NULL,0,0),
-- CHITIETBANHANG
(N'CHITIETBANHANG',N'MaCTBH',N'bigint',NULL,19,0,0,1),
(N'CHITIETBANHANG',N'MaHD',N'char',10,NULL,NULL,0,0),
(N'CHITIETBANHANG',N'MaSP',N'char',10,NULL,NULL,1,0),
(N'CHITIETBANHANG',N'MaGoi',N'char',10,NULL,NULL,1,0),
(N'CHITIETBANHANG',N'SoLuong',N'int',NULL,10,0,0,0),
(N'CHITIETBANHANG',N'DonGia',N'decimal',NULL,12,0,0,0),
-- SANPHAM
(N'SANPHAM',N'MaSP',N'char',10,NULL,NULL,0,0),
(N'SANPHAM',N'TenSP',N'nvarchar',100,NULL,NULL,0,0),
(N'SANPHAM',N'LoaiSP',N'nvarchar',50,NULL,NULL,0,0),
(N'SANPHAM',N'GiaBan',N'decimal',NULL,12,0,0,0),
(N'SANPHAM',N'TrangThaiKD',N'nvarchar',20,NULL,NULL,0,0),
-- TONKHO
(N'TONKHO',N'MaCN',N'char',5,NULL,NULL,0,0),
(N'TONKHO',N'MaSP',N'char',10,NULL,NULL,0,0),
(N'TONKHO',N'SoLuongTon',N'int',NULL,10,0,0,0),
(N'TONKHO',N'NguongTonToiThieu',N'int',NULL,10,0,0,0),
(N'TONKHO',N'DaCanhBaoTonThap',N'bit',NULL,NULL,NULL,0,0),
-- CHINHANH
(N'CHINHANH',N'MaCN',N'char',5,NULL,NULL,0,0),
(N'CHINHANH',N'TenCN',N'nvarchar',100,NULL,NULL,0,0),
(N'CHINHANH',N'DiaChi',N'nvarchar',200,NULL,NULL,0,0),
(N'CHINHANH',N'SoDT',N'varchar',10,NULL,NULL,0,0),
(N'CHINHANH',N'GioMo',N'time',NULL,NULL,NULL,0,0),
(N'CHINHANH',N'GioDong',N'time',NULL,NULL,NULL,0,0),
(N'CHINHANH',N'TrangThai',N'nvarchar',20,NULL,NULL,0,0),
-- CHINHANH_TIENICH
(N'CHINHANH_TIENICH',N'MaCN',N'char',5,NULL,NULL,0,0),
(N'CHINHANH_TIENICH',N'TienIch',N'nvarchar',30,NULL,NULL,0,0),
(N'CHINHANH_TIENICH',N'TrangThai',N'nvarchar',20,NULL,NULL,0,0),
-- GOIDICHVU
(N'GOIDICHVU',N'MaGoi',N'char',10,NULL,NULL,0,0),
(N'GOIDICHVU',N'TenGoi',N'nvarchar',100,NULL,NULL,0,0),
(N'GOIDICHVU',N'LoaiGoi',N'nvarchar',20,NULL,NULL,0,0),
(N'GOIDICHVU',N'ThoiHan',N'int',NULL,10,0,0,0),
(N'GOIDICHVU',N'GiaTien',N'decimal',NULL,12,0,0,0),
(N'GOIDICHVU',N'TrangThaiKD',N'nvarchar',20,NULL,NULL,0,0),
-- GOIPT
(N'GOIPT',N'MaGoi',N'char',10,NULL,NULL,0,0),
(N'GOIPT',N'SoBuoiPT',N'int',NULL,10,0,0,0),
-- NHANVIEN
(N'NHANVIEN',N'MaNV',N'char',10,NULL,NULL,0,0),
(N'NHANVIEN',N'HoTen',N'nvarchar',100,NULL,NULL,0,0),
(N'NHANVIEN',N'SoDT',N'varchar',10,NULL,NULL,0,0),
(N'NHANVIEN',N'ChucVu',N'nvarchar',30,NULL,NULL,0,0),
(N'NHANVIEN',N'LuongCoBan',N'decimal',NULL,12,0,0,0),
-- HLV
(N'HLV',N'MaNV',N'char',10,NULL,NULL,0,0),
(N'HLV',N'ChuyenMon',N'nvarchar',100,NULL,NULL,0,0),
(N'HLV',N'TyLeHoaHong',N'decimal',NULL,5,2,0,0),
-- QUANLYCN
(N'QUANLYCN',N'MaNV',N'char',10,NULL,NULL,0,0),
(N'QUANLYCN',N'MaCN',N'char',5,NULL,NULL,0,0),
-- CONGTAC
(N'CONGTAC',N'MaNV',N'char',10,NULL,NULL,0,0),
(N'CONGTAC',N'MaCN',N'char',5,NULL,NULL,0,0),
(N'CONGTAC',N'NgayBD',N'date',NULL,NULL,NULL,0,0),
(N'CONGTAC',N'NgayKT',N'date',NULL,NULL,NULL,1,0),
(N'CONGTAC',N'LoaiPhanCong',N'nvarchar',20,NULL,NULL,0,0);

-- 1) Cột kỳ vọng phải tồn tại với đúng kiểu/độ dài/precision-scale/nullability
IF EXISTS (
    SELECT 1
    FROM @expected e
    JOIN sys.tables t ON t.name = e.[Table] AND t.schema_id = SCHEMA_ID(N'dbo')
    LEFT JOIN INFORMATION_SCHEMA.COLUMNS c
           ON c.TABLE_SCHEMA = N'dbo' AND c.TABLE_NAME = e.[Table] AND c.COLUMN_NAME = e.[Col]
    WHERE c.COLUMN_NAME IS NULL
       OR c.DATA_TYPE <> e.[DataType]
       OR (e.[CharLen] IS NOT NULL AND c.CHARACTER_MAXIMUM_LENGTH <> e.[CharLen])
       OR (e.[NumPrec] IS NOT NULL AND (c.NUMERIC_PRECISION <> e.[NumPrec] OR c.NUMERIC_SCALE <> e.[NumScale]))
       OR c.IS_NULLABLE <> CASE WHEN e.[Nullable] = 1 THEN N'YES' ELSE N'NO' END
)
    THROW 50100, N'Cấu trúc bảng không khớp: có cột kỳ vọng bị thiếu hoặc sai kiểu/độ dài/precision/nullability. Xem chi tiết bằng truy vấn chẩn đoán; KHÔNG tự động tạo lại. Xử lý riêng.', 1;

-- 2) Cột IDENTITY đúng (MaCheckIn, MaCTBH)
IF EXISTS (
    SELECT 1
    FROM @expected e
    JOIN sys.tables t ON t.name = e.[Table] AND t.schema_id = SCHEMA_ID(N'dbo')
    WHERE e.[IsIdentity] = 1
      AND ISNULL(COLUMNPROPERTY(OBJECT_ID(N'dbo.' + e.[Table]), e.[Col], 'IsIdentity'), 0) <> 1
)
    THROW 50101, N'IDENTITY không đúng: cột kỳ vọng là IDENTITY nhưng không phải (hoặc ngược lại). Xử lý riêng.', 1;

-- 3) Số cột đúng (phát hiện cột thêm/thiếu) cho mỗi bảng đã tồn tại
IF EXISTS (
    SELECT t.[Table]
    FROM (SELECT DISTINCT [Table] FROM @expected) t
    JOIN sys.tables st ON st.name = t.[Table] AND st.schema_id = SCHEMA_ID(N'dbo')
    WHERE (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS c
           WHERE c.TABLE_SCHEMA = N'dbo' AND c.TABLE_NAME = t.[Table])
        <> (SELECT COUNT(*) FROM @expected e WHERE e.[Table] = t.[Table])
)
    THROW 50102, N'Số cột không khớp (có cột thêm/thiếu so với thiết kế). Xử lý riêng; KHÔNG tự động tạo lại.', 1;

-- =============================================
-- Bước 1: Tạo bảng CHƯA tồn tại (không CREATE lại bảng đang có)
-- =============================================

-- -----------------------------
-- Mảng hội viên
-- -----------------------------
IF OBJECT_ID(N'dbo.HOIVIEN', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.HOIVIEN (
        MaHV         CHAR(10)       NOT NULL,
        HoTen        NVARCHAR(100)  NOT NULL,
        SoDT         VARCHAR(10)    NOT NULL,
        Email        VARCHAR(100)   NULL,
        CCCD         CHAR(12)       NOT NULL,
        GioiTinh     NVARCHAR(5)    NULL,
        NgaySinh     DATE           NOT NULL,
        NgayDangKy   DATE           NOT NULL DEFAULT GETDATE(),
        TrangThai    NVARCHAR(20)   NOT NULL DEFAULT N'Đang hoạt động',
        MaThe        VARCHAR(20)    NOT NULL,
        HangTV       VARCHAR(10)    NOT NULL,
        DiemLoyalty  INT            NOT NULL DEFAULT 0,
        ChiTieuNam   DECIMAL(15,0)  NOT NULL DEFAULT 0
    );
END

IF OBJECT_ID(N'dbo.DANGKYGOI', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DANGKYGOI (
        MaDKG        CHAR(10)       NOT NULL,
        MaHV         CHAR(10)       NOT NULL,
        MaGoi        CHAR(10)       NOT NULL,
        MaHD         CHAR(10)       NOT NULL,
        NgayBD       DATE           NOT NULL,
        NgayHetHan   DATE           NOT NULL,
        SoBuoiConLai INT            NULL,
        GiaBan       DECIMAL(12,0)  NOT NULL,
        TrangThai    NVARCHAR(20)   NOT NULL DEFAULT N'Chưa kích hoạt'
    );
END

IF OBJECT_ID(N'dbo.CHECKIN', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CHECKIN (
        MaCheckIn      BIGINT        IDENTITY(1,1) NOT NULL,
        MaHV           CHAR(10)      NOT NULL,
        MaCN           CHAR(5)       NOT NULL,
        TGVao          DATETIME2     NOT NULL,
        TGRa           DATETIME2     NULL,
        CuaKiemSoat    VARCHAR(10)   NOT NULL
    );
END

IF OBJECT_ID(N'dbo.LICHHENPT', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.LICHHENPT (
        MaLH           CHAR(10)      NOT NULL,
        MaDKG          CHAR(10)      NOT NULL,
        MaPT           CHAR(10)      NOT NULL,
        MaCN           CHAR(5)       NOT NULL,
        NgayGioTap     DATETIME2     NOT NULL,
        TrangThai      NVARCHAR(20)  NOT NULL DEFAULT N'Đã đặt',
        DiemDanhGia    TINYINT       NULL
    );
END

-- -----------------------------
-- Mảng bán hàng
-- -----------------------------
IF OBJECT_ID(N'dbo.HOADON', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.HOADON (
        MaHD          CHAR(10)      NOT NULL,
        MaHV          CHAR(10)      NOT NULL,
        MaNV          CHAR(10)      NOT NULL,
        MaCN          CHAR(5)       NOT NULL,
        NgayLap       DATETIME2     NOT NULL,
        GiamGia       DECIMAL(12,0) NOT NULL DEFAULT 0,
        HinhThucTT    NVARCHAR(20)  NULL,
        TongTien      DECIMAL(15,0) NOT NULL,
        TrangThai     NVARCHAR(20)  NOT NULL DEFAULT N'Chờ thanh toán',
        DaTruKho      BIT           NOT NULL DEFAULT 0
    );
END

IF OBJECT_ID(N'dbo.CHITIETBANHANG', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CHITIETBANHANG (
        MaCTBH   BIGINT       IDENTITY(1,1) NOT NULL,
        MaHD     CHAR(10)     NOT NULL,
        MaSP     CHAR(10)     NULL,
        MaGoi    CHAR(10)     NULL,
        SoLuong  INT          NOT NULL,
        DonGia   DECIMAL(12,0) NOT NULL
    );
END

IF OBJECT_ID(N'dbo.SANPHAM', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.SANPHAM (
        MaSP         CHAR(10)      NOT NULL,
        TenSP        NVARCHAR(100) NOT NULL,
        LoaiSP       NVARCHAR(50)  NOT NULL,
        GiaBan       DECIMAL(12,0) NOT NULL,
        TrangThaiKD  NVARCHAR(20)  NOT NULL DEFAULT N'Đang kinh doanh'
    );
END

IF OBJECT_ID(N'dbo.TONKHO', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TONKHO (
        MaCN             CHAR(5)  NOT NULL,
        MaSP             CHAR(10) NOT NULL,
        SoLuongTon       INT      NOT NULL,
        NguongTonToiThieu INT     NOT NULL,
        DaCanhBaoTonThap BIT      NOT NULL DEFAULT 0
    );
END

-- -----------------------------
-- Mảng chi nhánh và danh mục
-- -----------------------------
IF OBJECT_ID(N'dbo.CHINHANH', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CHINHANH (
        MaCN     CHAR(5)       NOT NULL,
        TenCN    NVARCHAR(100) NOT NULL,
        DiaChi   NVARCHAR(200) NOT NULL,
        SoDT     VARCHAR(10)   NOT NULL,
        GioMo    TIME          NOT NULL,
        GioDong  TIME          NOT NULL,
        TrangThai NVARCHAR(20) NOT NULL,
        SucChua  INT           NOT NULL  -- số người tối đa cùng lúc, dùng tính tỷ lệ lấp đầy
    );
END

IF OBJECT_ID(N'dbo.CHINHANH_TIENICH', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CHINHANH_TIENICH (
        MaCN     CHAR(5)        NOT NULL,
        TienIch  NVARCHAR(30)   NOT NULL,
        TrangThai NVARCHAR(20)  NOT NULL
    );
END

IF OBJECT_ID(N'dbo.GOIDICHVU', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.GOIDICHVU (
        MaGoi       CHAR(10)      NOT NULL,
        TenGoi      NVARCHAR(100) NOT NULL,
        LoaiGoi     NVARCHAR(20)  NOT NULL,
        ThoiHan     INT           NOT NULL,
        GiaTien     DECIMAL(12,0) NOT NULL,
        TrangThaiKD NVARCHAR(20)  NOT NULL DEFAULT N'Đang kinh doanh'
    );
END

IF OBJECT_ID(N'dbo.GOIPT', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.GOIPT (
        MaGoi    CHAR(10) NOT NULL,
        SoBuoiPT INT        NOT NULL
    );
END

-- -----------------------------
-- Mảng nhân sự
-- -----------------------------
IF OBJECT_ID(N'dbo.NHANVIEN', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.NHANVIEN (
        MaNV        CHAR(10)      NOT NULL,
        HoTen       NVARCHAR(100) NOT NULL,
        SoDT        VARCHAR(10)   NOT NULL,
        ChucVu      NVARCHAR(30)  NOT NULL,
        LuongCoBan  DECIMAL(12,0) NOT NULL
    );
END

IF OBJECT_ID(N'dbo.HLV', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.HLV (
        MaNV         CHAR(10)      NOT NULL,
        ChuyenMon    NVARCHAR(100) NOT NULL,
        TyLeHoaHong  DECIMAL(5,2)  NOT NULL
    );
END

IF OBJECT_ID(N'dbo.QUANLYCN', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.QUANLYCN (
        MaNV CHAR(10) NOT NULL,
        MaCN CHAR(5)  NOT NULL
    );
END

IF OBJECT_ID(N'dbo.CONGTAC', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CONGTAC (
        MaNV         CHAR(10) NOT NULL,
        MaCN         CHAR(5)  NOT NULL,
        NgayBD       DATE     NOT NULL,
        NgayKT       DATE     NULL,
        LoaiPhanCong NVARCHAR(20) NOT NULL
    );
END
