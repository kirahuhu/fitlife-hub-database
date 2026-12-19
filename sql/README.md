# FitLife Hub — SQL Scripts (Phase 1: Database Foundation)

Thư mục chứa các script DDL để xây dựng cơ sở dữ liệu **FitLifeHub** trên Microsoft SQL Server.

## Nguyên tắc an toàn (đã áp dụng)

- **Không có `DROP TABLE` tự động** trong luồng triển khai thông thường.
- **Không `DROP DATABASE` / `DROP SCHEMA`** trong luồng thường.
- **Script tạo Database chỉ tạo nếu chưa tồn tại** (`IF NOT EXISTS`).
- **Script tạo bảng chỉ tạo khi bảng chưa tồn tại** (`IF OBJECT_ID ... IS NULL`).
  Nếu bảng đã tồn tại nhưng thiếu cột khóa chính -> `THROW` lỗi, không tự động tạo lại/xóa.
  Lệch cấu trúc phức tạp hơn phải xử lý riêng (không tự động xóa).
- **Script tạo Index không `DROP INDEX`** tùy tiện. Chỉ `CREATE` khi chưa tồn tại.
  Nếu CHECKIN đã có index tên đó nhưng cấu hình phân vùng/alignment/không unique sai -> `THROW`.
- **Không tự động `DROP CONSTRAINT`** đang được sử dụng. Script constraint là fail-fast:
  chạy lại sẽ báo lỗi nếu ràng buộc đã tồn tại (không tự xóa để tạo lại).
- **File reset riêng** `99_Reset_DevOnly.sql`: có cảnh báo, xóa database, **chỉ dev**,
  **không thuộc luồng 1-7** và **không chạy tự động**.

## Cấu trúc thư mục

| Thư mục | Mô tả |
|---------|-------|
| `00_Database/` | Tạo database |
| `01_Tables/` | CREATE TABLE (16 bảng chính thức) |
| `02_Constraints/` | PK, UNIQUE, FK, CHECK (ALTER TABLE) |
| `03_Indexes_Partitions/` | Partition function/scheme, indexes, verify, `Maintenance_Partition_CheckIn.sql` (bảo trì, ngoài luồng 1-7) |
| `04_Procedures_Functions_Triggers/` | Source code TVP/Sequence/sp_LapHoaDon (`01`–`03`) — chưa deploy, chờ review |
| `05_Views_Queries/` | (Chưa triển khai trong Phase 1) |
| `06_Data/` | Seed Data cho 11 bảng tham chiếu (`01_SeedReferenceData.sql`) — đã triển khai, 583 bản ghi |
| `99_Reset_DevOnly.sql` | Reset dev-only (ngoài luồng 1-7) |

## Thứ tự thực thi (luồng thường 1-7)

| STT | File | Mô tả |
|-----|------|-------|
| 1/7 | `00_Database/00_CreateDatabase.sql` | Tạo database `FitLifeHub` nếu chưa tồn tại, sau đó `USE FitLifeHub` |
| 2/7 | `03_Indexes_Partitions/01_Partitioning_CheckIn.sql` | Tạo `PF_CheckIn_ByMonth` + `PS_CheckIn_ByMonth` (create-if-not-exists, verify boundary/fanout/PRIMARY qua `sys.destination_data_spaces`, sai cấu hình -> THROW) |
| 3/7 | `01_Tables/02_CreateTables.sql` | Tạo 16 bảng (chỉ khi chưa tồn tại); bảng có sẵn được kiểm tra cấu trúc (cột/kiểu/độ dài/precision-scale/NULL/IDENTITY/cột khóa), lệch -> THROW |
| 4/7 | `02_Constraints/03_Constraints.sql` | PK (15 bảng CLUSTERED, CHECKIN NONCLUSTERED), UNIQUE, FK, CHECK (fail-fast, không drop); gồm XOR, CHECK bổ sung (SoBuoiConLai/GiaBan/TGRa/DiemDanhGia/GiamGia/TongTien/HinhThucTT) và RB01/RB02/RB07 (không trống/định dạng SoDT 1 số, CCCD 12 số, Email có '@', GioDong>GioMo) |
| 5/7 | `03_Indexes_Partitions/04_Indexes.sql` | Tạo index theo §11.1 (không drop; cùng tên cấu trúc khác -> THROW). TONKHO `IX_TONKHO_SoLuong` là index THƯỜNG (không filtered; cần benchmark) |
| 6/7 | `03_Indexes_Partitions/05_VerifySchema.sql` | Truy vấn metadata xác minh (chỉ SELECT): PK/UNIQUE qua sys.index_columns, PF/PS qua boundary_value_on_right/sys.destination_data_spaces, index+constraints kèm kiểu dữ liệu |
| 7/7 | `06_Data/01_SeedReferenceData.sql` | Seed 11 bảng tham chiếu (idempotent, transaction + TRY/CATCH/THROW); 583 dòng; chạy lại không tạo trùng |

