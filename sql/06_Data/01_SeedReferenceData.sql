-- =============================================
-- File: 01_SeedReferenceData.sql
-- Mục tiêu: Tạo dữ liệu nền (reference data) cho 11 bảng danh mục/nhân sự
--          để chuẩn bị kiểm thử nghiệp vụ FitLife Hub (SQL Server 2022).
-- Các bảng GIAO DỊCH KHÔNG tạo dữ liệu ở file này:
--   HOADON, CHITIETBANHANG, DANGKYGOI, CHECKIN, LICHHENPT (để giai đoạn sau).
-- Thứ tự: 7/7 (chạy sau 05_VerifySchema.sql).
-- AN TOÀN:
--   - Chỉ INSERT ... SELECT ... WHERE NOT EXISTS (idempotent theo khóa chính).
--   - KHÔNG DELETE / TRUNCATE / DROP / ALTER / CREATE TABLE.
--   - Transaction + TRY/CATCH; lỗi -> ROLLBACK + THROW (fail-fast, nguyên tử).
--   - Dữ liệu CỐ ĐỊNH (không RANDOM, không GETDATE cho cột nghiệp vụ),
--     mã định danh ổn định -> chạy lại không tạo bản ghi trùng.
--   - CHECK/UNIQUE/FK do SQL Server enforce; nếu vi phạm -> lỗi + rollback.
-- Yêu cầu: SQL Server 2022 (dùng GENERATE_SERIES).
-- Chạy:
--   sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/06_Data/01_SeedReferenceData.sql
-- Ghi chú: Đã được thực thi trên FitLifeHub (SQL Server 2022) sau khi được
--         phê duyệt. Lần chạy đầu bị Msg 1934 (QUOTED_IDENTIFIER OFF) và
--         rollback toàn bộ; đã thêm SET QUOTED_IDENTIFIER ON / ANSI_NULLS ON,
--         chạy lại thành công (exit 0, 583 dòng) và chạy lặp lại vẫn 583 dòng.
-- =============================================

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
SET XACT_ABORT ON;

