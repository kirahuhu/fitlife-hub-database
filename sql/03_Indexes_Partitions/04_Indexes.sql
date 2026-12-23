-- =============================================
-- File: 04_Indexes.sql
-- Mục tiêu: Tạo clustered/nonclustered indexes theo Phần 11 Physical Design,
--             bao gồm partitioned/aligned indexes cho CHECKIN (Phương án A)
-- Thứ tự chạy: 5/7
-- AN TOÀN:
--   - KHÔNG DROP INDEX, KHÔNG xóa dữ liệu/bảng.
--   - Mỗi index chỉ CREATE khi chưa tồn tại (IF NOT EXISTS).
--   - Nếu index đã tồn tại nhưng CÙNG TÊN và CẤU TRÚC (key/include/unique/filter/
--     partition/alignment) không khớp -> THROW, không bỏ qua.
--   - Filtered index TONKHO: KHÔNG dùng predicate SoLuongTon <= NguongTonToiThieu
--     (so sánh hai cột trong filter predicate không được SQL Server hỗ trợ).
--     Thay bằng index thường (non-filtered) trên cột có sẵn.
-- =============================================
--
-- SET bắt buộc: index lọc (filtered) và một số index khác yêu cầu
-- QUOTED_IDENTIFIER ON; sqlcmd mặc định OFF nên phải bật trong chính script.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;

USE FitLifeHub;
GO

-- Hàm logic kiểm tra cấu trúc index (dùng lặp lại): so sánh danh sách key
-- theo thứ tự và included columns, loại index, unique, filter, partition/alignment.
-- (Không tạo function; kiểm tra inline từng index.)

-- =============================================
-- CHECKIN: Phương án A (partitioned/aligned) + index nonaligned theo §11.1
-- =============================================

-- Clustered Index non-unique, partitioned trên TGVao, aligned (bắt buộc Method A)
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'IX_CHECKIN_TGVao')
BEGIN
    CREATE CLUSTERED INDEX IX_CHECKIN_TGVao ON dbo.CHECKIN (TGVao)
        ON PS_CheckIn_ByMonth(TGVao);
END
ELSE
BEGIN
    DECLARE @id INT = (SELECT index_id FROM sys.indexes
                      WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'IX_CHECKIN_TGVao');
    DECLARE @it INT = (SELECT type FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND index_id = @id);
    DECLARE @ds INT = (SELECT data_space_id FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND index_id = @id);
    DECLARE @scheme_ds INT = (SELECT data_space_id FROM sys.partition_schemes WHERE name = N'PS_CheckIn_ByMonth');
    DECLARE @keys NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CHECKIN') AND ic.index_id = @id AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @it <> 1 OR @ds <> @scheme_ds OR @keys <> N'TGVao'
        THROW 50030, N'IX_CHECKIN_TGVao tồn tại nhưng không phải Clustered/partitioned-aligned trên TGVao. Xử lý riêng.', 1;
END

-- Unique Nonclustered Index (MaHV, TGVao), partitioned aligned (khóa ứng viên)
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'IX_CHECKIN_UQ_MaHV_TGVao')
BEGIN
    CREATE UNIQUE NONCLUSTERED INDEX IX_CHECKIN_UQ_MaHV_TGVao ON dbo.CHECKIN (MaHV, TGVao)
        ON PS_CheckIn_ByMonth(TGVao);
END
ELSE
BEGIN
    DECLARE @id2 INT = (SELECT index_id FROM sys.indexes
                       WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'IX_CHECKIN_UQ_MaHV_TGVao');
    DECLARE @it2 INT = (SELECT type FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND index_id = @id2);
    DECLARE @uq2 BIT = (SELECT is_unique FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND index_id = @id2);
    DECLARE @ds2 INT = (SELECT data_space_id FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND index_id = @id2);
    DECLARE @scheme_ds2 INT = (SELECT data_space_id FROM sys.partition_schemes WHERE name = N'PS_CheckIn_ByMonth');
    DECLARE @keys2 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CHECKIN') AND ic.index_id = @id2 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @it2 <> 2 OR @uq2 <> 1 OR @ds2 <> @scheme_ds2 OR @keys2 <> N'MaHV,TGVao'
        THROW 50031, N'IX_CHECKIN_UQ_MaHV_TGVao tồn tại nhưng không phải Unique Nonclustered/partitioned-aligned (MaHV,TGVao). Xử lý riêng.', 1;
