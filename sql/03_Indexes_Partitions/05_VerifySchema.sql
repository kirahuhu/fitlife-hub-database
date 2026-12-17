-- =============================================
-- File: 05_VerifySchema.sql
-- Mục tiêu: Truy vấn metadata để xác minh schema (chỉ đọc catalog)
-- Thứ tự chạy: 6/7 (tuỳ chọn)
-- AN TOÀN: Toàn bộ chỉ SELECT. Không DROP/ALTER/INSERT/DELETE/TRUNCATE.
-- =============================================

USE FitLifeHub;
GO

-- ============================================================
-- A. DANH SÁCH PK và UNIQUE (dùng sys.key_constraints + sys.indexes + sys.index_columns)
--    KHÔNG dùng kc.parent_column_id. Hiển thị cột theo thứ tự khóa.
-- ============================================================
SELECT
    t.name AS TenBang,
    i.name AS TenIndex,
    CASE WHEN i.is_primary_key = 1 THEN N'PK' ELSE N'UNIQUE' END AS LoaiKhoa,
    i.is_unique AS LaUnique,
    ic.key_ordinal AS ThuTuKhoa,
    COL_NAME(ic.object_id, ic.column_id) AS TenCot,
    ty.name AS KieuData,
    c.max_length AS DoDayByte,
    c.precision AS Precision,
    c.scale AS Scale,
    c.is_nullable AS NullKhong
FROM sys.key_constraints kc
JOIN sys.tables t ON kc.parent_object_id = t.object_id
JOIN sys.indexes i ON i.object_id = kc.parent_object_id AND i.index_id = kc.unique_index_id
JOIN sys.index_columns ic
     ON ic.object_id = i.object_id AND ic.index_id = i.index_id AND ic.is_included_column = 0
JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
JOIN sys.types ty ON c.user_type_id = ty.user_type_id
WHERE t.schema_id = SCHEMA_ID(N'dbo')
ORDER BY t.name, i.name, ic.key_ordinal;

-- ============================================================
-- B. PARTITION FUNCTION PF_CheckIn_ByMonth
--    Dùng boundary_value_on_right (không dùng _desc) và CASE hiển thị
--    RANGE RIGHT / RANGE LEFT; boundary, số boundary, fanout.
-- ============================================================
SELECT
    pf.name AS TenHamPhanVung,
    CASE WHEN pf.boundary_value_on_right = 1 THEN N'RANGE RIGHT' ELSE N'RANGE LEFT' END AS LoaiPhanVung,
    (SELECT COUNT(*) FROM sys.partition_range_values prv WHERE prv.function_id = pf.function_id) AS SoBoundary,
    (SELECT MIN(value) FROM sys.partition_range_values prv WHERE prv.function_id = pf.function_id) AS BoundaryMin,
    (SELECT MAX(value) FROM sys.partition_range_values prv WHERE prv.function_id = pf.function_id) AS BoundaryMax,
    (SELECT COUNT(*) FROM sys.partition_range_values prv WHERE prv.function_id = pf.function_id) + 1 AS Fanout
FROM sys.partition_functions pf
WHERE pf.name = N'PF_CheckIn_ByMonth';

-- ============================================================
-- C. PARTITION SCHEME PS_CheckIn_ByMonth (dùng sys.destination_data_spaces)
--    Hiển thị từng partition (destination_id) và filegroup tương ứng.
-- ============================================================
SELECT
    ps.name AS TenScheme,
    pf.name AS TenHamPhanVung,
    dds.destination_id AS SoThuTuPartition,
    dds.data_space_id AS DataSpaceId,
    ds.name AS TenFilegroup
FROM sys.partition_schemes ps
JOIN sys.partition_functions pf ON ps.function_id = pf.function_id
LEFT JOIN sys.destination_data_spaces dds ON dds.partition_scheme_id = ps.data_space_id
LEFT JOIN sys.data_spaces ds ON ds.data_space_id = dds.data_space_id
WHERE ps.name = N'PS_CheckIn_ByMonth'
ORDER BY dds.destination_id;

-- ============================================================
-- D1. INDEX: type, unique, PK, filter, partition scheme, alignment
--     (Partitioning column cho CHECKIN = TGVao; SQL Server không lộ
--      cột phân vùng theo từng index trong sys.indexes/sys.index_columns,
--      nên hiển thị cho các index CHECKIN đã biết; còn lại NULL.)
-- ============================================================
SELECT
    t.name AS TenBang,
    i.name AS TenIndex,
    i.type_desc AS LoaiIndex,
    i.is_unique AS LaUnique,
    i.is_primary_key AS LaPK,
    i.is_unique_constraint AS LaUniqueConstraint,
    i.has_filter AS CoFilter,
    CASE WHEN i.data_space_id IN (SELECT data_space_id FROM sys.partition_schemes)
         THEN (SELECT ps.name FROM sys.partition_schemes ps WHERE ps.data_space_id = i.data_space_id)
    END AS TenPartitionScheme,
    CASE WHEN i.data_space_id IN (SELECT data_space_id FROM sys.partition_schemes)
         THEN N'Partitioned/Aligned' ELSE N'Nonpartitioned/Nonaligned' END AS Alignment,
    CASE WHEN i.object_id = OBJECT_ID(N'dbo.CHECKIN')
              AND i.data_space_id IN (SELECT data_space_id FROM sys.partition_schemes)
         THEN N'TGVao' END AS PartitioningColumn,
    i.fill_factor AS [FillFactor]
