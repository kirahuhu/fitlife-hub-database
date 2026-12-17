-- =============================================
-- File: 01_Partitioning_CheckIn.sql
-- Mục tiêu: Tạo Partition Function và Partition Scheme
--             cho CHECKIN theo cột TGVao (theo tháng) — PHƯƠNG ÁN A
-- Thứ tự chạy: 2/7
-- AN TOÀN: KHÔNG DROP partition scheme/function, KHÔNG DROP constraint.
--          Chỉ tạo nếu chưa tồn tại. Nếu đã tồn tại nhưng KHÔNG khớp
--          cấu hình -> THROW và yêu cầu xử lý riêng (không tự tạo lại/xóa).
-- Metadata:
--   - Dùng sys.destination_data_spaces (partition_scheme_id, destination_id, data_space_id),
--     KHÔNG dùng sys.destinations (view không đúng ngữ nghĩa).
-- =============================================

USE FitLifeHub;
GO

-- =============================================
-- 1. Partition Function PF_CheckIn_ByMonth
--    Kiểm tra: đúng tên, RANGE RIGHT, 13 boundary
--    (2026-01-01 .. 2027-01-01), fanout = 14.
--    Lưu ý: sys.partition_functions KHÔNG lộ kiểu dữ liệu của hàm;
--    kiểu DATETIME2 được quy định tại CREATE PARTITION FUNCTION
--    và xác nhận gián tiếp qua cột CHECKIN.TGVao (bước 02/04).
-- =============================================
IF NOT EXISTS (SELECT 1 FROM sys.partition_functions WHERE name = N'PF_CheckIn_ByMonth')
BEGIN
    CREATE PARTITION FUNCTION PF_CheckIn_ByMonth (DATETIME2)
    AS RANGE RIGHT FOR VALUES (
        '2026-01-01', '2026-02-01', '2026-03-01', '2026-04-01',
        '2026-05-01', '2026-06-01', '2026-07-01', '2026-08-01',
        '2026-09-01', '2026-10-01', '2026-11-01', '2026-12-01',
        '2027-01-01'
    );
END
ELSE
BEGIN
    DECLARE @fn_id INT =
        (SELECT function_id FROM sys.partition_functions WHERE name = N'PF_CheckIn_ByMonth');
    DECLARE @fn_right BIT =
        (SELECT boundary_value_on_right FROM sys.partition_functions WHERE function_id = @fn_id);
    DECLARE @boundary_count INT =
        (SELECT COUNT(*) FROM sys.partition_range_values WHERE function_id = @fn_id);
    DECLARE @min_boundary DATETIME2 =
        (SELECT MIN(CAST(value AS DATETIME2)) FROM sys.partition_range_values WHERE function_id = @fn_id);
    DECLARE @max_boundary DATETIME2 =
        (SELECT MAX(CAST(value AS DATETIME2)) FROM sys.partition_range_values WHERE function_id = @fn_id);

    -- RANGE RIGHT: boundary_value_on_right = 1
    IF @fn_right <> 1
        THROW 50001, N'PF_CheckIn_ByMonth tồn tại nhưng không phải RANGE RIGHT (boundary_value_on_right <> 1). Xử lý riêng.', 1;

    IF @boundary_count <> 13
        THROW 50002, N'PF_CheckIn_ByMonth tồn tại nhưng số boundary không đúng (mong đợi 13). Xử lý riêng.', 1;

    IF @min_boundary <> CONVERT(DATETIME2, '2026-01-01') OR @max_boundary <> CONVERT(DATETIME2, '2027-01-01')
        THROW 50003, N'PF_CheckIn_ByMonth tồn tại nhưng boundary không đúng (mong đợi 2026-01-01 .. 2027-01-01). Xử lý riêng.', 1;

    -- Fanout = số partition = số boundary + 1 = 14
    IF (@boundary_count + 1) <> 14
        THROW 50004, N'PF_CheckIn_ByMonth tồn tại nhưng fanout không đúng (mong đợi 14). Xử lý riêng.', 1;
END

GO

-- =============================================
-- 2. Partition Scheme PS_CheckIn_ByMonth -> ALL TO [PRIMARY]
--    Kiểm tra: đúng PF, đúng số partition (14), mọi partition
--    trỏ tới filegroup PRIMARY (qua sys.destination_data_spaces).
-- =============================================
IF NOT EXISTS (SELECT 1 FROM sys.partition_schemes WHERE name = N'PS_CheckIn_ByMonth')
BEGIN
    CREATE PARTITION SCHEME PS_CheckIn_ByMonth
    AS PARTITION PF_CheckIn_ByMonth
    ALL TO ([PRIMARY]);
END
ELSE
BEGIN
    DECLARE @scheme_id INT =
        (SELECT data_space_id FROM sys.partition_schemes WHERE name = N'PS_CheckIn_ByMonth');
    DECLARE @scheme_fn_id INT =
        (SELECT function_id FROM sys.partition_schemes WHERE name = N'PS_CheckIn_ByMonth');
    DECLARE @target_fn_id INT =
        (SELECT function_id FROM sys.partition_functions WHERE name = N'PF_CheckIn_ByMonth');
    DECLARE @primary_fg_id INT =
        (SELECT data_space_id FROM sys.filegroups WHERE name = N'PRIMARY');
    DECLARE @scheme_boundaries INT =
        (SELECT COUNT(*) FROM sys.partition_range_values WHERE function_id = @scheme_fn_id);
    DECLARE @dest_nonprimary INT =
        (SELECT COUNT(*) FROM sys.destination_data_spaces
         WHERE partition_scheme_id = @scheme_id AND data_space_id <> @primary_fg_id);

    IF @scheme_fn_id <> @target_fn_id
        THROW 50005, N'PS_CheckIn_ByMonth tồn tại nhưng dùng hàm phân vùng khác. Xử lý riêng.', 1;

    -- Số partition THẬT = số boundary của PF gắn vào scheme + 1.
    -- KHÔNG dùng COUNT(*) trên sys.destination_data_spaces để đếm partition:
    -- view này trả về partitions + 1 dòng (kể cả khi scheme đúng), nên sẽ
    -- false-positive THROW. Dùng sys.partition_range_values (đầy đúng).
    IF @scheme_boundaries + 1 <> 14
        THROW 50006, N'PS_CheckIn_ByMonth tồn tại nhưng không đúng số partition (mong đợi 14). Xử lý riêng.', 1;

    IF @dest_nonprimary > 0
        THROW 50007, N'PS_CheckIn_ByMonth tồn tại nhưng có partition trỏ tới filegroup không phải PRIMARY. Xử lý riêng.', 1;
END

GO

-- Hướng dẫn mở rộng partition (không tự động trong script):
--   ALTER PARTITION FUNCTION PF_CheckIn_ByMonth() SPLIT RANGE ('YYYY-MM-01');
-- KHÔNG triển khai Partition Switching trong Phase 1 (đề cương không bắt buộc).
-- KHÔNG có DROP PARTITION SCHEME / DROP PARTITION FUNCTION / DROP CONSTRAINT trong file này.