END

-- Các index không khai báo ON ... dưới đây vẫn aligned: SQL Server mặc định đặt
-- index của bảng đã partition trên cùng partition scheme (kiểm chứng bằng 05_VerifySchema).
-- IX_CHECKIN_HV (covering): MaHV INCLUDE MaCN, TGVao, TGRa
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'IX_CHECKIN_HV')
BEGIN
    CREATE NONCLUSTERED INDEX IX_CHECKIN_HV ON dbo.CHECKIN (MaHV)
        INCLUDE (MaCN, TGVao, TGRa);
END
ELSE
BEGIN
    DECLARE @id3 INT = (SELECT index_id FROM sys.indexes
                       WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'IX_CHECKIN_HV');
    DECLARE @keys3 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CHECKIN') AND ic.index_id = @id3 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs3 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CHECKIN') AND ic.index_id = @id3 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys3 <> N'MaHV' OR @incs3 <> N'MaCN,TGVao,TGRa'
        THROW 50032, N'IX_CHECKIN_HV tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- IX_CHECKIN_CNVao: MaCN, TGVao INCLUDE MaHV, TGRa, CuaKiemSoat
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'IX_CHECKIN_CNVao')
BEGIN
    CREATE NONCLUSTERED INDEX IX_CHECKIN_CNVao ON dbo.CHECKIN (MaCN, TGVao)
        INCLUDE (MaHV, TGRa, CuaKiemSoat);
END
ELSE
BEGIN
    DECLARE @id4 INT = (SELECT index_id FROM sys.indexes
                       WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'IX_CHECKIN_CNVao');
    DECLARE @keys4 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CHECKIN') AND ic.index_id = @id4 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs4 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CHECKIN') AND ic.index_id = @id4 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys4 <> N'MaCN,TGVao' OR @incs4 <> N'MaHV,TGRa,CuaKiemSoat'
        THROW 50033, N'IX_CHECKIN_CNVao tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- IX_CHECKIN_ChuaRa (filtered): MaCN, TGVao INCLUDE MaHV, CuaKiemSoat, TGRa WHERE TGRa IS NULL
--   TGRa phải có trong INCLUDE (D3, 23/12/2026): cột của điều kiện lọc không nằm trong
--   index thì optimizer cần Key Lookup để kiểm tra TGRa IS NULL nên bỏ qua index
--   (benchmark BM-04/BM-11: 6.112 -> 3 logical reads khi thêm TGRa).
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'IX_CHECKIN_ChuaRa')
BEGIN
    CREATE NONCLUSTERED INDEX IX_CHECKIN_ChuaRa ON dbo.CHECKIN (MaCN, TGVao)
        INCLUDE (MaHV, CuaKiemSoat, TGRa)
        WHERE TGRa IS NULL;
END
ELSE
BEGIN
    DECLARE @id5 INT = (SELECT index_id FROM sys.indexes
                       WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'IX_CHECKIN_ChuaRa');
    DECLARE @hf5 BIT = (SELECT has_filter FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND index_id = @id5);
    DECLARE @keys5 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CHECKIN') AND ic.index_id = @id5 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs5 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CHECKIN') AND ic.index_id = @id5 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @hf5 <> 1 OR @keys5 <> N'MaCN,TGVao' OR @incs5 <> N'MaHV,CuaKiemSoat,TGRa'
        THROW 50034, N'IX_CHECKIN_ChuaRa tồn tại nhưng filter/key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- =============================================
-- LICHHENPT: index theo §11.1 (thay cho các index đơn cột cũ)
-- =============================================