FROM sys.indexes i
JOIN sys.tables t ON i.object_id = t.object_id
WHERE t.schema_id = SCHEMA_ID(N'dbo')
  AND i.is_hypothetical = 0
ORDER BY t.name, i.name;

-- D2. CHI TIẾT CỘT INDEX: key theo key_ordinal và included columns
SELECT
    t.name AS TenBang,
    i.name AS TenIndex,
    CASE WHEN ic.is_included_column = 1 THEN N'Included' ELSE N'Key' END AS LoaiCot,
    ic.key_ordinal AS ThuTuKey,
    ic.index_column_id AS ThuTuIndexColumn,
    COL_NAME(ic.object_id, ic.column_id) AS TenCot,
    ty.name AS KieuData
FROM sys.indexes i
JOIN sys.tables t ON i.object_id = t.object_id
JOIN sys.index_columns ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
JOIN sys.types ty ON c.user_type_id = ty.user_type_id
WHERE t.schema_id = SCHEMA_ID(N'dbo')
  AND i.is_hypothetical = 0
ORDER BY t.name, i.name, ic.index_column_id;

-- ============================================================
-- E. RÀNG BUỘC: CHECK, DEFAULT, FK (và PK/UNIQUE ở mục A)
--    Kèm cấu trúc cột và kiểu dữ liệu.
-- ============================================================

-- E1. CHECK CONSTRAINT (definition + cột liên quan)
SELECT
    t.name AS TenBang,
    cc.name AS TenCheck,
    cc.is_disabled AS BiTat,
    cc.definition AS DinhNghia
FROM sys.check_constraints cc
JOIN sys.tables t ON cc.parent_object_id = t.object_id
WHERE t.schema_id = SCHEMA_ID(N'dbo')
ORDER BY t.name, cc.name;

-- E2. DEFAULT CONSTRAINT (cột + kiểu + definition)
SELECT
    t.name AS TenBang,
    COL_NAME(dc.parent_object_id, dc.parent_column_id) AS TenCot,
    ty.name AS KieuData,
    dc.name AS TenDefault,
    dc.definition AS DinhNghia
FROM sys.default_constraints dc
JOIN sys.tables t ON dc.parent_object_id = t.object_id
JOIN sys.columns c ON c.object_id = dc.parent_object_id AND c.column_id = dc.parent_column_id
JOIN sys.types ty ON c.user_type_id = ty.user_type_id
WHERE t.schema_id = SCHEMA_ID(N'dbo')
ORDER BY t.name, TenCot;

-- E3. FOREIGN KEY (cột nguồn/cột đích + kiểu dữ liệu)
SELECT
    OBJECT_NAME(fk.parent_object_id) AS BangNguon,
    COL_NAME(fkc.parent_object_id, fkc.parent_column_id) AS CotNguon,
    ty_ng.name AS KieuNguon,
    OBJECT_NAME(fk.referenced_object_id) AS BangDich,
    COL_NAME(fkc.referenced_object_id, fkc.referenced_column_id) AS CotDich,
    ty_dc.name AS KieuDich,
    fk.name AS TenFK,
    fk.delete_referential_action_desc AS HanhDongXoa,
    fk.update_referential_action_desc AS HanhDongCapNhat
FROM sys.foreign_keys fk
JOIN sys.foreign_key_columns fkc ON fk.object_id = fkc.constraint_object_id
JOIN sys.columns cn ON cn.object_id = fkc.parent_object_id AND cn.column_id = fkc.parent_column_id
JOIN sys.columns cd ON cd.object_id = fkc.referenced_object_id AND cd.column_id = fkc.referenced_column_id
JOIN sys.types ty_ng ON cn.user_type_id = ty_ng.user_type_id
JOIN sys.types ty_dc ON cd.user_type_id = ty_dc.user_type_id
WHERE OBJECT_SCHEMA_NAME(fk.parent_object_id) = N'dbo'
ORDER BY BangNguon, TenFK, CotNguon;

-- E4. Tổng hợp số lượng ràng buộc theo loại (báo cáo nhanh)
--    Dùng kc.type_desc (chuỗi) để gộp, rồi map nhãn ở ngoài.
--    (kc.type ở bản SQL này trả về chuỗi 'PK'/'UQ', gây lỗi ép 'PK' -> int
--     khi GROUP BY/so sánh với số.)
SELECT CASE x.kc_type
         WHEN N'PRIMARY_KEY_CONSTRAINT' THEN N'PK'
         WHEN N'UNIQUE_CONSTRAINT' THEN N'UNIQUE'
         ELSE N'Khac'
       END AS Loai,
    x.SoLuong
FROM (
    SELECT kc.type_desc AS kc_type, COUNT(*) AS SoLuong
    FROM sys.key_constraints kc
    JOIN sys.tables t ON kc.parent_object_id = t.object_id
    WHERE t.schema_id = SCHEMA_ID(N'dbo')
    GROUP BY kc.type_desc
) x
ORDER BY x.kc_type;
