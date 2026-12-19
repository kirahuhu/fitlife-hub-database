# Runbook — FitLife Hub Mức Vật lý

## 0. Chuẩn bị
- VS Code + extension SQL Server (tùy chọn), `sqlcmd`, SQL Server 2022 ở `localhost\MSSQL2022`, login Windows có quyền trên `FitLifeHub`.
- Kiểm tra: `sqlcmd -S localhost\MSSQL2022 -E -C -Q "SELECT @@SERVERNAME, DB_NAME(), SERVERPROPERTY('ProductVersion'), SUSER_SNAME()"` (nhớ `USE FitLifeHub` khi cần).
- Sao lưu dev trước khi chạy script thay đổi/perf nếu cần. Không chạy `99_Reset_DevOnly.sql`.

## 1. Luồng foundation (nếu cần dựng lại) — thường 1–7
1. `sql\00_Database\00_CreateDatabase.sql`
2. `sql\03_Indexes_Partitions\01_Partitioning_CheckIn.sql`
3. `sql\01_Tables\02_CreateTables.sql`
4. `sql\02_Constraints\03_Constraints.sql`
5. `sql\03_Indexes_Partitions\04_Indexes.sql`
6. `sql\03_Indexes_Partitions\05_VerifySchema.sql`
7. `sql\06_Data\01_SeedReferenceData.sql`
- Các script này idempotent/fail-fast; không DROP bảng/index/constraint trong luồng thường.

## 2. Triển khai objects nghiệp vụ (thứ tự)
1. `sql\04_Procedures_Functions_Triggers\01_TTp_ChiTietHoaDon.sql`
2. `...\02_Seq_MaHD.sql`
3. `...\03_sp_LapHoaDon.sql`
4. `...\04_Sequences_Extra.sql` (Seq_MaDKG/MaLH)
5. `...\05_sp_ThanhToanHoaDon.sql`
6. `...\06_sp_DatLichPT.sql`
7. `...\09_functions.sql`
8. `...\10_sp_CheckIn.sql`
9. `...\11_sp_CheckOut.sql`
10. `...\12_trg_LICHHENPT_KhongTrungLich.sql`
11. `...\13_views.sql`
- Chạy từng file bằng `sqlcmd -b`; nếu lỗi, đọc message và sửa source trước khi chạy lại. Không xóa object để tạo lại nếu chưa phân tích.

## 3. Chạy test
- `sqlcmd -b -i tests\Functional\Test_sp_LapHoaDon.sql` — kỳ vọng 15/15 PASS, final baseline.
- `sqlcmd -b -i tests\Functional\Test_sp_ThanhToanHoaDon.sql` — 8/8 PASS.
- `sqlcmd -b -i tests\Functional\Test_sp_DatLichPT.sql` — 7/7 PASS.
- `sqlcmd -b -i tests\Functional\Test_CheckIn_Functions_Trigger.sql` — PASS (Case 8/4/5/6 in output; Case 1/3/7 assertions trước Case 8).
- Test dùng transaction rollback/dọn; nếu thấy dữ liệu test còn lại, kiểm tra HOADON/CHITIETBANHANG/DANGKYGOI/CHECKIN/LICHHENPT và dọn bằng transaction có kiểm soát (không xóa seed).
- Xem exit code (`-b`): 0 = PASS; khác 0 = FAIL/Blocked, đọc lỗi.

## 4. Benchmark (DB riêng FitLifeHub_Benchmark)
1. `sql\07_Benchmarks\01_Create_BenchDB.sql` — clone FitLifeHub (BACKUP COPY_ONLY + RESTORE) thành FitLifeHub_Benchmark.
2. `sql\07_Benchmarks\02_Generate_BenchData.sql` — sinh 1.000.000 CHECKIN, 120.000 HOADON, 240.000 CHITIETBANHANG, 100.000 HOIVIEN, 80.000 DANGKYGOI, 78.546 LICHHENPT + bảng `CHECKIN_KhongPartition` (~40 giây).
3. `sql\07_Benchmarks\03_Validate_BenchData.sql` — số dòng, phân bố partition, constraint trusted, trùng lịch PT.
4. `04_Benchmark_Index.sql`, `05_Benchmark_Partition.sql`, `06_Recheck_Anomaly.sql` — chạy bằng `Run_Benchmark.ps1` (xuất CSV/MD/.sqlplan vào `results/`) hoặc thủ công trong SSMS (Ctrl+M).
5. `07_Benchmark_Maintenance.sql` — bảo trì partition (xóa dữ liệu tháng 01 trong DB benchmark; chạy cuối).
6. `99_Drop_BenchDB.sql` — xóa DB benchmark. Trọn bộ: `powershell -ExecutionPolicy Bypass -File Run_Benchmark.ps1 -Setup -Maintenance`.

## 5. Xác minh/kết quả
- Chạy `sql\03_Indexes_Partitions\05_VerifySchema.sql` (nếu dùng) và query metadata 16 bảng/PK/FK/CHECK/index/partition.
- Kiểm tra 5 bảng giao dịch = 0 sau test (hoặc số liệu test đã dọn).
- Cập nhật `reports/Physical_Design/*.md`, `reports/Final_Report/Execution_Report.md`, `sql/README.md`.
- Lưu log/Execution Plan/CSV vào `results/`; screenshot bằng công cụ (SSMS/VS Code) nếu cần; không tạo ảnh giả.

## 6. Lỗi thường gặp
- Msg 1934 QUOTED_IDENTIFIER/ANSI_NULLS: thêm `SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON;` trước DML/object (filtered index/indexed view).
- Msg 3915 ROLLBACK trong INSERT-EXEC: dùng direct EXEC cho SP có rollback, hoặc thêm output parameter.
- Msg 207 cột không tồn tại: kiểm tra schema (ví dụ HOIVIEN.SoDT, không phải SDT).
- Sequence `is_cycling` không `cycle_option` trong `sys.sequences`.
- Perf timeout/blocked: giảm kích thước, chạy từng INSERT, kiểm tra tài nguyên/disk; không báo benchmark PASS khi chưa có số đo.
- Trùng savepoint name khi nhiều SP call trong cùng transaction: SP dùng tên savepoint riêng; nếu lồng nhiều lần, cân nhắc tên động/transaction riêng.