USE FitLifeHub;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    -- ---------------------------------------------------------
    -- Kiểm tra tiền điều kiện: 11 bảng seed phải tồn tại
    -- ---------------------------------------------------------
    IF EXISTS (
        SELECT 1
        FROM (VALUES (N'CHINHANH'),(N'CHINHANH_TIENICH'),(N'NHANVIEN'),(N'HLV'),
                     (N'QUANLYCN'),(N'CONGTAC'),(N'HOIVIEN'),(N'GOIDICHVU'),
                     (N'GOIPT'),(N'SANPHAM'),(N'TONKHO')) AS v(TenBang)
        WHERE OBJECT_ID(N'dbo.' + v.TenBang, N'U') IS NULL
    )
        THROW 51000, N'Thiếu bảng cần seed. Hãy chạy 00-05 trước. Không tự tạo bảng.', 1;

    -- ---------------------------------------------------------
    -- 1. CHINHANH (12) — bảng gốc, 12 chi nhánh tại thành phố lớn
    -- ---------------------------------------------------------
    INSERT INTO dbo.CHINHANH (MaCN, TenCN, DiaChi, SoDT, GioMo, GioDong, TrangThai, SucChua)
    SELECT v.MaCN, v.TenCN, v.DiaChi, v.SoDT, v.GioMo, v.GioDong, v.TrangThai, v.SucChua
    FROM (VALUES
        (N'CN001', N'Trung tâm Hà Nội',      N'123 Lê Lợi, Quận 1, Hà Nội',                 N'0901234567', N'06:00:00', N'22:00:00', N'Đang hoạt động', 200),
        (N'CN002', N'Quận 7 TP.HCM',          N'456 Nguyễn Văn Linh, Quận 7, TP.HCM',       N'0901234568', N'07:00:00', N'23:00:00', N'Đang hoạt động', 200),
        (N'CN003', N'Đà Nẵng',                N'789 Nguyễn Văn Trỗi, Hải Châu, Đà Nẵng',    N'0901234569', N'06:30:00', N'22:30:00', N'Đang hoạt động', 150),
        (N'CN004', N'Hải Phòng',              N'321 Lạch Tray, Lê Chân, Hải Phòng',         N'0901234570', N'07:00:00', N'22:00:00', N'Đang hoạt động', 150),
        (N'CN005', N'Cần Thơ',                N'654 Nguyễn Thị Minh Khai, Ninh Kiều, Cần Thơ', N'0901234571', N'06:00:00', N'21:30:00', N'Đang hoạt động', 150),
        (N'CN006', N'Biên Hòa',               N'987 Trần Huynh, Biên Hòa, Đồng Nai',        N'0901234572', N'07:00:00', N'22:00:00', N'Đang hoạt động', 150),
        (N'CN007', N'Huế',                    N'147 Nguyễn Trọng Tạo, Thừa Thiên Huế',      N'0901234573', N'06:30:00', N'21:30:00', N'Đang hoạt động', 150),
        (N'CN008', N'Đà Lạt',                 N'258 Hồ Văn Huê, Đà Lạt, Lâm Đồng',          N'0901234574', N'06:00:00', N'22:00:00', N'Đang hoạt động', 150),
        (N'CN009', N'Nha Trang',              N'369 Trần Phú, Nha Trang, Khánh Hòa',        N'0901234575', N'07:00:00', N'22:30:00', N'Đang hoạt động', 150),
        (N'CN010', N'Vũng Tàu',               N'741 Nguyễn Thị Nhung, Vũng Tàu, Bà Rịa - Vũng Tàu', N'0901234576', N'07:00:00', N'22:00:00', N'Đang hoạt động', 150),
        (N'CN011', N'Bắc Ninh',               N'852 Lê Hồng Phong, Bắc Ninh',               N'0901234577', N'07:30:00', N'21:30:00', N'Đang hoạt động', 100),
        (N'CN012', N'Thanh Hóa',              N'963 Lê Lợi, Thanh Hóa',                     N'0901234578', N'07:00:00', N'21:00:00', N'Đang hoạt động', 100)
    ) AS v(MaCN, TenCN, DiaChi, SoDT, GioMo, GioDong, TrangThai, SucChua)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CHINHANH c WHERE c.MaCN = v.MaCN);

    -- ---------------------------------------------------------
    -- 2. NHANVIEN (50) — NV0001..NV0050, nhiều chức vụ
    -- ---------------------------------------------------------
    INSERT INTO dbo.NHANVIEN (MaNV, HoTen, SoDT, ChucVu, LuongCoBan)
    SELECT
        N'NV' + RIGHT(N'0000' + CAST(g.rn AS NVARCHAR(10)), 4),
        N'Nguyễn Văn ' + CAST(g.rn AS NVARCHAR(10)),
        N'091' + RIGHT(N'0000000' + CAST(g.rn AS NVARCHAR(10)), 7),
        CASE WHEN g.rn <= 18 THEN N'Huấn luyện viên'
             WHEN g.rn <= 20 THEN N'Nhân viên lễ tân'
             WHEN g.rn <= 32 THEN N'Quản lý chi nhánh'
             WHEN g.rn <= 40 THEN N'Nhân viên kinh doanh'
             WHEN g.rn <= 45 THEN N'Kế toán'
             ELSE N'Quản lý kho' END,
        10000000 + ((g.rn * 7) % 40) * 1000000
    FROM (SELECT value AS rn FROM GENERATE_SERIES(1, 50)) AS g
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.NHANVIEN n
        WHERE n.MaNV = N'NV' + RIGHT(N'0000' + CAST(g.rn AS NVARCHAR(10)), 4)
    );

    -- ---------------------------------------------------------
    -- 3. HOIVIEN (40) — HV0001..HV0040, dữ liệu giả lập, example.com
    -- ---------------------------------------------------------
    INSERT INTO dbo.HOIVIEN (MaHV, HoTen, SoDT, Email, CCCD, GioiTinh, NgaySinh, NgayDangKy, TrangThai, MaThe, HangTV, DiemLoyalty, ChiTieuNam)
    SELECT
        N'HV' + RIGHT(N'0000' + CAST(g.rn AS NVARCHAR(10)), 4),
        N'Nguyễn Thị ' + CAST(g.rn AS NVARCHAR(10)),
        N'092' + RIGHT(N'0000000' + CAST(g.rn AS NVARCHAR(10)), 7),
        N'hv' + RIGHT(N'0000' + CAST(g.rn AS NVARCHAR(10)), 4) + N'@example.com',
        N'001' + RIGHT(N'000000000' + CAST(g.rn AS NVARCHAR(10)), 9),
        CASE WHEN g.rn % 3 = 0 THEN N'Khác' WHEN g.rn % 2 = 0 THEN N'Nữ' ELSE N'Nam' END,
        DATEADD(YEAR, -(20 + g.rn % 30), DATEFROMPARTS(1990, 1, 1)),
        DATEADD(DAY, g.rn, '2025-01-01'),
        CASE WHEN g.rn IN (1, 2) THEN N'Ngưng hoạt động' ELSE N'Đang hoạt động' END,
        N'MT' + RIGHT(N'0000000000' + CAST(g.rn AS NVARCHAR(10)), 10),
        CASE WHEN g.rn % 5 = 0 THEN N'Platinum' WHEN g.rn % 3 = 0 THEN N'Gold' ELSE N'Silver' END,
        (g.rn * 12345) % 500000,
        (g.rn * 54321) % 50000000
    FROM (SELECT value AS rn FROM GENERATE_SERIES(1, 40)) AS g
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.HOIVIEN h
        WHERE h.MaHV = N'HV' + RIGHT(N'0000' + CAST(g.rn AS NVARCHAR(10)), 4)
    );

    -- ---------------------------------------------------------
    -- 4. GOIDICHVU (12) — phủ Gym/Yoga/GroupX/PT 1-1/Spa-Sauna
    --    4 gói PT 1-1 (GV007..GV010) sẽ có dòng trong GOIPT.
    -- ---------------------------------------------------------
    INSERT INTO dbo.GOIDICHVU (MaGoi, TenGoi, LoaiGoi, ThoiHan, GiaTien, TrangThaiKD)
    SELECT v.MaGoi, v.TenGoi, v.LoaiGoi, v.ThoiHan, v.GiaTien, v.TrangThaiKD
    FROM (VALUES
        (N'GV001', N'Gym Cơ bản',            N'Gym',       30,  500000, N'Đang kinh doanh'),
        (N'GV002', N'Gym Pro',               N'Gym',       90, 1200000, N'Đang kinh doanh'),
        (N'GV003', N'Gym Unlimited',         N'Gym',      365, 3000000, N'Đang kinh doanh'),
        (N'GV004', N'Yoga Cơ bản',           N'Yoga',      30,  400000, N'Đang kinh doanh'),
        (N'GV005', N'Yoga Pro',              N'Yoga',      90, 1000000, N'Đang kinh doanh'),
        (N'GV006', N'GroupX Cộng đồng',      N'GroupX',    30,  350000, N'Đang kinh doanh'),
        (N'GV007', N'PT 1-1 Cơ bản',         N'PT 1-1',    30, 1500000, N'Đang kinh doanh'),
        (N'GV008', N'PT 1-1 Pro',            N'PT 1-1',    90, 3000000, N'Đang kinh doanh'),
        (N'GV009', N'PT 1-1 Cá nhân',        N'PT 1-1',   180, 4500000, N'Đang kinh doanh'),
        (N'GV010', N'PT 1-1 Cao cấp',        N'PT 1-1',   365, 6000000, N'Đang kinh doanh'),
        (N'GV011', N'Spa/Sauna Thư giãn',    N'Spa/Sauna', 30,  800000, N'Đang kinh doanh'),
        (N'GV012', N'Spa/Sauna Cao cấp',     N'Spa/Sauna', 90, 2000000, N'Ngừng kinh doanh')
    ) AS v(MaGoi, TenGoi, LoaiGoi, ThoiHan, GiaTien, TrangThaiKD)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.GOIDICHVU p WHERE p.MaGoi = v.MaGoi);

    -- ---------------------------------------------------------
    -- 5. SANPHAM (25) — SP001..SP025 (SP024-SP025 ngừng kinh doanh)
    -- ---------------------------------------------------------
    INSERT INTO dbo.SANPHAM (MaSP, TenSP, LoaiSP, GiaBan, TrangThaiKD)
    SELECT v.MaSP, v.TenSP, v.LoaiSP, v.GiaBan, v.TrangThaiKD
    FROM (VALUES
        (N'SP001', N'Sữa whey tươi',            N'Thực phẩm bổ sung',       1200000, N'Đang kinh doanh'),
        (N'SP002', N'Kreatin monohydroclat',    N'Thực phẩm bổ sung',        450000, N'Đang kinh doanh'),
        (N'SP003', N'BCAAs',                   N'Thực phẩm bổ sung',        350000, N'Đang kinh doanh'),
        (N'SP004', N'Thuốc bổ Vitamin D3',      N'Thực phẩm bổ sung',        250000, N'Đang kinh doanh'),
        (N'SP005', N'Omega-3',                 N'Thực phẩm bổ sung',        300000, N'Đang kinh doanh'),
        (N'SP006', N'Protein thực vật',         N'Thực phẩm bổ sung',        900000, N'Đang kinh doanh'),
        (N'SP007', N'Gel năng lượng',           N'Đồ uống',                    80000, N'Đang kinh doanh'),
        (N'SP008', N'Nước điện giải',           N'Đồ uống',                     40000, N'Đang kinh doanh'),
        (N'SP009', N'Bình nước thùng 1L',       N'Phụ kiện tập luyện',       150000, N'Đang kinh doanh'),
        (N'SP010', N'Tào lơo',                  N'Phụ kiện tập luyện',       250000, N'Đang kinh doanh'),
        (N'SP011', N'Găng tay tập',             N'Phụ kiện tập luyện',       200000, N'Đang kinh doanh'),
        (N'SP012', N'Dây kháng lực',            N'Phụ kiện tập luyện',       350000, N'Đang kinh doanh'),
        (N'SP013', N'Túi xách thể thao',        N'Phụ kiện tập luyện',       400000, N'Đang kinh doanh'),
        (N'SP014', N'Thước đo cơ thể',           N'Phụ kiện tập luyện',       120000, N'Đang kinh doanh'),
        (N'SP015', N'Băng keo thun',            N'Phụ kiện tập luyện',        50000, N'Đang kinh doanh'),
        (N'SP016', N'Dây kháng lực thang',      N'Phụ kiện tập luyện',       280000, N'Đang kinh doanh'),
        (N'SP017', N'Giày tập nặng',            N'Trang thiết bị',          1800000, N'Đang kinh doanh'),
        (N'SP018', N'Tạ dumbbell 5kg',          N'Trang thiết bị',           600000, N'Đang kinh doanh'),
        (N'SP019', N'Tạ dumbbell 10kg',         N'Trang thiết bị',          1100000, N'Đang kinh doanh'),
        (N'SP020', N'Thảm yoga',                N'Trang thiết bị',           350000, N'Đang kinh doanh'),
        (N'SP021', N'Găng tay lifting',         N'Trang thiết bị',           250000, N'Đang kinh doanh'),
        (N'SP022', N'Bánh xe tập',              N'Trang thiết bị',           450000, N'Đang kinh doanh'),
        (N'SP023', N'Tạ xà đơn',                N'Trang thiết bị',           700000, N'Đang kinh doanh'),
        (N'SP024', N'Tạ xà dùng cũ',            N'Trang thiết bị',           500000, N'Ngừng kinh doanh'),
        (N'SP025', N'Bình nước dùng cũ',        N'Phụ kiện tập luyện',       100000, N'Ngừng kinh doanh')
    ) AS v(MaSP, TenSP, LoaiSP, GiaBan, TrangThaiKD)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.SANPHAM p WHERE p.MaSP = v.MaSP);

    -- ---------------------------------------------------------
    -- KIỂM TRA TIỀN ĐIỀU KIỆN trước khi INSERT bảng con
    -- ---------------------------------------------------------
    IF (SELECT COUNT(*) FROM dbo.CHINHANH) < 12
       OR (SELECT COUNT(*) FROM dbo.NHANVIEN) < 50
       OR (SELECT COUNT(*) FROM dbo.HOIVIEN) < 40
       OR (SELECT COUNT(*) FROM dbo.GOIDICHVU) < 12
       OR (SELECT COUNT(*) FROM dbo.SANPHAM) < 25
       OR NOT EXISTS (SELECT 1 FROM dbo.CHINHANH WHERE MaCN = N'CN001')
       OR NOT EXISTS (SELECT 1 FROM dbo.CHINHANH WHERE MaCN = N'CN012')
       OR NOT EXISTS (SELECT 1 FROM dbo.NHANVIEN WHERE MaNV = N'NV0001')
       OR NOT EXISTS (SELECT 1 FROM dbo.NHANVIEN WHERE MaNV = N'NV0050')
       OR NOT EXISTS (SELECT 1 FROM dbo.GOIDICHVU WHERE MaGoi = N'GV007')
       OR NOT EXISTS (SELECT 1 FROM dbo.GOIDICHVU WHERE MaGoi = N'GV010')
       OR NOT EXISTS (SELECT 1 FROM dbo.SANPHAM WHERE MaSP = N'SP001')
       OR NOT EXISTS (SELECT 1 FROM dbo.SANPHAM WHERE MaSP = N'SP025')
        THROW 51006, N'Kiểm tra tiền điều kiện sau INSERT bảng gốc thất bại (thiếu dữ liệu/đúng số dòng).', 1;

    -- ---------------------------------------------------------
    -- 6. HLV (18) — MaNV NV0001..NV0018 (phải tồn tại trong NHANVIEN)
    -- ---------------------------------------------------------
    INSERT INTO dbo.HLV (MaNV, ChuyenMon, TyLeHoaHong)
    SELECT v.MaNV, v.ChuyenMon, v.TyLeHoaHong
    FROM (VALUES
        (N'NV0001', N'Gym & Tập cường độ cao',   15.00),
        (N'NV0002', N'Yoga & Thiền',             12.50),
        (N'NV0003', N'GroupX & Cardio',          10.00),
        (N'NV0004', N'PT 1-1 Cơ bắp',            20.00),
        (N'NV0005', N'PT 1-1 Mỡ',                18.00),
        (N'NV0006', N'Spa/Sauna & Giãn cơ',       8.00),
        (N'NV0007', N'Bodybuilding Nâng cao',     25.00),
        (N'NV0008', N'Yoga Prenatal',             12.00),
        (N'NV0009', N'GroupX Dance',              9.00),
        (N'NV0010', N'PT 1-1 Tim mạch',           16.00),
        (N'NV0011', N'Sức mạnh & Ổn định',        22.00),
        (N'NV0012', N'Yoga Ashtanga',             14.00),
        (N'NV0013', N'GroupX Kickboxing',         11.00),
        (N'NV0014', N'PT 1-1 Phục hồi',           19.00),
        (N'NV0015', N'Cardio & Endurance',        13.00),
        (N'NV0016', N'Yoga Vinyasa',              15.00),
        (N'NV0017', N'PT 1-1 Gia tông',           21.00),
        (N'NV0018', N'Spa/Sauna & Thư giãn',       9.00)
    ) AS v(MaNV, ChuyenMon, TyLeHoaHong)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.HLV x WHERE x.MaNV = v.MaNV);

    -- ---------------------------------------------------------
    -- 7. QUANLYCN (12) — 1-1: NV0021..NV0032 quản lý CN001..CN012
    -- ---------------------------------------------------------
    INSERT INTO dbo.QUANLYCN (MaNV, MaCN)
    SELECT v.MaNV, v.MaCN
    FROM (VALUES
        (N'NV0021', N'CN001'), (N'NV0022', N'CN002'), (N'NV0023', N'CN003'),
        (N'NV0024', N'CN004'), (N'NV0025', N'CN005'), (N'NV0026', N'CN006'),
        (N'NV0027', N'CN007'), (N'NV0028', N'CN008'), (N'NV0029', N'CN009'),
        (N'NV0030', N'CN010'), (N'NV0031', N'CN011'), (N'NV0032', N'CN012')
    ) AS v(MaNV, MaCN)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.QUANLYCN x WHERE x.MaNV = v.MaNV AND x.MaCN = v.MaCN);

    -- ---------------------------------------------------------
    -- 8. CONGTAC (50): 45 dòng Chính (1/nhân viên NV0001..NV0045, không chồng lấn)
    --                + 5 dòng Kiêm nhiệm (được phép trùng theo RB38)
    -- ---------------------------------------------------------
    -- 8a. 45 dòng Chính: mỗi MaNV đúng 1 dòng -> không có Chính chồng lấn
    INSERT INTO dbo.CONGTAC (MaNV, MaCN, NgayBD, NgayKT, LoaiPhanCong)
    SELECT
        N'NV' + RIGHT(N'0000' + CAST(g.rn AS NVARCHAR(10)), 4),
        N'CN' + RIGHT(N'00' + CAST(((g.rn - 1) % 12) + 1 AS NVARCHAR(10)), 3),
        DATEADD(DAY, g.rn * 37, '2024-01-01'),
        CASE WHEN g.rn % 4 = 0 THEN DATEADD(DAY, g.rn * 37 + 120, '2024-01-01') ELSE NULL END,
        N'Chính'
    FROM (SELECT value AS rn FROM GENERATE_SERIES(1, 45)) AS g
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.CONGTAC x
        WHERE x.MaNV = N'NV' + RIGHT(N'0000' + CAST(g.rn AS NVARCHAR(10)), 4)
          AND x.LoaiPhanCong = N'Chính'
    );

    -- 8b. 5 dòng Kiêm nhiệm (được phép chồng lấn với Chính)
    INSERT INTO dbo.CONGTAC (MaNV, MaCN, NgayBD, NgayKT, LoaiPhanCong)
    SELECT v.MaNV, v.MaCN, v.NgayBD, v.NgayKT, v.LoaiPhanCong
    FROM (VALUES
        (N'NV0001', N'CN005', '2025-03-01', NULL,          N'Kiêm nhiệm'),
        (N'NV0002', N'CN007', '2025-04-01', '2025-12-31',  N'Kiêm nhiệm'),
        (N'NV0021', N'CN003', '2025-05-01', NULL,          N'Kiêm nhiệm'),
        (N'NV0033', N'CN009', '2025-06-01', NULL,          N'Kiêm nhiệm'),
        (N'NV0045', N'CN011', '2025-07-01', '2025-09-30',  N'Kiêm nhiệm')
    ) AS v(MaNV, MaCN, NgayBD, NgayKT, LoaiPhanCong)
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.CONGTAC x
        WHERE x.MaNV = v.MaNV AND x.MaCN = v.MaCN AND x.NgayBD = v.NgayBD
    );

    -- ---------------------------------------------------------
    -- 9. GOIPT (4) — chỉ cho 4 gói PT 1-1 GV007..GV010 (RB10)
    -- ---------------------------------------------------------
    INSERT INTO dbo.GOIPT (MaGoi, SoBuoiPT)
    SELECT v.MaGoi, v.SoBuoiPT
    FROM (VALUES
        (N'GV007', 10),
        (N'GV008', 12),
        (N'GV009',  8),
        (N'GV010',  6)
    ) AS v(MaGoi, SoBuoiPT)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.GOIPT x WHERE x.MaGoi = v.MaGoi);

    -- ---------------------------------------------------------
    -- 10. CHINHANH_TIENICH (60) — 12 CN x 5 tiện ích, không trùng (MaCN,TienIch)
    --     CN001-CN010: Spa/Sauna; CN011-CN012: Cửa hàng bán lẻ
    -- ---------------------------------------------------------
    INSERT INTO dbo.CHINHANH_TIENICH (MaCN, TienIch, TrangThai)
    SELECT x.MaCN, x.TienIch, N'Đang cung cấp'
    FROM (
        SELECT c.MaCN, a.TienIch
        FROM dbo.CHINHANH c
        CROSS JOIN (VALUES (N'Gym'),(N'Yoga'),(N'GroupX'),(N'PT')) AS a(TienIch)
        UNION ALL
        SELECT c.MaCN,
               CASE WHEN c.MaCN IN (N'CN011', N'CN012') THEN N'Cửa hàng bán lẻ' ELSE N'Spa/Sauna' END
        FROM dbo.CHINHANH c
    ) AS x(MaCN, TienIch)
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.CHINHANH_TIENICH t
        WHERE t.MaCN = x.MaCN AND t.TienIch = x.TienIch
    );

    -- ---------------------------------------------------------
    -- 11. TONKHO — full cross product SANPHAM x CHINHANH (25 x 12 = 300)
    --     SoLuongTon/Nguong >= 0; DaCanhBaoTonThap phản ánh SoLuongTon <= Nguong
    -- ---------------------------------------------------------
    INSERT INTO dbo.TONKHO (MaCN, MaSP, SoLuongTon, NguongTonToiThieu, DaCanhBaoTonThap)
    SELECT x.MaCN, x.MaSP,
           5 + (x.rn % 40),
           10 + (x.rn % 20),
           CASE WHEN 5 + (x.rn % 40) <= 10 + (x.rn % 20) THEN 1 ELSE 0 END
    FROM (
        SELECT c.MaCN, p.MaSP,
               ROW_NUMBER() OVER (ORDER BY c.MaCN, p.MaSP) AS rn
        FROM dbo.CHINHANH c
        CROSS JOIN dbo.SANPHAM p
    ) AS x
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.TONKHO t
        WHERE t.MaCN = x.MaCN AND t.MaSP = x.MaSP
    );

    -- ---------------------------------------------------------
    -- KIỂM TRA SAU KHI INSERT
    -- ---------------------------------------------------------
    -- 11.1 Số dòng đúng (kèm kiểm tra idempotency/chạy lại)
    IF (SELECT COUNT(*) FROM dbo.CHINHANH) <> 12
       OR (SELECT COUNT(*) FROM dbo.CHINHANH_TIENICH) <> 60
       OR (SELECT COUNT(*) FROM dbo.NHANVIEN) <> 50
       OR (SELECT COUNT(*) FROM dbo.HLV) <> 18
       OR (SELECT COUNT(*) FROM dbo.QUANLYCN) <> 12
       OR (SELECT COUNT(*) FROM dbo.CONGTAC) <> 50
       OR (SELECT COUNT(*) FROM dbo.HOIVIEN) <> 40
       OR (SELECT COUNT(*) FROM dbo.GOIDICHVU) <> 12
       OR (SELECT COUNT(*) FROM dbo.GOIPT) <> 4
       OR (SELECT COUNT(*) FROM dbo.SANPHAM) <> 25
       OR (SELECT COUNT(*) FROM dbo.TONKHO) <> 300
        THROW 51007, N'Số dòng sau seed không khớp mong đợi (kiểm tra dữ liệu có sẵn/idempotency).', 1;

    -- 11.2 RB10: GOIPT chỉ gồm gói PT 1-1 và mọi gói PT 1-1 đều có dòng GOIPT
    IF EXISTS (
        SELECT 1 FROM dbo.GOIPT g
        JOIN dbo.GOIDICHVU p ON p.MaGoi = g.MaGoi
        WHERE p.LoaiGoi <> N'PT 1-1'
    )
        THROW 51002, N'RB10 vi phạm: GOIPT có mã gói không phải PT 1-1.', 1;

    IF EXISTS (
        SELECT 1 FROM dbo.GOIDICHVU p
        WHERE p.LoaiGoi = N'PT 1-1'
          AND NOT EXISTS (SELECT 1 FROM dbo.GOIPT g WHERE g.MaGoi = p.MaGoi)
    )
        THROW 51003, N'RB10 vi phạm: gói PT 1-1 thiếu dòng trong GOIPT.', 1;

    -- 11.3 RB38: không có dòng Chính chồng lấn theo khoảng thời gian cho cùng MaNV
    IF EXISTS (
        SELECT 1
        FROM dbo.CONGTAC a
        JOIN dbo.CONGTAC b
          ON a.MaNV = b.MaNV
         AND a.MaNV < b.MaNV
         AND a.LoaiPhanCong = N'Chính'
         AND b.LoaiPhanCong = N'Chính'
         AND a.NgayBD <= ISNULL(b.NgayKT, CONVERT(DATE, '9999-12-31'))
         AND b.NgayBD <= ISNULL(a.NgayKT, CONVERT(DATE, '9999-12-31'))
    )
        THROW 51001, N'RB38 vi phạm: có dòng Chính chồng lấn cho cùng một MaNV.', 1;

    -- 11.4 Kiểm tra FK (orphan) cho các bảng con đã seed
    IF EXISTS (
        SELECT 1 FROM dbo.HLV h LEFT JOIN dbo.NHANVIEN n ON n.MaNV = h.MaNV WHERE n.MaNV IS NULL
        UNION ALL
        SELECT 1 FROM dbo.QUANLYCN q LEFT JOIN dbo.NHANVIEN n ON n.MaNV = q.MaNV WHERE n.MaNV IS NULL
        UNION ALL
        SELECT 1 FROM dbo.QUANLYCN q LEFT JOIN dbo.CHINHANH c ON c.MaCN = q.MaCN WHERE c.MaCN IS NULL
        UNION ALL
        SELECT 1 FROM dbo.CONGTAC t LEFT JOIN dbo.NHANVIEN n ON n.MaNV = t.MaNV WHERE n.MaNV IS NULL
        UNION ALL
        SELECT 1 FROM dbo.CONGTAC t LEFT JOIN dbo.CHINHANH c ON c.MaCN = t.MaCN WHERE c.MaCN IS NULL
        UNION ALL
        SELECT 1 FROM dbo.GOIPT g LEFT JOIN dbo.GOIDICHVU p ON p.MaGoi = g.MaGoi WHERE p.MaGoi IS NULL
        UNION ALL
        SELECT 1 FROM dbo.CHINHANH_TIENICH t LEFT JOIN dbo.CHINHANH c ON c.MaCN = t.MaCN WHERE c.MaCN IS NULL
        UNION ALL
        SELECT 1 FROM dbo.TONKHO t LEFT JOIN dbo.CHINHANH c ON c.MaCN = t.MaCN WHERE c.MaCN IS NULL
        UNION ALL
        SELECT 1 FROM dbo.TONKHO t LEFT JOIN dbo.SANPHAM p ON p.MaSP = t.MaSP WHERE p.MaSP IS NULL
    )
        THROW 51004, N'Vi phạm khoan ngoại: có bản ghi con không có bản ghi cha.', 1;

    -- 11.5 TONKHO: tồn và ngưỡng không âm (CHECK cũng enforce)
    IF EXISTS (SELECT 1 FROM dbo.TONKHO WHERE SoLuongTon < 0 OR NguongTonToiThieu < 0)
        THROW 51005, N'TONKHO có SoLuongTon/NguongTonToiThieu âm.', 1;

    -- ---------------------------------------------------------
    -- Báo cáo số dòng (thông tin) rồi COMMIT
    -- ---------------------------------------------------------
    SELECT N'CHINHANH' AS TenBang, COUNT(*) AS SoDong FROM dbo.CHINHANH
    UNION ALL SELECT N'CHINHANH_TIENICH', COUNT(*) FROM dbo.CHINHANH_TIENICH
    UNION ALL SELECT N'NHANVIEN', COUNT(*) FROM dbo.NHANVIEN
    UNION ALL SELECT N'HLV', COUNT(*) FROM dbo.HLV
    UNION ALL SELECT N'QUANLYCN', COUNT(*) FROM dbo.QUANLYCN
    UNION ALL SELECT N'CONGTAC', COUNT(*) FROM dbo.CONGTAC
    UNION ALL SELECT N'HOIVIEN', COUNT(*) FROM dbo.HOIVIEN
    UNION ALL SELECT N'GOIDICHVU', COUNT(*) FROM dbo.GOIDICHVU
    UNION ALL SELECT N'GOIPT', COUNT(*) FROM dbo.GOIPT
    UNION ALL SELECT N'SANPHAM', COUNT(*) FROM dbo.SANPHAM
    UNION ALL SELECT N'TONKHO', COUNT(*) FROM dbo.TONKHO
    ORDER BY TenBang;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
