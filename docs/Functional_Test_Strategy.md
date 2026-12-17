# Functional Testing Strategy — FitLife Hub

> Dự án: FitLife Hub – Advanced Database Project  
> Môn học: CSC12002 – Cơ sở dữ liệu nâng cao  
> Mã số đồ án: 2627.ADB.01  
> DBMS: Microsoft SQL Server 2022 Developer  
> Trạng thái: **FINALIZED** – Sẵn sàng cho giai đoạn code SQL triển khai  

---

## 1. MỤC TIÊU KIỂM THỬ

1. **Xác minh tính đúng đắn** của 16 bảng, 102 ràng buộc (PK/FK/UK/CHECK/DEFAULT)
2. **Xác minh nghiệp vụ** 5 Stored Procedures, 2 Functions, 1 Trigger, 4 Views
3. **Xác minh RB01–RB38** – mỗi ràng buộc nghiệp vụ được kiểm tra ít nhất 1 test case
4. **Xác minh transaction control** – savepoint, rollback, XACT_STATE handling
5. **Xác minh idempotency** – thanh toán, kích hoạt gói không trùng
6. **Xác minh concurrency** – PT overbooking, payment double-submit, stock race
7. **Baseline verification** – Dữ liệu về trạng thái ban đầu sau mỗi test suite

---

## 2. PHÂN LOẠI TEST CASE

| Loại | Mô tả | Số lượng ước tính |
|------|-------|-------------------|
| **Schema Validation** | Kiểm tra metadata: bảng, cột, kiểu, PK, FK, UK, CHECK, DEFAULT, Index, Partition | 50+ |
| **Data Integrity** | Seed data 583 rows; FK orphan check; CHECK constraint validation; UNIQUE check | 20+ |
| **RB Mapping** | Mỗi RB01–RB38 có ≥ 1 test case trực tiếp | 38+ |
| **SP Functional** | Happy path + negative cases cho 5 SP | 15 + 8 + 7 + 8 + 8 = 46 |
| **Function/Trigger** | Inline TVF output; Trigger guard behavior | 10+ |
| **View** | Result set correctness; join correctness | 4 |
| **Transaction Control** | Savepoint, nested, doomed, no-outer, rollback behavior | 15+ |
| **Concurrency** | 2-session PT overlap, payment, stock, check-in | 4+ |
| **Total ước tính** | | **~200+** |

---

## 3. TEST CASE STRUCTURE

Mỗi test case phải có:

| Trường | Mô tả |
|--------|-------|
| **Test ID** | Unique identifier: `TC-<Area>-<NN>` (ví dụ: `TC-SP-LHD-01`) |
| **Mục tiêu** | Cụ thể: "Kiểm tra sp_LapHoaDon tạo HD 1 sản phẩm đúng TongTien" |
| **Requirement/RB** | RB mapping: RB17, RB21, RB22... |
| **Preconditions** | Trạng thái DB trước test (baseline, fixture data) |
| **Test Data** | Input parameters, TVP content, fixture setup script |
| **Steps** | Các bước thực hiện tuần tự |
| **Expected Result** | Output result set, error code (nếu negative), state changes |
| **Expected DB State** | Row counts, column values, constraint states sau test |
| **Cleanup Requirement** | ROLLBACK / DELETE fixture / TRUNCATE perf |
| **PASS Criteria** | Tất cả assertions PASS, không exception, DB state đúng |
| **FAIL Criteria** | Bất kỳ assertion FAIL, exception không mong đợi, DB state sai |

---

## 4. TEST SUITE HIỆN CÓ (ĐÃ CHẠY PASS)

| Test Suite | File | Target | Cases | Status |
|------------|------|--------|-------|--------|
| **Test_sp_LapHoaDon** | `tests/Functional/Test_sp_LapHoaDon.sql` | `sp_LapHoaDon` | 15 | ✅ 15/15 PASS |
| **Test_sp_ThanhToanHoaDon** | `tests/Functional/Test_sp_ThanhToanHoaDon.sql` | `sp_ThanhToanHoaDon` | 8 | ✅ 8/8 PASS |
| **Test_sp_DatLichPT** | `tests/Functional/Test_sp_DatLichPT.sql` | `sp_DatLichPT` | 7 | ✅ 7/7 PASS |
| **Test_CheckIn_Functions_Trigger** | `tests/Functional/Test_CheckIn_Functions_Trigger.sql` | `sp_CheckIn`, `sp_CheckOut`, `fn_KiemTraQuyenCheckIn`, `fn_LayChiNhanhTheoThoiDiem`, `trg_LICHHENPT_KhongTrungLich` | 8+ | ✅ PASS |