`99_Reset_DevOnly.sql` **không** nằm trong luồng 1-7. Chỉ chạy thủ công trên dev sau khi backup.

## Kết quả Seed Data thực tế (Phase 1)

Script: `06_Data/01_SeedReferenceData.sql` — đã thực thi thành công trên SQL Server 2022 (`localhost\MSSQL2022`, DB `FitLifeHub`, Windows Authentication) sau khi được phê duyệt.

- Lần chạy đầu gặp `Msg 1934` (QUOTED_IDENTIFIER OFF) và rollback toàn bộ; đã thêm `SET QUOTED_IDENTIFIER ON` / `SET ANSI_NULLS ON` vào header, chạy lại thành công (EXIT 0, ~0.52 giây).
- Chạy lại lần 2 (~0.30 giây): EXIT 0, vẫn 583 dòng, không tạo dữ liệu trùng (idempotent theo khóa chính).

| Bảng | Số bản ghi |
|------|-----------:|
| CHINHANH | 12 |
| CHINHANH_TIENICH | 60 |
| NHANVIEN | 50 |
| HLV | 18 |
| QUANLYCN | 12 |
| CONGTAC | 50 |
| HOIVIEN | 40 |
| GOIDICHVU | 12 |
| GOIPT | 4 |
| SANPHAM | 25 |
| TONKHO | 300 |
| **Tổng** | **583** |

Ghi kiểm tra sau khi chạy (truy vấn SELECT thực tế):
- 17 kiểm tra dữ liệu đều đạt (SoLoi = 0).
- Không orphan FK (23 đường liên kết đều 0 orphan).
- RB10, RB38 và tồn kho âm đã kiểm tra: 0 vi phạm.
- Không có CHECK/FK không trusted/disabled; không có UNIQUE/PK bị disable.
- Nội dung: NHANVIEN NV0001–NV0050; HLV NV0001–NV0018; QUANLYCN NV0021–NV0032 × CN001–CN012 1-1; CONGTAC 45 Chính + 5 Kiêm nhiệm; 4 gói PT 1-1 (GV007–GV010); SP024/SP025 ngừng kinh doanh; CN011/CN012 có "Cửa hàng bán lẻ".
- HOADON, CHITIETBANHANG, DANGKYGOI, CHECKIN, LICHHENPT hiện 0 dòng (chưa seed).

## Triển khai nghiệp vụ: sp_LapHoaDon (chưa deploy)

Source code đã tạo/sửa theo review, **chưa deploy**; chờ review/phê duyệt.

| Thứ tự | File | Mô tả |
|---|------|-------|
| 1/3 | `04_Procedures_Functions_Triggers/01_TTp_ChiTietHoaDon.sql` | Tạo TVP `dbo.TTp_ChiTietHoaDon(MaSP CHAR(10) NULL, MaGoi CHAR(10) NULL, SoLuong INT NOT NULL)`; kiểm tra tồn tại trước khi tạo |
| 2/3 | `04_Procedures_Functions_Triggers/02_Seq_MaHD.sql` | Tạo sequence `dbo.Seq_MaHD` (START 1, INCREMENT 1, MAX 99999999, NO CYCLE, CACHE 50); kiểm tra tồn tại/cấu hình |
| 3/3 | `04_Procedures_Functions_Triggers/03_sp_LapHoaDon.sql` | `CREATE OR ALTER PROCEDURE dbo.sp_LapHoaDon` với TVP, `GiamGia` mặc định 0, `XACT_STATE()` trong CATCH, MaHD `HD` + 8 chữ số qua `CONVERT`/`RIGHT`, 51014/51015 |
| Review | `tests/Functional/Test_sp_LapHoaDon.sql` | 15 test case (10 ban đầu + 4 transaction/XACT_STATE + 1 định dạng MaHD), thiết kế rollback về baseline; không thuộc luồng deploy thường |

Thứ tự triển khai: `01` → `02` → `03`. Chạy test sau khi deploy và review. MaHD dạng `HD` + 8 chữ số; CATCH phân biệt `XACT_STATE()` 1/-1/0; sequence có thể tăng khi rollback; không tạo dữ liệu một phần.