-- IX_LICHHENPT_DKG: MaDKG INCLUDE MaPT, MaCN, NgayGioTap, TrangThai
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.LICHHENPT') AND name = N'IX_LICHHENPT_DKG')
BEGIN
    CREATE NONCLUSTERED INDEX IX_LICHHENPT_DKG ON dbo.LICHHENPT (MaDKG)
        INCLUDE (MaPT, MaCN, NgayGioTap, TrangThai);
END
ELSE
BEGIN
    DECLARE @id6 INT = (SELECT index_id FROM sys.indexes
                       WHERE object_id = OBJECT_ID(N'dbo.LICHHENPT') AND name = N'IX_LICHHENPT_DKG');
    DECLARE @keys6 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.LICHHENPT') AND ic.index_id = @id6 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs6 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.LICHHENPT') AND ic.index_id = @id6 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys6 <> N'MaDKG' OR @incs6 <> N'MaPT,MaCN,NgayGioTap,TrangThai'
        THROW 50035, N'IX_LICHHENPT_DKG tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- IX_LICHHENPT_PT (filtered): MaPT, NgayGioTap INCLUDE MaCN, TrangThai WHERE TrangThai <> N'Hủy'
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.LICHHENPT') AND name = N'IX_LICHHENPT_PT')
BEGIN
    CREATE NONCLUSTERED INDEX IX_LICHHENPT_PT ON dbo.LICHHENPT (MaPT, NgayGioTap)
        INCLUDE (MaCN, TrangThai)
        WHERE TrangThai <> N'Hủy';
END
ELSE
BEGIN
    DECLARE @id7 INT = (SELECT index_id FROM sys.indexes
                       WHERE object_id = OBJECT_ID(N'dbo.LICHHENPT') AND name = N'IX_LICHHENPT_PT');
    DECLARE @hf7 BIT = (SELECT has_filter FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.LICHHENPT') AND index_id = @id7);
    DECLARE @keys7 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.LICHHENPT') AND ic.index_id = @id7 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs7 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.LICHHENPT') AND ic.index_id = @id7 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @hf7 <> 1 OR @keys7 <> N'MaPT,NgayGioTap' OR @incs7 <> N'MaCN,TrangThai'
        THROW 50036, N'IX_LICHHENPT_PT tồn tại nhưng filter/key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- IX_LICHHENPT_CN: MaCN, NgayGioTap INCLUDE MaPT, TrangThai
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.LICHHENPT') AND name = N'IX_LICHHENPT_CN')
BEGIN
    CREATE NONCLUSTERED INDEX IX_LICHHENPT_CN ON dbo.LICHHENPT (MaCN, NgayGioTap)
        INCLUDE (MaPT, TrangThai);
END
ELSE
BEGIN
    DECLARE @id8 INT = (SELECT index_id FROM sys.indexes
                       WHERE object_id = OBJECT_ID(N'dbo.LICHHENPT') AND name = N'IX_LICHHENPT_CN');
    DECLARE @keys8 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.LICHHENPT') AND ic.index_id = @id8 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs8 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.LICHHENPT') AND ic.index_id = @id8 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys8 <> N'MaCN,NgayGioTap' OR @incs8 <> N'MaPT,TrangThai'
        THROW 50037, N'IX_LICHHENPT_CN tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- =============================================
-- DANGKYGOI: index theo §11.1
-- (MaHV, TrangThai, NgayBD) được phủ bởi IX_DANGKYGOI_HV (MaHV leading,
-- INCLUDE NgayBD, TrangThai); KHÔNG tạo index (MaHV,TrangThai,NgayBD) riêng
-- vì trùng công dụng.
-- =============================================

-- IX_DANGKYGOI_HV: MaHV INCLUDE MaGoi, NgayBD, NgayHetHan, TrangThai, SoBuoiConLai
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.DANGKYGOI') AND name = N'IX_DANGKYGOI_HV')
BEGIN
    CREATE NONCLUSTERED INDEX IX_DANGKYGOI_HV ON dbo.DANGKYGOI (MaHV)
        INCLUDE (MaGoi, NgayBD, NgayHetHan, TrangThai, SoBuoiConLai);