**Chi tiết 15 cases sp_LapHoaDon:**
| Case | Mô tả | RB | Loại |
|------|-------|----|------|
| 1 | 1 sản phẩm (SP001 x2) | RB21, RB22 | Happy |
| 2 | Nhiều sản phẩm (SP001 x1 + SP002 x3) | RB21, RB22 | Happy |
| 3 | 1 gói dịch vụ (GV001 x1) | RB21, RB22 | Happy |
| 4 | Mix sản phẩm + gói | RB21, RB22 | Happy |
| 5 | Có giảm giá (GiamGia > 0) | RB21 | Happy |
| 6 | HV không tồn tại | RB17 | Negative |
| 7 | NV không tồn tại | RB17 | Negative |
| 8 | CN không tồn tại | RB17 | Negative |
| 9 | Sản phẩm ngừng KD | RB12 | Negative |
| 10 | Tồn kho không đủ (early check) | RB14 | Negative |
| 11 | No outer transaction – SP tự rollback | Transaction | Edge |
| 12 | Có outer transaction – SP hợp lệ giữ tran mở | Transaction | Edge |
| 13 | Có outer transaction + lỗi validation – SP rollback savepoint | Transaction | Edge |
| 14 | Outer transaction doomed (XACT_STATE=-1) – SP không rollback caller | Transaction | Edge |
| 15 | MaHD format sequence (1/2/123 → HD00000001/2/123) | RB17 | Edge |

**Chi tiết 8 cases sp_ThanhToanHoaDon:**
| Case | Mô tả | RB | Loại |
|------|-------|----|------|
| 1 | TT hợp lệ SP001 x1 – trừ kho, Loyalty, không tạo DKG | RB15, RB05, RB06 | Happy |
| 2 | Gọi TT 2 lần – idempotent, không trừ kho/cộng điểm 2 lần | RB15, RB05 | Edge |
| 3 | Hình thức TT Tiền mặt | RB18 | Happy |
| 4 | Hình thức TT VNPay | RB18 | Happy |
| 5 | Hình thức TT Thẻ | RB18 | Happy |
| 6 | Gói PT 1-1 – tạo DKG có SoBuoiConLai | RB23, RB10 | Happy |
| 7 | Savepoint rollback khi lỗi (số tiền không khớp) | Transaction | Edge |
| 8 | No outer transaction – SP tự rollback | Transaction | Edge |

**Chi tiết 7 cases sp_DatLichPT:**
| Case | Mô tả | RB | Loại |
|------|-------|----|------|
| 1 | Đặt lịch hợp lệ NV001 | RB26, RB28 | Happy |
| 2 | Chồng lấn cùng PT → 53008 | RB28 | Negative |
| 3 | PT khác cùng giờ → OK | RB28 | Happy |
| 4 | Ngoài giờ CN → 53007 | RB26 | Negative |
| 5 | DKG hết hạn → 53002 | RB26 | Negative |
| 6 | Gói không PT 1-1 → 53003 | RB26 | Negative |
| 7 | No outer transaction → 53002 (PT không tồn tại) | Transaction | Edge |

---

## 5. TEST CASE CHƯA CÓ (CẦN TẠO)

### 5.1 Schema Validation (sql/03_Indexes_Partitions/05_VerifySchema.sql đã có – cần mở rộng)

| Test ID | Mục tiêu | Method |
|---------|----------|--------|
| TC-SCHEMA-01 | 16 bảng tồn tại đúng tên | `sys.tables` |
| TC-SCHEMA-02 | 16 PK đúng (15 CLUSTERED, 1 NONCLUSTERED CHECKIN) | `sys.key_constraints` |
| TC-SCHEMA-03 | 23 FK đúng bảng/cột tham chiếu | `sys.foreign_keys` |
| TC-SCHEMA-04 | 5 UNIQUE (4 nonpartitioned + 1 partitioned CHECKIN) | `sys.key_constraints` type='UQ' |
| TC-SCHEMA-05 | 46 CHECK constraint enabled, trusted | `sys.check_constraints` |
| TC-SCHEMA-06 | 12 DEFAULT constraint | `sys.default_constraints` |
| TC-SCHEMA-07 | 48 Index (6 CHECKIN) đúng key/include/unique/filter/partition | `sys.indexes` |
| TC-SCHEMA-08 | CHECKIN Partition: PF/PS 13 boundary/14 partition PRIMARY | `sys.partition_functions`, `sys.partition_schemes` |
| TC-SCHEMA-09 | 3 Sequences tồn tại đúng properties | `sys.sequences` |
| TC-SCHEMA-10 | 1 TVP `TTp_ChiTietHoaDon` tồn tại | `sys.table_types` |