## Trạng thái dự án

- Database Foundation (`00`–`05`): đã triển khai và xác minh (tất cả EXIT 0).
- Seed Data (`06_Data`): đã triển khai 583 bản ghi.
- Stored Procedure: đã deploy `sp_LapHoaDon`, `sp_ThanhToanHoaDon`, `sp_DatLichPT`, `sp_CheckIn`, `sp_CheckOut`.
- Function/Trigger/View: đã deploy 2 inline TVF, 1 trigger, 4 view.
- Test: `Test_sp_LapHoaDon` 15/15 PASS, `Test_sp_ThanhToanHoaDon` 8/8 PASS, `Test_sp_DatLichPT` 7/7 PASS, `Test_CheckIn_Functions_Trigger` PASS (Case 8/4/5/6; Case 1/3/7 assertions); baseline 5 bảng giao dịch = 0.
- Dữ liệu kiểm thử lớn (`perf`): schema/bảng tạo nhưng generation 300k/70k bị timeout/blocked trong phiên; `perf.*` = 0 dòng. Không có số benchmark.
- Performance Benchmark: chưa có số đo thực tế (`IX_TONKHO_SoLuong` và benchmark partition/check-in còn chờ data/environment).

### Objects nghiệp vụ Phase 2/3 (đã deploy)
- `04_Procedures_Functions_Triggers/01_TTp_ChiTietHoaDon.sql`, `02_Seq_MaHD.sql`, `03_sp_LapHoaDon.sql`, `04_Sequences_Extra.sql`, `05_sp_ThanhToanHoaDon.sql`, `06_sp_DatLichPT.sql`, `09_functions.sql`, `10_sp_CheckIn.sql`, `11_sp_CheckOut.sql`, `12_trg_LICHHENPT_KhongTrungLich.sql`, `13_views.sql`.
- Test: `tests/Functional/Test_sp_LapHoaDon.sql`, `Test_sp_ThanhToanHoaDon.sql`, `Test_sp_DatLichPT.sql`, `Test_CheckIn_Functions_Trigger.sql`.
- Benchmark: `sql/07_Benchmarks/01_Create_BenchDB.sql` → `07_Benchmark_Maintenance.sql`, `99_Drop_BenchDB.sql`, chạy bằng `Run_Benchmark.ps1` (DB riêng `FitLifeHub_Benchmark`, đã đo 18/12/2026; kết quả ở `reports/Physical_Design/Physical_Design_Benchmark_Report.md`). Bộ cũ schema `perf`: `sql/07_Benchmarks/legacy_perf_schema/`.
- Báo cáo: `reports/Physical_Design/Physical_Design_Report.md`, `Test_Report.md`, `Decision_Log.md`, `Physical_Design_Traceability_Matrix.md`, `Physical_Design_Benchmark_Report.md`, `Runbook_Physical_Design.md`.
- Lưu ý: XACT_ABORT OFF trong SP để THROW kiểm soát không doomed; khôi phục ON trước COMMIT. Wrapper lỗi transaction: 51015/52010/53010/54010/55010. `HangTV` chưa đổi (thiếu ngưỡng); thời lượng PT mặc định 60 là giả định (schema không có cột duration); 4 bảng lịch sử bổ trợ chưa thêm.

### Bảo trì partition (file riêng, ngoài luồng 1-7)
`03_Indexes_Partitions/Maintenance_Partition_CheckIn.sql` — kế hoạch bảo trì partition hàng tháng cho CHECKIN (RANGE RIGHT). Kiểm tra boundary trước khi SPLIT, THROW nếu boundary đã tồn tại (không split trùng); kiểm tra filegroup `[PRIMARY]` tồn tại/ONLINE + database ONLINE; liệt kê scheme/index dùng chung PF. Trước MỖI SPLIT chạy `ALTER PARTITION SCHEME ... NEXT USED [PRIMARY]` (sau SPLIT NEXT USED không tự chọn). SPLIT thủ công, mặc định OFF (`@do_split = 0`), không tự chạy; không tự động MERGE/DROP Partition Function/Scheme; không tạo SP/Function/Trigger/data. Chạy thủ công trong khung bảo trì (có backup). **Lần split đầu: boundary `2027-02-01`, thực hiện TRƯỚC 2027-01-01** (lý tưởng 31/12/2026) để tạo partition rỗng cho 01/2027; sau đó hàng tháng (trước 2027-02-01 thêm 2027-03-01, ...). Đặc biệt theo dõi dữ liệu từ `01/2027` (đang nằm chung partition `[2027-01-01, ∞)`).