END
ELSE
BEGIN
    DECLARE @id9 INT = (SELECT index_id FROM sys.indexes
                       WHERE object_id = OBJECT_ID(N'dbo.DANGKYGOI') AND name = N'IX_DANGKYGOI_HV');
    DECLARE @keys9 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.DANGKYGOI') AND ic.index_id = @id9 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs9 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.DANGKYGOI') AND ic.index_id = @id9 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys9 <> N'MaHV' OR @incs9 <> N'MaGoi,NgayBD,NgayHetHan,TrangThai,SoBuoiConLai'
        THROW 50038, N'IX_DANGKYGOI_HV tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- IX_DANGKYGOI_Goi: MaGoi, NgayBD, NgayHetHan INCLUDE MaHV, TrangThai, SoBuoiConLai
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.DANGKYGOI') AND name = N'IX_DANGKYGOI_Goi')
BEGIN
    CREATE NONCLUSTERED INDEX IX_DANGKYGOI_Goi ON dbo.DANGKYGOI (MaGoi, NgayBD, NgayHetHan)
        INCLUDE (MaHV, TrangThai, SoBuoiConLai);
END
ELSE
BEGIN
    DECLARE @id10 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.DANGKYGOI') AND name = N'IX_DANGKYGOI_Goi');
    DECLARE @keys10 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.DANGKYGOI') AND ic.index_id = @id10 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs10 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.DANGKYGOI') AND ic.index_id = @id10 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys10 <> N'MaGoi,NgayBD,NgayHetHan' OR @incs10 <> N'MaHV,TrangThai,SoBuoiConLai'
        THROW 50039, N'IX_DANGKYGOI_Goi tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- IX_DANGKYGOI_TrangThai (filtered): TrangThai INCLUDE MaHV, MaGoi WHERE TrangThai = N'Đang hoạt động'
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.DANGKYGOI') AND name = N'IX_DANGKYGOI_TrangThai')
BEGIN
    CREATE NONCLUSTERED INDEX IX_DANGKYGOI_TrangThai ON dbo.DANGKYGOI (TrangThai)
        INCLUDE (MaHV, MaGoi)
        WHERE TrangThai = N'Đang hoạt động';
END
ELSE
BEGIN
    DECLARE @id11 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.DANGKYGOI') AND name = N'IX_DANGKYGOI_TrangThai');
    DECLARE @hf11 BIT = (SELECT has_filter FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.DANGKYGOI') AND index_id = @id11);
    DECLARE @keys11 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.DANGKYGOI') AND ic.index_id = @id11 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs11 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.DANGKYGOI') AND ic.index_id = @id11 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @hf11 <> 1 OR @keys11 <> N'TrangThai' OR @incs11 <> N'MaHV,MaGoi'
        THROW 50040, N'IX_DANGKYGOI_TrangThai tồn tại nhưng filter/key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- =============================================
-- CONGTAC: hai index tổng hợp theo §11.1
-- =============================================

-- IX_CONGTAC_NV_Ngay: MaNV, NgayBD INCLUDE MaCN, NgayKT, LoaiPhanCong
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.CONGTAC') AND name = N'IX_CONGTAC_NV_Ngay')
BEGIN
    CREATE NONCLUSTERED INDEX IX_CONGTAC_NV_Ngay ON dbo.CONGTAC (MaNV, NgayBD)
        INCLUDE (MaCN, NgayKT, LoaiPhanCong);