### 5.2 Data Integrity (Seed Data)

| Test ID | Mục tiêu | Expected |
|---------|----------|----------|
| TC-DATA-01 | 11 bảng reference = 583 rows | Count match |
| TC-DATA-02 | 5 bảng giao dịch = 0 rows (sau test rollback) | Count = 0 |
| TC-DATA-03 | 0 orphan FK (23 paths) | Orphan count = 0 |
| TC-DATA-04 | RB10 valid: 4 gói PT 1-1 có GOIPT, 8 gói khác không có | Logic check |
| TC-DATA-05 | RB38 valid: CONGTAC 'Chính' không chồng lấn | Logic check |
| TC-DATA-06 | TONKHO không âm | SoLuongTon >= 0 |
| TC-DATA-07 | Không UNIQUE/PK disabled | `is_disabled = 0` |
| TC-DATA-08 | Không CHECK/FK untrusted/disabled | `is_not_trusted = 0`, `is_disabled = 0` |

### 5.3 RB Mapping Gaps (Cần test case trực tiếp)

| RB | Missing Test | Gợi ý Test Case |
|----|--------------|-----------------|
| RB03 | HangTV domain | INSERT HangTV='Diamond' → THROW |
| RB04 | Tổng hợp nhất quán | Trigger/SP test (pending) |
| RB06 | Xét hạng theo kỳ 12 tháng | Cần ngưỡng hạng (chưa có) |
| RB10 | PT 1-1 phải có GOIPT | Trigger test (pending) |
| RB12 | Chỉ chọn hàng Đang KD | sp_LapHoaDon Case 9 covered |
| RB16 | Cảnh báo tồn thấp | Trigger test (pending) |
| RB20 | Bảo toàn giá lịch sử | sp_LapHoaDon verify DonGia = giá tại thời điểm |
| RB24 | Nối tiếp gói cùng loại | SP test (pending) |
| RB29 | Chỉ sửa/hủy lịch 'Đã đặt' | SP/Trigger test (pending) |
| RB30 | Giảm SoBuoiConLai đúng 1 | SP test (pending) |
| RB35 | Log CHECKIN bất biến | Trigger test (pending) |
| RB38 | Phân công Chính không chồng | Trigger test (pending) |

### 5.4 Concurrency Tests (tests/Concurrency/ – chỉ có .gitkeep)

| Test ID | Scenario | Session A | Session B | Expected |
|---------|----------|-----------|-----------|----------|
| TC-CONC-01 | PT Overbooking | `sp_DatLichPT @MaPT='NV001', @NgayGioTap='2026-12-20 18:00'` | Same, delay 10ms | A: SUCCESS, B: 53008 |
| TC-CONC-02 | Payment Double-Submit | `sp_ThanhToanHoaDon @MaHD='HD00000001'` | Same HD, delay 5ms | A: SUCCESS, B: Early return |
| TC-CONC-03 | Stock Race | `sp_ThanhToanHoaDon` (HD có SP001 x5, tồn=5) | Same HD | A: SUCCESS (tồn=0), B: 52006 |
| TC-CONC-04 | Check-in Concurrent | `sp_CheckIn @MaHV='HV0001', @MaCN='CN001'` | Same HV+CN, delay 1ms | A: SUCCESS, B: 54002 |

**Execution Method:** 2 cửa sổ SSMS chạy song song, ghi log timestamp, compare result.

### 5.5 Load Test (tests/Performance/ – chỉ có .gitkeep)

| Test ID | Scenario | Target | Metrics |
|---------|----------|--------|---------|
| TC-LOAD-01 | 10.000 check-in đồng thời (giờ cao điểm) | `sp_CheckIn` | Avg latency < 50ms; 99th percentile < 100ms; 0 error |
| TC-LOAD-02 | 1.000 đặt lịch PT đồng thời | `sp_DatLichPT` | Throughput; Deadlock count = 0 |
| TC-LOAD-03 | 5.000 thanh toán đồng thời | `sp_ThanhToanHoaDon` | Success rate; Deadlock = 0 |

---

## 6. TEST EXECUTION GUIDELINES

### 6.1 Môi trường
- **Database:** `FitLifeHub` trên SQL Server 2022 Developer (`localhost\MSSQL2022`)
- **Auth:** Windows Authentication (`DESKTOP-FR69C9G\Quyen`, sysadmin)
- **Tool:** `sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i <file>`
- **Encoding:** UTF-8 (65001), `SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON;`

