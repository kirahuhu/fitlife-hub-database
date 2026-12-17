-- =============================================
-- File: Maintenance_Partition_CheckIn.sql
-- Mục tiêu: Bảo trì partition hàng tháng cho CHECKIN (Phương án A)
-- Thứ tự chạy: KHÔNG thuộc luồng 1-7 — chạy THỦ CÔNG trong khung bảo trì
-- AN TOÀN / QUY ĐỊNH:
--   - KHÔNG tự chạy maintenance: mặc định @do_split = 0; chỉ SPLIT khi operator
--     đặt @do_split = 1 SAU khi đã kiểm tra các điều kiện bên dưới.
--   - Trước MỖI SPLIT: chạy
--       ALTER PARTITION SCHEME PS_CheckIn_ByMonth NEXT USED [PRIMARY];
--     (sau SPLIT, NEXT USED không tự được chọn cho lần SPLIT tiếp theo).
--   - KHÔNG MERGE partition. KHÔNG DROP Partition Function/Scheme/Constraint.
--   - KHÔNG SPLIT trùng boundary (THROW nếu boundary đã tồn tại).
--   - SPLIT ảnh hưởng TẤT CẢ bảng/index dùng chung PF_CheckIn_ByMonth
--     (mọi partition scheme + partitioned index trùng function). Xem A3/A4.
--   - Bảo đảm filegroup [PRIMARY] tồn tại và ONLINE; database ONLINE.
--   - Không tạo Stored Procedure / Function / Trigger / dữ liệu kiểm thử.
--   - Nên backup; chạy trong khung bảo trì; theo dõi log/blocking.
-- =============================================

USE FitLifeHub;
GO

-- =============================================
-- 0. Trạng thái & THỜI ĐIỂM (phân biệt NGÀY BOUNDARY và NGÀY THỰC HIỆN SPLIT)
--   - PF_CheckIn_ByMonth: RANGE RIGHT trên DATETIME2 TGVao
--   - 13 boundary: 2026-01-01 .. 2027-01-01 -> 14 partition
--   - Partition cuối: [2027-01-01, ∞)  <-- chứa dữ liệu 2027+ (tương lai/lớn)
--   - Boundary cần bổ sung (lần đầu): 2027-02-01
--       => SPLIT tạo partition [2027-01-01, 2027-02-01) rỗng cho THÁNG 01/2027.
--   - NGÀY THỰC HIỆN SPLIT (execution date) đề xuất: TRƯỚC 2027-01-01
--     (lý tưởng nhất là 31/12/2026). KHÔNG chờ đến 2027-02-01, vì lúc đó
--     partition [2027-01-01, ∞) đã có dữ liệu 01/2027 -> SPLIT sẽ xử lý dữ liệu.
--   - Quy ước: boundary = giá trị truyền vào SPLIT RANGE;
--     execution date = thời điểm chạy lệnh SPLIT.
-- =============================================

-- =============================================
-- A. Chẩn đoán (chỉ SELECT) — boundary, phân loại, scheme/index dùng chung, filegroup
-- =============================================
DECLARE @fn_id INT = (SELECT function_id FROM sys.partition_functions WHERE name = N'PF_CheckIn_ByMonth');
DECLARE @as_of DATE = GETDATE();
DECLARE @month_start DATE = DATEFROMPARTS(YEAR(@as_of), MONTH(@as_of), 1);
DECLARE @next_month_start DATE = DATEADD(month, 1, @month_start);

-- A1. Liệt kê boundary & phân loại lịch sử / hiện tại / tương lai
SELECT
    ROW_NUMBER() OVER (ORDER BY value) AS boundary_no,
    value AS boundary,
    LEAD(value) OVER (ORDER BY value) AS next_boundary,
    CASE
        WHEN LEAD(value) OVER (ORDER BY value) IS NULL THEN N'Future/large [>= boundary]'
        WHEN value < @month_start THEN N'Historical boundary'
        WHEN value < @next_month_start THEN N'Current-month boundary'
        ELSE N'Future boundary'
    END AS label
FROM sys.partition_range_values
WHERE function_id = @fn_id
ORDER BY value;

-- A2. Tóm tắt: max boundary, partition cuối [max, ∞), boundary tiếp theo cần thêm
SELECT
    MAX(value) AS max_boundary,
    DATEADD(month, 1, DATEFROMPARTS(YEAR(MAX(value)), MONTH(MAX(value)), 1)) AS next_boundary_to_add
FROM sys.partition_range_values
WHERE function_id = @fn_id;

-- A3. Các partition scheme DÙNG CHUNG PF_CheckIn_ByMonth (SPLIT ảnh hưởng tất cả)
SELECT ps.name AS partition_scheme, ps.data_space_id
FROM sys.partition_schemes ps
WHERE ps.function_id = @fn_id;

-- A4. Các index partitioned trên các scheme đó (bảng/index sẽ bị SPLIT ảnh hưởng)
SELECT i.object_id, i.name AS index_name, i.type_desc, ps.name AS partition_scheme
FROM sys.indexes i
JOIN sys.partition_schemes ps ON i.data_space_id = ps.data_space_id
WHERE ps.function_id = @fn_id;

-- A5. Filegroup [PRIMARY] tồn tại? database ONLINE? data files ONLINE?
SELECT
    CASE WHEN EXISTS (SELECT 1 FROM sys.filegroups WHERE name = N'PRIMARY') THEN 1 ELSE 0 END AS primary_fg_exists,
    CASE WHEN EXISTS (SELECT 1 FROM sys.databases WHERE name = DB_NAME() AND state_desc = N'ONLINE') THEN 1 ELSE 0 END AS db_online,
    CASE WHEN NOT EXISTS (SELECT 1 FROM sys.database_files WHERE type_desc = N'ROWS' AND state_desc <> N'ONLINE') THEN 1 ELSE 0 END AS rows_files_online;