END
ELSE
BEGIN
    DECLARE @id12 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.CONGTAC') AND name = N'IX_CONGTAC_NV_Ngay');
    DECLARE @keys12 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CONGTAC') AND ic.index_id = @id12 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs12 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CONGTAC') AND ic.index_id = @id12 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys12 <> N'MaNV,NgayBD' OR @incs12 <> N'MaCN,NgayKT,LoaiPhanCong'
        THROW 50041, N'IX_CONGTAC_NV_Ngay tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- IX_CONGTAC_CN_Ngay: MaCN, NgayBD INCLUDE MaNV, NgayKT, LoaiPhanCong
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.CONGTAC') AND name = N'IX_CONGTAC_CN_Ngay')
BEGIN
    CREATE NONCLUSTERED INDEX IX_CONGTAC_CN_Ngay ON dbo.CONGTAC (MaCN, NgayBD)
        INCLUDE (MaNV, NgayKT, LoaiPhanCong);
END
ELSE
BEGIN
    DECLARE @id13 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.CONGTAC') AND name = N'IX_CONGTAC_CN_Ngay');
    DECLARE @keys13 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CONGTAC') AND ic.index_id = @id13 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs13 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CONGTAC') AND ic.index_id = @id13 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys13 <> N'MaCN,NgayBD' OR @incs13 <> N'MaNV,NgayKT,LoaiPhanCong'
        THROW 50042, N'IX_CONGTAC_CN_Ngay tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- =============================================
-- HOADON: index theo §11.1
-- =============================================

-- IX_HOADON_HV: MaHV INCLUDE NgayLap, TongTien, TrangThai
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.HOADON') AND name = N'IX_HOADON_HV')
BEGIN
    CREATE NONCLUSTERED INDEX IX_HOADON_HV ON dbo.HOADON (MaHV)
        INCLUDE (NgayLap, TongTien, TrangThai);
END
ELSE
BEGIN
    DECLARE @id14 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.HOADON') AND name = N'IX_HOADON_HV');
    DECLARE @keys14 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.HOADON') AND ic.index_id = @id14 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs14 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.HOADON') AND ic.index_id = @id14 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys14 <> N'MaHV' OR @incs14 <> N'NgayLap,TongTien,TrangThai'
        THROW 50043, N'IX_HOADON_HV tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- IX_HOADON_NgayLap: NgayLap INCLUDE MaHD, TongTien, TrangThai, MaCN
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.HOADON') AND name = N'IX_HOADON_NgayLap')
BEGIN
    CREATE NONCLUSTERED INDEX IX_HOADON_NgayLap ON dbo.HOADON (NgayLap)
        INCLUDE (MaHD, TongTien, TrangThai, MaCN);
END
ELSE
BEGIN
    DECLARE @id15 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.HOADON') AND name = N'IX_HOADON_NgayLap');
    DECLARE @keys15 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.HOADON') AND ic.index_id = @id15 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs15 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.HOADON') AND ic.index_id = @id15 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys15 <> N'NgayLap' OR @incs15 <> N'MaHD,TongTien,TrangThai,MaCN'
        THROW 50044, N'IX_HOADON_NgayLap tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- IX_HOADON_TrangThai (filtered): TrangThai INCLUDE MaHD, NgayLap WHERE TrangThai = N'Đã thanh toán'
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.HOADON') AND name = N'IX_HOADON_TrangThai')
BEGIN
    CREATE NONCLUSTERED INDEX IX_HOADON_TrangThai ON dbo.HOADON (TrangThai)
        INCLUDE (MaHD, NgayLap)
        WHERE TrangThai = N'Đã thanh toán';
END
ELSE
BEGIN
    DECLARE @id16 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.HOADON') AND name = N'IX_HOADON_TrangThai');
    DECLARE @hf16 BIT = (SELECT has_filter FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.HOADON') AND index_id = @id16);
    DECLARE @keys16 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.HOADON') AND ic.index_id = @id16 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs16 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.HOADON') AND ic.index_id = @id16 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @hf16 <> 1 OR @keys16 <> N'TrangThai' OR @incs16 <> N'MaHD,NgayLap'
        THROW 50045, N'IX_HOADON_TrangThai tồn tại nhưng filter/key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- =============================================
-- CHITIETBANHANG: index theo §11.1
-- =============================================