### 6.2 Thứ tự chạy
```bash
# 1. Foundation (nếu DB mới)
sqlcmd -i sql/00_Database/00_CreateDatabase.sql
sqlcmd -i sql/03_Indexes_Partitions/01_Partitioning_CheckIn.sql
sqlcmd -i sql/01_Tables/02_CreateTables.sql
sqlcmd -i sql/02_Constraints/03_Constraints.sql
sqlcmd -i sql/03_Indexes_Partitions/04_Indexes.sql
sqlcmd -i sql/03_Indexes_Partitions/05_VerifySchema.sql
sqlcmd -i sql/06_Data/01_SeedReferenceData.sql

# 2. Programmable Objects
sqlcmd -i sql/04_Procedures_Functions_Triggers/01_TTp_ChiTietHoaDon.sql
sqlcmd -i sql/04_Procedures_Functions_Triggers/02_Seq_MaHD.sql
sqlcmd -i sql/04_Procedures_Functions_Triggers/03_sp_LapHoaDon.sql
sqlcmd -i sql/04_Procedures_Functions_Triggers/04_Sequences_Extra.sql
sqlcmd -i sql/04_Procedures_Functions_Triggers/05_sp_ThanhToanHoaDon.sql
sqlcmd -i sql/04_Procedures_Functions_Triggers/06_sp_DatLichPT.sql
sqlcmd -i sql/04_Procedures_Functions_Triggers/09_functions.sql
sqlcmd -i sql/04_Procedures_Functions_Triggers/10_sp_CheckIn.sql
sqlcmd -i sql/04_Procedures_Functions_Triggers/11_sp_CheckOut.sql
sqlcmd -i sql/04_Procedures_Functions_Triggers/12_trg_LICHHENPT_KhongTrungLich.sql
sqlcmd -i sql/04_Procedures_Functions_Triggers/13_views.sql

# 3. Functional Tests (mỗi file tự quản lý transaction + rollback)
sqlcmd -i tests/Functional/Test_sp_LapHoaDon.sql
sqlcmd -i tests/Functional/Test_sp_ThanhToanHoaDon.sql
sqlcmd -i tests/Functional/Test_sp_DatLichPT.sql
sqlcmd -i tests/Functional/Test_CheckIn_Functions_Trigger.sql

# 4. Schema Verification
sqlcmd -i sql/03_Indexes_Partitions/05_VerifySchema.sql
```

### 6.3 Baseline Management
Mỗi test suite tự tạo `#Baseline` temp table ở đầu, capture row counts của các bảng giao dịch + Loyalty + TONKHO, và verify về baseline ở cuối (trước cleanup).

---

## 7. EVIDENCE COLLECTION

| Evidence Type | Location | Naming Convention |
|---------------|----------|-------------------|
| Test Output (stdout/stderr) | `results/Logs/` | `Test_<Suite>_<YYYYMMDD_HHMMSS>.log` |
| Execution Plan (XML) | `results/Execution_Plans/` | `Plan_<Query>_<YYYYMMDD>.xml` |
| STATISTICS IO/TIME | `results/Benchmark_Results/` | `Stats_<Query>_<YYYYMMDD>.txt` |
| Screenshots | `results/Screenshots/` | `SS_<TestID>_<YYYYMMDD>.png` |
| Baseline Verification | `results/Logs/` | `Baseline_<Suite>_<YYYYMMDD>.txt` |

---

## 8. PASS/FAIL CRITERIA

| Level | Criteria |
|-------|----------|
| **Test Case PASS** | Tất cả assertions PASS; không exception; DB state = expected; cleanup hoàn tất |
| **Test Suite PASS** | 100% test cases PASS; baseline verified; không lỗi hệ thống |
| **Functional Testing PASS** | 4 test suite PASS; Schema verification PASS; Data integrity PASS |
| **Concurrency PASS** | 4/4 concurrency test PASS; 0 deadlock; lock timeout đúng logic |
| **Load Test PASS** | Throughput đạt target; 99th percentile < SLA; 0 deadlock; 0 error 1205 |

---

## 9. LỊCH SỬ THAY ĐỔI

| Phiên bản | Ngày | Người tạo | Mô tả |
|-----------|------|-----------|-------|
| 1.0 | 2026-12-17 | AI Agent | Tạo từ audit report, existing test files, Physical Design Specification |

---

**KẾT THÚC TÀI LIỆU – Functional Testing Strategy**