GO

-- =============================================
-- B. Kiểm tra an toàn + SPLIT thủ công (một batch để biến @next_boundary còn scope)
--   - Boundary đã tồn tại -> THROW (không split trùng).
--   - Filegroup PRIMARY tồn tại + database ONLINE + data files ONLINE.
--   - SPLIT chỉ chạy khi @do_split = 1 (mặc định 0 => không tự chạy).
--   - Trước SPLIT: NEXT USED [PRIMARY] (bắt buộc; sau SPLIT không tự chọn lại).
-- =============================================
DECLARE @fn_id2 INT = (SELECT function_id FROM sys.partition_functions WHERE name = N'PF_CheckIn_ByMonth');
DECLARE @max_boundary DATETIME2 =
    (SELECT MAX(value) FROM sys.partition_range_values WHERE function_id = @fn_id2);
DECLARE @next_boundary DATETIME2 =
    DATEADD(month, 1, DATEFROMPARTS(YEAR(@max_boundary), MONTH(@max_boundary), 1));

-- B0. Kiểm tra PF là RANGE RIGHT (giữ thiết kế A)
DECLARE @fn_right BIT = (SELECT boundary_value_on_right FROM sys.partition_functions WHERE function_id = @fn_id2);
IF @fn_right <> 1
    THROW 50104, N'PF_CheckIn_ByMonth không phải RANGE RIGHT — dừng, xử lý riêng.', 1;

-- B1. Boundary kế tiếp đã tồn tại? -> THROW, KHÔNG split trùng
IF EXISTS (
    SELECT 1 FROM sys.partition_range_values
    WHERE function_id = @fn_id2 AND value = @next_boundary
)
BEGIN
    THROW 50100, N'Boundary kế tiếp đã tồn tại — không split trùng. Không làm gì.', 1;
END

-- B2. Filegroup [PRIMARY] tồn tại + database ONLINE + data files ONLINE
IF NOT EXISTS (SELECT 1 FROM sys.filegroups WHERE name = N'PRIMARY')
    THROW 50101, N'Filegroup PRIMARY không tồn tại.', 1;
IF NOT EXISTS (SELECT 1 FROM sys.databases WHERE name = DB_NAME() AND state_desc = N'ONLINE')
    THROW 50102, N'Database không ONLINE.', 1;
IF EXISTS (SELECT 1 FROM sys.database_files WHERE type_desc = N'ROWS' AND state_desc <> N'ONLINE')
    THROW 50103, N'Có data file không ONLINE — kiểm tra filegroup trước khi SPLIT.', 1;

PRINT N'Sẵn sàng SPLIT boundary ' + CONVERT(NVARCHAR(30), @next_boundary, 126)
    + N' (lần đầu: chạy TRƯỚC 2027-01-01). Mặc định KHÔNG tự chạy.';

-- B3. SPLIT thủ công: mặc định @do_split = 0; operator đặt = 1 sau khi kiểm tra
DECLARE @do_split BIT = 0;
IF @do_split = 1
BEGIN
    -- NEXT USED trước MỖI SPLIT (sau SPLIT, NEXT USED không tự chọn cho lần sau)
    ALTER PARTITION SCHEME PS_CheckIn_ByMonth NEXT USED [PRIMARY];
    -- Nếu phiên bản SQL Server yêu cầu hằng số, thay @next_boundary bằng literal tương ứng.
    ALTER PARTITION FUNCTION PF_CheckIn_ByMonth() SPLIT RANGE (@next_boundary);
    PRINT N'Đã SPLIT ' + CONVERT(NVARCHAR(30), @next_boundary, 126) + N'. Nhớ NEXT USED trước lần SPLIT sau.';
END
ELSE
BEGIN
    PRINT N'Chưa SPLIT (@do_split = 0). Sao chép khối B3, đặt @do_split = 1 và chạy lại khi đã kiểm tra.';
END
GO

-- =============================================
-- C. Lịch bảo trì hàng tháng & rủi ro
--   Lịch: mỗi tháng, TRƯỚC khi tháng M bắt đầu, thêm boundary (M+1)-01
--         (= max hiện tại + 1 tháng) để M có partition rỗng.
--         - Lần đầu: trước 2027-01-01 thêm 2027-02-01 (lý tưởng 31/12/2026).
--         - Rồi: trước 2027-02-01 thêm 2027-03-01;
--                 trước 2027-03-01 thêm 2027-04-01; ... (hàng tháng).
--         - Mỗi lần chạy: giữ NEXT USED [PRIMARY] trước SPLIT.
--   Rủi ro SPLIT partition ĐÃ có dữ liệu:
--     - Tốn I/O/log, có thể lâu; blocking/lock trên bảng/index bị split.
--     - Partition lớn -> SPLIT tốn nhiều log và thời gian; cần khung bảo trì + backup.
--     - Nếu không kiểm tra boundary/filegroup/scheme -> lỗi hoặc split sai.
--     - Không MERGE / không DROP PF/SCHEME. "Lùi" split phải xử lý thủ công.
--   Đặc biệt theo dõi dữ liệu từ 01/2027: partition [2027-01-01, ∞) cần
--   split 2027-02-01 TRƯỚC 2027-01-01 để giữ partition rỗng cho tháng 01/2027.
-- =============================================