-- IX_CTBH_HD: MaHD INCLUDE MaSP, MaGoi, SoLuong, DonGia
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.CHITIETBANHANG') AND name = N'IX_CTBH_HD')
BEGIN
    CREATE NONCLUSTERED INDEX IX_CTBH_HD ON dbo.CHITIETBANHANG (MaHD)
        INCLUDE (MaSP, MaGoi, SoLuong, DonGia);
END
ELSE
BEGIN
    DECLARE @id17 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.CHITIETBANHANG') AND name = N'IX_CTBH_HD');
    DECLARE @keys17 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CHITIETBANHANG') AND ic.index_id = @id17 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs17 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CHITIETBANHANG') AND ic.index_id = @id17 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys17 <> N'MaHD' OR @incs17 <> N'MaSP,MaGoi,SoLuong,DonGia'
        THROW 50046, N'IX_CTBH_HD tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- IX_CTBH_SP: MaSP INCLUDE MaHD, SoLuong, DonGia
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.CHITIETBANHANG') AND name = N'IX_CTBH_SP')
BEGIN
    CREATE NONCLUSTERED INDEX IX_CTBH_SP ON dbo.CHITIETBANHANG (MaSP)
        INCLUDE (MaHD, SoLuong, DonGia);
END
ELSE
BEGIN
    DECLARE @id18 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.CHITIETBANHANG') AND name = N'IX_CTBH_SP');
    DECLARE @keys18 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CHITIETBANHANG') AND ic.index_id = @id18 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs18 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CHITIETBANHANG') AND ic.index_id = @id18 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys18 <> N'MaSP' OR @incs18 <> N'MaHD,SoLuong,DonGia'
        THROW 50047, N'IX_CTBH_SP tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- IX_CTBH_Goi: MaGoi INCLUDE MaHD, SoLuong, DonGia
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.CHITIETBANHANG') AND name = N'IX_CTBH_Goi')
BEGIN
    CREATE NONCLUSTERED INDEX IX_CTBH_Goi ON dbo.CHITIETBANHANG (MaGoi)
        INCLUDE (MaHD, SoLuong, DonGia);
END
ELSE
BEGIN
    DECLARE @id19 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.CHITIETBANHANG') AND name = N'IX_CTBH_Goi');
    DECLARE @keys19 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CHITIETBANHANG') AND ic.index_id = @id19 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs19 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.CHITIETBANHANG') AND ic.index_id = @id19 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys19 <> N'MaGoi' OR @incs19 <> N'MaHD,SoLuong,DonGia'
        THROW 50048, N'IX_CTBH_Goi tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- =============================================
-- SANPHAM / GOIDICHVU / NHANVIEN / HLV / HOIVIEN: index theo §11.1
-- =============================================

-- IX_SANPHAM_Loai: LoaiSP INCLUDE TenSP, GiaBan, TrangThaiKD
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.SANPHAM') AND name = N'IX_SANPHAM_Loai')
BEGIN
    CREATE NONCLUSTERED INDEX IX_SANPHAM_Loai ON dbo.SANPHAM (LoaiSP)
        INCLUDE (TenSP, GiaBan, TrangThaiKD);
END
ELSE
BEGIN
    DECLARE @id20 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.SANPHAM') AND name = N'IX_SANPHAM_Loai');
    DECLARE @keys20 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.SANPHAM') AND ic.index_id = @id20 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs20 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.SANPHAM') AND ic.index_id = @id20 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys20 <> N'LoaiSP' OR @incs20 <> N'TenSP,GiaBan,TrangThaiKD'
        THROW 50049, N'IX_SANPHAM_Loai tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- IX_GOIDICHVU_Loai: LoaiGoi INCLUDE TenGoi, GiaTien, TrangThaiKD
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.GOIDICHVU') AND name = N'IX_GOIDICHVU_Loai')
BEGIN
    CREATE NONCLUSTERED INDEX IX_GOIDICHVU_Loai ON dbo.GOIDICHVU (LoaiGoi)
        INCLUDE (TenGoi, GiaTien, TrangThaiKD);