### Quyết định đã chốt (Phase 1)
- **PK:** 15 bảng (ngoài CHECKIN) dùng `PRIMARY KEY CLUSTERED` (khai báo rõ trong `03_Constraints.sql`); CHECKIN dùng `PK_CHECKIN NONCLUSTERED` (ngoại lệ).
- **CHECKIN:** PK `MaCheckIn` NONCLUSTERED nonpartitioned; Clustered Index `IX_CHECKIN_TGVao` khóa chỉ `(TGVao)` (partitioned/aligned, không có MaCheckIn; uniquifier nội bộ); Unique Nonclustered `IX_CHECKIN_UQ_MaHV_TGVao (MaHV, TGVao)` partitioned/aligned.
- **Tên index:** giữ `IX_CHECKIN_UQ_MaHV_TGVao` (không đổi); `IX_TONKHO_SoLuong` là index thường (không filtered), cần benchmark — chưa khẳng định chắc chắn tối ưu.
- **RB01/RB02/RB07:** `03_Constraints.sql` bổ sung CHECK không trống/khoảng trắng, SoDT 10 chữ số, CCCD 12 chữ số, Email có '@' (nếu có), GioDong > GioMo; SoDT/CCCD/MaThe đã UNIQUE. Không đổi kiểu dữ liệu.
- **Chờ nhóm:** PHONGTAP/LOYALTY_HISTORY/LICHSU_KHO/LUONG_HISTORY, UNIQUE (MaHD,MaHV)+FK ghép DANGKYGOI–HOADON, không tự phân vùng HOADON/DANGKYGOI/LICHHENPT.

## Thiết kế chính (Phase 1)

### CHECKIN — Phương án A (đã thống nhất, không đổi)
- **PK `MaCheckIn`** BIGINT IDENTITY: `NONCLUSTERED`, nonpartitioned
- **Clustered Index** trên `TGVao` (khóa chỉ `TGVao`, không có `MaCheckIn`): partitioned, aligned với `PS_CheckIn_ByMonth`, non-unique
- **Unique Nonclustered Index** trên `(MaHV, TGVao)`: partitioned, aligned với `PS_CheckIn_ByMonth`
- **Partition Function** `PF_CheckIn_ByMonth`: `RANGE RIGHT` trên `DATETIME2 TGVao`, 13 boundary (2026-01-01..2027-01-01) -> 14 partition
- **Partition Scheme** `PS_CheckIn_ByMonth`: `ALL TO [PRIMARY]`
- Không triển khai Partition Switching trong Phase 1

### 4 bảng chưa tạo (CHỜ nhóm xác nhận)
`PHONGTAP`, `LOYALTY_HISTORY`, `LICHSU_KHO`, `LUONG_HISTORY`

### Ràng buộc DANGKYGOI–HOADON (CHỜ xác nhận)
`UNIQUE (MaHD, MaHV)` trên `HOADON` + FK ghép từ `DANGKYGOI` chưa được phê duyệt chính thức,
do đó **không triển khai** trong script này.

## Lưu ý khi chạy

- Scripts `00`–`06_Data` đã được thực thi và xác minh trên SQL Server 2022 (EXIT 0). Khi viết script mới, chỉ kết nối SQL Server khi được yêu cầu và ghi rõ trạng thái thực thi thực tế.
- Triển khai nghiệp vụ: sau `06_Data`, chạy `01_TTp_ChiTietHoaDon.sql` → `02_Seq_MaHD.sql` → `03_sp_LapHoaDon.sql`; test ở `tests/Functional/Test_sp_LapHoaDon.sql` (không thuộc luồng thường, chỉ review).
- Script phân vùng: chỉ tạo PF/PS nếu chưa tồn tại; nếu đã tồn tại nhưng sai boundary/số partition/filegroup -> `THROW`.
- Script bảng: chỉ tạo khi chưa tồn tại; thiếu cột khóa chính -> `THROW`.
- Script index: không drop; chỉ tạo khi chưa tồn tại; CHECKIN index sai config -> `THROW`.
- Script constraint: fail-fast (không drop constraint); chạy lại báo lỗi nếu đã tồn tại.
- `.gitignore` không bỏ qua các file `.sql` và `.pdf` của dự án.
- Không sửa/xóa tài liệu gốc trong thư mục `docs/`.

## Tác giả

Kilo Code — SQL Server Database Engineer (Phase 1: Database Foundation)