END
ELSE
BEGIN
    DECLARE @id21 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.GOIDICHVU') AND name = N'IX_GOIDICHVU_Loai');
    DECLARE @keys21 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.GOIDICHVU') AND ic.index_id = @id21 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs21 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.GOIDICHVU') AND ic.index_id = @id21 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys21 <> N'LoaiGoi' OR @incs21 <> N'TenGoi,GiaTien,TrangThaiKD'
        THROW 50050, N'IX_GOIDICHVU_Loai tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- IX_GOIDICHVU_TrangThai (filtered): TrangThaiKD INCLUDE MaGoi, TenGoi WHERE TrangThaiKD = N'Đang kinh doanh'
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.GOIDICHVU') AND name = N'IX_GOIDICHVU_TrangThai')
BEGIN
    CREATE NONCLUSTERED INDEX IX_GOIDICHVU_TrangThai ON dbo.GOIDICHVU (TrangThaiKD)
        INCLUDE (MaGoi, TenGoi)
        WHERE TrangThaiKD = N'Đang kinh doanh';
END
ELSE
BEGIN
    DECLARE @id22 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.GOIDICHVU') AND name = N'IX_GOIDICHVU_TrangThai');
    DECLARE @hf22 BIT = (SELECT has_filter FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.GOIDICHVU') AND index_id = @id22);
    DECLARE @keys22 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.GOIDICHVU') AND ic.index_id = @id22 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs22 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.GOIDICHVU') AND ic.index_id = @id22 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @hf22 <> 1 OR @keys22 <> N'TrangThaiKD' OR @incs22 <> N'MaGoi,TenGoi'
        THROW 50051, N'IX_GOIDICHVU_TrangThai tồn tại nhưng filter/key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- IX_NHANVIEN_ChucVu: ChucVu INCLUDE MaNV, HoTen, LuongCoBan
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.NHANVIEN') AND name = N'IX_NHANVIEN_ChucVu')
BEGIN
    CREATE NONCLUSTERED INDEX IX_NHANVIEN_ChucVu ON dbo.NHANVIEN (ChucVu)
        INCLUDE (MaNV, HoTen, LuongCoBan);
END
ELSE
BEGIN
    DECLARE @id23 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.NHANVIEN') AND name = N'IX_NHANVIEN_ChucVu');
    DECLARE @keys23 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.NHANVIEN') AND ic.index_id = @id23 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs23 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.NHANVIEN') AND ic.index_id = @id23 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys23 <> N'ChucVu' OR @incs23 <> N'MaNV,HoTen,LuongCoBan'
        THROW 50052, N'IX_NHANVIEN_ChucVu tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- IX_HLV_ChuyenMon: ChuyenMon INCLUDE MaNV, TyLeHoaHong
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.HLV') AND name = N'IX_HLV_ChuyenMon')
BEGIN
    CREATE NONCLUSTERED INDEX IX_HLV_ChuyenMon ON dbo.HLV (ChuyenMon)
        INCLUDE (MaNV, TyLeHoaHong);
END
ELSE
BEGIN
    DECLARE @id24 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.HLV') AND name = N'IX_HLV_ChuyenMon');
    DECLARE @keys24 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.HLV') AND ic.index_id = @id24 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs24 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.HLV') AND ic.index_id = @id24 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys24 <> N'ChuyenMon' OR @incs24 <> N'MaNV,TyLeHoaHong'
        THROW 50053, N'IX_HLV_ChuyenMon tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- IX_HOIVIEN_HangTV: HangTV INCLUDE MaHV, DiemLoyalty, ChiTieuNam
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.HOIVIEN') AND name = N'IX_HOIVIEN_HangTV')
BEGIN
    CREATE NONCLUSTERED INDEX IX_HOIVIEN_HangTV ON dbo.HOIVIEN (HangTV)
        INCLUDE (MaHV, DiemLoyalty, ChiTieuNam);
END
ELSE
BEGIN
    DECLARE @id25 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.HOIVIEN') AND name = N'IX_HOIVIEN_HangTV');
    DECLARE @keys25 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.HOIVIEN') AND ic.index_id = @id25 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs25 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.HOIVIEN') AND ic.index_id = @id25 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys25 <> N'HangTV' OR @incs25 <> N'MaHV,DiemLoyalty,ChiTieuNam'
        THROW 50054, N'IX_HOIVIEN_HangTV tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- =============================================
-- TONKHO: filtered index (SoLuongTon <= NguongTonToiThieu) KHÔNG được hỗ trợ
-- (so sánh hai cột trong filter predicate). Thay bằng index THƯỜNG.
-- - IX_TONKHO_SoLuong: thường, (SoLuongTon) INCLUDE (NguongTonToiThieu) — không filter.
-- - IX_TONKHO_MaCN: (MaCN) INCLUDE (MaSP, SoLuongTon) theo §11.1.
-- =============================================

-- IX_TONKHO_SoLuong (thường, KHÔNG filtered).
-- Lưu ý: index CẦN BENCHMARK — chưa khẳng định chắc chắn tối ưu cho truy vấn
-- cảnh báo tồn thấp; predicate hai cột (SoLuongTon <= NguongTonToiThieu) không
-- hợp lệ trong filtered index nên dùng index thường. Không thêm cột vào TONKHO.
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.TONKHO') AND name = N'IX_TONKHO_SoLuong')
BEGIN
    CREATE NONCLUSTERED INDEX IX_TONKHO_SoLuong ON dbo.TONKHO (SoLuongTon)
        INCLUDE (NguongTonToiThieu);
END
ELSE
BEGIN
    DECLARE @id26 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.TONKHO') AND name = N'IX_TONKHO_SoLuong');
    DECLARE @hf26 BIT = (SELECT has_filter FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.TONKHO') AND index_id = @id26);
    DECLARE @keys26 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.TONKHO') AND ic.index_id = @id26 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs26 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.TONKHO') AND ic.index_id = @id26 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @hf26 <> 0 OR @keys26 <> N'SoLuongTon' OR @incs26 <> N'NguongTonToiThieu'
        THROW 50055, N'IX_TONKHO_SoLuong tồn tại nhưng phải là index THƯỜNG (không filter) với (SoLuongTon) INCLUDE (NguongTonToiThieu). Xử lý riêng.', 1;
END

-- IX_TONKHO_MaCN: MaCN INCLUDE MaSP, SoLuongTon
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.TONKHO') AND name = N'IX_TONKHO_MaCN')
BEGIN
    CREATE NONCLUSTERED INDEX IX_TONKHO_MaCN ON dbo.TONKHO (MaCN)
        INCLUDE (MaSP, SoLuongTon);
END
ELSE
BEGIN
    DECLARE @id27 INT = (SELECT index_id FROM sys.indexes
                        WHERE object_id = OBJECT_ID(N'dbo.TONKHO') AND name = N'IX_TONKHO_MaCN');
    DECLARE @keys27 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.TONKHO') AND ic.index_id = @id27 AND ic.is_included_column = 0
        ORDER BY ic.key_ordinal FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    DECLARE @incs27 NVARCHAR(MAX) = (SELECT STUFF((SELECT ',' + COL_NAME(ic.object_id, ic.column_id)
        FROM sys.index_columns ic
        WHERE ic.object_id = OBJECT_ID(N'dbo.TONKHO') AND ic.index_id = @id27 AND ic.is_included_column = 1
        ORDER BY ic.index_column_id FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N''));
    IF @keys27 <> N'MaCN' OR @incs27 <> N'MaSP,SoLuongTon'
        THROW 50056, N'IX_TONKHO_MaCN tồn tại nhưng cấu trúc key/include không khớp thiết kế. Xử lý riêng.', 1;
END

-- =============================================
-- GHI NHẬT:
--   - PK/UK được tạo trong 03_Constraints.sql (CHECKIN PK NONCLUSTERED nonpartitioned).
--   - Các index trên là các IX_/filtered theo §11.1, không trùng PK/UK.
--   - Không DROP INDEX trong file này.
-- =============================================
