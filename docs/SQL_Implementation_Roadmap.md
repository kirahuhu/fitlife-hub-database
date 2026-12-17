# SQL Implementation Roadmap — FitLife Hub

> Dự án: FitLife Hub – Advanced Database Project  
> Môn học: CSC12002 – Cơ sở dữ liệu nâng cao  
> Mã số đồ án: 2627.ADB.01  
> DBMS: Microsoft SQL Server 2022 Developer  
> Trạng thái: **FINALIZED** – Sẵn sàng phân công cho giai đoạn code SQL  

---

## 1. FILE INVENTORY (THỐNG KÊ FILE HIỆN CÓ)

### 1.1 Foundation (Đã hoàn thành & Verified)

| # | File | Trạng thái | Hành động |
|---|------|------------|-----------|
| 1 | `sql/00_Database/00_CreateDatabase.sql` | ✅ COMPLETE | Giữ nguyên |
| 2 | `sql/03_Indexes_Partitions/01_Partitioning_CheckIn.sql` | ✅ COMPLETE | Giữ nguyên |
| 3 | `sql/01_Tables/02_CreateTables.sql` | ✅ COMPLETE | Giữ nguyên |
| 4 | `sql/02_Constraints/03_Constraints.sql` | ✅ COMPLETE | Giữ nguyên |
| 5 | `sql/03_Indexes_Partitions/04_Indexes.sql` | ✅ COMPLETE | Giữ nguyên |
| 6 | `sql/03_Indexes_Partitions/05_VerifySchema.sql` | ✅ COMPLETE | Giữ nguyên |
| 7 | `sql/06_Data/01_SeedReferenceData.sql` | ✅ COMPLETE | Giữ nguyên |

### 1.2 Programmable Objects (Source Ready – Chờ Deploy)

| # | File | Trạng thái | Hành động |
|---|------|------------|-----------|
| 8 | `sql/04_Procedures_Functions_Triggers/01_TTp_ChiTietHoaDon.sql` | ✅ SOURCE READY | Deploy khi được phép |
| 9 | `sql/04_Procedures_Functions_Triggers/02_Seq_MaHD.sql` | ✅ SOURCE READY | Deploy khi được phép |
| 10 | `sql/04_Procedures_Functions_Triggers/03_sp_LapHoaDon.sql` | ✅ SOURCE READY | Deploy khi được phép |
| 11 | `sql/04_Procedures_Functions_Triggers/04_Sequences_Extra.sql` | ✅ SOURCE READY | Deploy khi được phép |
| 12 | `sql/04_Procedures_Functions_Triggers/05_sp_ThanhToanHoaDon.sql` | ✅ SOURCE READY | Deploy khi được phép |
| 13 | `sql/04_Procedures_Functions_Triggers/06_sp_DatLichPT.sql` | ✅ SOURCE READY | Deploy khi được phép |
| 14 | `sql/04_Procedures_Functions_Triggers/09_functions.sql` | ✅ SOURCE READY | Deploy khi được phép |
| 15 | `sql/04_Procedures_Functions_Triggers/10_sp_CheckIn.sql` | ✅ SOURCE READY | Deploy khi được phép |
| 16 | `sql/04_Procedures_Functions_Triggers/11_sp_CheckOut.sql` | ✅ SOURCE READY | Deploy khi được phép |
| 17 | `sql/04_Procedures_Functions_Triggers/12_trg_LICHHENPT_KhongTrungLich.sql` | ✅ SOURCE READY | Deploy khi được phép |
| 18 | `sql/04_Procedures_Functions_Triggers/13_views.sql` | ✅ SOURCE READY | Deploy khi được phép |

### 1.3 Benchmark (Partial – Cần Fix Data Generation)

| # | File | Trạng thái | Hành động |
|---|------|------------|-----------|
| 19 | `sql/07_Benchmarks/01_Create_PerfSchema.sql` | ✅ COMPLETE | Giữ nguyên |
| 20 | `sql/07_Benchmarks/02_Generate_PerfData.sql` | 🟡 PARTIAL | Fix timeout/blocked issue |
| 21 | `sql/07_Benchmarks/03_Validate_PerfData.sql` | ✅ COMPLETE | Giữ nguyên |
| 22 | `sql/07_Benchmarks/04_Benchmark_Queries.sql` | ✅ COMPLETE | Giữ nguyên |
| 23 | `sql/07_Benchmarks/05_Benchmark_Run.sql` | ✅ COMPLETE | Giữ nguyên |
| 24 | `sql/07_Benchmarks/99_Cleanup_PerfData.sql` | ✅ COMPLETE | Giữ nguyên |

### 1.4 Test Scripts (Đã chạy PASS)

| # | File | Trạng thái | Hành động |
|---|------|------------|-----------|
| 25 | `tests/Functional/Test_sp_LapHoaDon.sql` | ✅ COMPLETE (15/15 PASS) | Giữ nguyên |
| 26 | `tests/Functional/Test_sp_ThanhToanHoaDon.sql` | ✅ COMPLETE (8/8 PASS) | Giữ nguyên |
| 27 | `tests/Functional/Test_sp_DatLichPT.sql` | ✅ COMPLETE (7/7 PASS) | Giữ nguyên |
| 28 | `tests/Functional/Test_CheckIn_Functions_Trigger.sql` | ✅ COMPLETE (PASS) | Giữ nguyên |

### 1.5 Missing Files (Cần tạo mới)

| # | File Path | Mô tả | Priority |
|---|-----------|-------|----------|
| M1 | `sql/06_Query_Scenarios/Scenario_01_TraCuuHoiVien.sql` | UC-01 | HIGH |
| M2 | `sql/06_Query_Scenarios/Scenario_02_TraCuuDanhMuc.sql` | UC-02 | HIGH |
| M3 | `sql/06_Query_Scenarios/Scenario_03_LapHoaDon.sql` | UC-03 | HIGH |
| M4 | `sql/06_Query_Scenarios/Scenario_04_ThanhToan_Kho_Loyalty.sql` | UC-04 | HIGH |
| M5 | `sql/06_Query_Scenarios/Scenario_05_DatLichPT_ChongOverlap.sql` | UC-05 | HIGH |
| M6 | `sql/06_Query_Scenarios/Scenario_06_CheckIn_CheckOut.sql` | UC-06 | HIGH |
| M7 | `sql/06_Query_Scenarios/Scenario_07_LichSuCheckIn.sql` | UC-07 | MEDIUM |
| M8 | `sql/06_Query_Scenarios/Scenario_08_TonKho_CanhBao.sql` | UC-08 | MEDIUM |
| M9 | `sql/06_Query_Scenarios/Scenario_09_DoanhThu_TheoCN_Thang.sql` | UC-09 | MEDIUM |
| M10 | `sql/06_Query_Scenarios/Scenario_10_HieuSuatPT_HoaHong_CongTac.sql` | UC-10 | MEDIUM |
| M11 | `tests/Concurrency/Test_PT_Overbooking_Concurrency.sql` | TC-CONC-01 | HIGH |
| M12 | `tests/Concurrency/Test_Payment_Concurrency.sql` | TC-CONC-02 | HIGH |
| M13 | `tests/Concurrency/Test_Stock_Concurrency.sql` | TC-CONC-03 | MEDIUM |
| M14 | `tests/Concurrency/Test_CheckIn_Concurrency.sql` | TC-CONC-04 | MEDIUM |
| M15 | `tests/Performance/LoadTest_10k_CheckIn.sql` | TC-LOAD-01 | LOW |
| M16 | `sql/04_Procedures_Functions_Triggers/14_trg_HOADON_ThanhToan.sql` | RB04, RB06, RB23 | MEDIUM |
| M17 | `sql/04_Procedures_Functions_Triggers/15_trg_CHITIETBANHANG_TruKho.sql` | RB13, RB14 | MEDIUM |
| M18 | `sql/04_Procedures_Functions_Triggers/16_trg_HOADON_DaTruKho.sql` | RB15 | MEDIUM |
| M19 | `sql/04_Procedures_Functions_Triggers/17_trg_CHECKIN_BatDau.sql` | RB32, RB33 | MEDIUM |
| M20 | `sql/04_Procedures_Functions_Triggers/18_trg_CHECKIN_KhongSuaLog.sql` | RB35 | MEDIUM |
| M21 | `sql/04_Procedures_Functions_Triggers/20_trg_GOIDICHVU_GoiPT.sql` | RB10 | PENDING APPROVAL |
| M22 | `sql/04_Procedures_Functions_Triggers/21_sp_HuyLichPT.sql` | RB29 | MEDIUM |
| M23 | `sql/04_Procedures_Functions_Triggers/22_sp_XacNhanHoanTap.sql` | RB30, RB31 | MEDIUM |
| M24 | `sql/04_Procedures_Functions_Triggers/23_sp_DieuChuyenNV.sql` | RB36, RB37, RB38 | MEDIUM |
| M24 | `sql/04_Procedures_Functions_Triggers/24_sp_CapNhatDuLieuTongHop.sql` | RB04, RB06 (pending approval) | LOW |

---

## 2. TARGET DIRECTORY STRUCTURE (GITHUB READY)

```
FitLifeHub_Database_Project/
├── docs/
│   ├── DeCuong_DoAn.md
│   ├── ThietKeMucQuanNiem.md
│   ├── ThietKeMucLogic.md
│   ├── Physical_Design_Specification.md
│   ├── Physical_Data_Dictionary.md
│   ├── Physical_Constraint_Design.md
│   ├── Physical_Index_Design.md
│   ├── Physical_Partition_Design.md
│   ├── Programmability_Design.md
│   ├── Transaction_Concurrency_Design.md
│   ├── Usage_Scenarios_Specification.md
│   ├── Functional_Test_Strategy.md
│   ├── Concurrency_Test_Plan.md
│   ├── Performance_Benchmark_Plan.md
│   ├── Benchmark_Data_Design.md
│   ├── Physical_Design_Traceability_Matrix.md
│   ├── SQL_Implementation_Roadmap.md (this file)
│   ├── SQL_Implementation_Task_Breakdown.md
│   ├── GitHub_Collaboration_Guide.md
│   ├── Decision_Log.md
│   └── README.md
├── sql/
│   ├── 00_Database/
│   │   ├── 00_CreateDatabase.sql
│   │   └── .gitkeep
│   ├── 01_Tables/
│   │   ├── 02_CreateTables.sql
│   │   └── .gitkeep
│   ├── 02_Constraints/
│   │   ├── 03_Constraints.sql
│   │   └── .gitkeep
│   ├── 03_Indexes_Partitions/
│   │   ├── 01_Partitioning_CheckIn.sql
│   │   ├── 04_Indexes.sql
│   │   ├── 05_VerifySchema.sql
│   │   ├── Maintenance_Partition_CheckIn.sql
│   │   └── .gitkeep
│   ├── 04_Procedures_Functions_Triggers/
│   │   ├── 01_TTp_ChiTietHoaDon.sql
│   │   ├── 02_Seq_MaHD.sql
│   │   ├── 03_sp_LapHoaDon.sql
│   │   ├── 04_Sequences_Extra.sql
│   │   ├── 05_sp_ThanhToanHoaDon.sql
│   │   ├── 06_sp_DatLichPT.sql
│   │   ├── 09_functions.sql
│   │   ├── 10_sp_CheckIn.sql
│   │   ├── 11_sp_CheckOut.sql
│   │   ├── 12_trg_LICHHENPT_KhongTrungLich.sql
│   │   ├── 13_views.sql
│   │   ├── 14_trg_HOADON_ThanhToan.sql (NEW)
│   │   ├── 15_trg_CHITIETBANHANG_TruKho.sql (NEW)
│   │   ├── 16_trg_HOADON_DaTruKho.sql (NEW)
│   │   ├── 17_trg_CHECKIN_BatDau.sql (NEW)
│   │   ├── 18_trg_CHECKIN_KhongSuaLog.sql (NEW)
│   │   ├── 19_trg_DANGKYGOI_KiemTraHD.sql (NEW)
│   │   ├── 20_trg_GOIDICHVU_GoiPT.sql (NEW - PENDING)
│   │   ├── 21_sp_HuyLichPT.sql (NEW)
│   │   ├── 22_sp_XacNhanHoanTap.sql (NEW)
│   │   ├── 23_sp_DieuChuyenNV.sql (NEW)
│   │   ├── 24_sp_CapNhatDuLieuTongHop.sql (NEW)
│   │   └── .gitkeep
│   ├── 05_Views_Queries/ (giữ nguyên)
│   │   └── .gitkeep
│   ├── 06_Data/
│   │   ├── 01_SeedReferenceData.sql
│   │   └── .gitkeep
│   ├── 06_Query_Scenarios/ (NEW)
│   │   ├── Scenario_01_TraCuuHoiVien.sql
│   │   ├── Scenario_02_TraCuuDanhMuc.sql
│   │   ├── Scenario_03_LapHoaDon.sql
│   │   ├── Scenario_04_ThanhToan_Kho_Loyalty.sql
│   │   ├── Scenario_05_DatLichPT_ChongOverlap.sql
│   │   ├── Scenario_06_CheckIn_CheckOut.sql
│   │   ├── Scenario_07_LichSuCheckIn.sql
│   │   ├── Scenario_08_TonKho_CanhBao.sql
│   │   ├── Scenario_09_DoanhThu_TheoCN_Thang.sql
│   │   ├── Scenario_10_HieuSuatPT_HoaHong_CongTac.sql
│   │   └── .gitkeep
│   ├── 07_Benchmarks/
│   │   ├── 01_Create_PerfSchema.sql
│   │   ├── 02_Generate_PerfData.sql
│   │   ├── 03_Validate_PerfData.sql
│   │   ├── 04_Benchmark_Queries.sql
│   │   ├── 05_Benchmark_Run.sql
│   │   ├── 99_Cleanup_PerfData.sql
│   │   └── .gitkeep
│   ├── 08_Tests/ (NEW - gom tests/)
│   │   ├── Functional/ (move from tests/Functional)
│   │   ├── Concurrency/ (move from tests/Concurrency)
│   │   ├── Performance/ (move from tests/Performance)
│   │   └── .gitkeep
│   ├── 09_Maintenance/ (NEW)
│   │   ├── Maintenance_Partition_CheckIn.sql (move from 03_Indexes_Partitions)
│   │   └── .gitkeep
│   ├── 99_Reset_DevOnly.sql (giữ nguyên, KHÔNG chạy production)
│   ├── README.md
│   └── .gitkeep
├── tests/ (DEPRECATED – move to sql/08_Tests/)
├── reports/
│   ├── Physical_Design/
│   │   ├── Decision_Log.md
│   │   ├── Phase2_Execution_Status.md
│   │   ├── Physical_Design_Benchmark_Report.md
│   │   ├── Physical_Design_Report.md
│   │   ├── Physical_Design_Traceability_Matrix.md
│   │   ├── Runbook_Physical_Design.md
│   │   ├── Test_Report.md
│   │   └── .gitkeep
│   ├── Final_Report/
│   │   └── Execution_Report.md
│   └── .gitkeep
├── results/
│   ├── Benchmark/
│   ├── Benchmark_Results/
│   ├── Execution_Plans/
│   ├── Logs/
│   ├── Screenshots/
│   └── .gitkeep
├── resources/
│   ├── Diagrams/
│   └── Sample_Data/
├── app/
├── .vscode/
├── .kilo/
├── .gitignore
├── AGENTS.md
├── kilo.json
└── README.md
```

---

## 3. DEPENDENCY ORDER (THỨ TỰ TRIỂN KHAI)

```
PHASE 1: FOUNDATION (Chạy lần 1, không chạy lại)
├── 00_Database/00_CreateDatabase.sql
├── 03_Indexes_Partitions/01_Partitioning_CheckIn.sql
├── 01_Tables/02_CreateTables.sql
├── 02_Constraints/03_Constraints.sql
├── 03_Indexes_Partitions/04_Indexes.sql
├── 03_Indexes_Partitions/05_VerifySchema.sql
└── 06_Data/01_SeedReferenceData.sql

PHASE 2: PROGRAMMABLE OBJECTS (Chạy sau Phase 1, idempotent)
├── 04_Procedures_Functions_Triggers/01_TTp_ChiTietHoaDon.sql
├── 04_Procedures_Functions_Triggers/02_Seq_MaHD.sql
├── 04_Procedures_Functions_Triggers/03_sp_LapHoaDon.sql
├── 04_Procedures_Functions_Triggers/04_Sequences_Extra.sql
├── 04_Procedures_Functions_Triggers/05_sp_ThanhToanHoaDon.sql
├── 04_Procedures_Functions_Triggers/06_sp_DatLichPT.sql
├── 04_Procedures_Functions_Triggers/09_functions.sql
├── 04_Procedures_Functions_Triggers/10_sp_CheckIn.sql
├── 04_Procedures_Functions_Triggers/11_sp_CheckOut.sql
├── 04_Procedures_Functions_Triggers/12_trg_LICHHENPT_KhongTrungLich.sql
├── 04_Procedures_Functions_Triggers/13_views.sql
├── 04_Procedures_Functions_Triggers/14_trg_HOADON_ThanhToan.sql (NEW)
├── 04_Procedures_Functions_Triggers/15_trg_CHITIETBANHANG_TruKho.sql (NEW)
├── 04_Procedures_Functions_Triggers/16_trg_HOADON_DaTruKho.sql (NEW)
├── 04_Procedures_Functions_Triggers/17_trg_CHECKIN_BatDau.sql (NEW)
├── 04_Procedures_Functions_Triggers/18_trg_CHECKIN_KhongSuaLog.sql (NEW)
├── 04_Procedures_Functions_Triggers/19_trg_DANGKYGOI_KiemTraHD.sql (NEW)
├── 04_Procedures_Functions_Triggers/20_trg_GOIDICHVU_GoiPT.sql (NEW - PENDING)
├── 04_Procedures_Functions_Triggers/21_sp_HuyLichPT.sql (NEW)
├── 04_Procedures_Functions_Triggers/22_sp_XacNhanHoanTap.sql (NEW)
├── 04_Procedures_Functions_Triggers/23_sp_DieuChuyenNV.sql (NEW)
├── 04_Procedures_Functions_Triggers/24_sp_CapNhatDuLieuTongHop.sql (NEW)

PHASE 3: QUERY SCENARIOS (READ-ONLY, có thể chạy bất kỳ lúc nào sau Phase 2)
├── 06_Query_Scenarios/Scenario_01_TraCuuHoiVien.sql
├── 06_Query_Scenarios/Scenario_02_TraCuuDanhMuc.sql
├── 06_Query_Scenarios/Scenario_03_LapHoaDon.sql
├── 06_Query_Scenarios/Scenario_04_ThanhToan_Kho_Loyalty.sql
├── 06_Query_Scenarios/Scenario_05_DatLichPT_ChongOverlap.sql
├── 06_Query_Scenarios/Scenario_06_CheckIn_CheckOut.sql
├── 06_Query_Scenarios/Scenario_07_LichSuCheckIn.sql
├── 06_Query_Scenarios/Scenario_08_TonKho_CanhBao.sql
├── 06_Query_Scenarios/Scenario_09_DoanhThu_TheoCN_Thang.sql
├── 06_Query_Scenarios/Scenario_10_HieuSuatPT_HoaHong_CongTac.sql

PHASE 4: TESTS (Chạy sau Phase 2, tự rollback)
├── 08_Tests/Functional/Test_sp_LapHoaDon.sql
├── 08_Tests/Functional/Test_sp_ThanhToanHoaDon.sql
├── 08_Tests/Functional/Test_sp_DatLichPT.sql
├── 08_Tests/Functional/Test_CheckIn_Functions_Trigger.sql
├── 08_Tests/Concurrency/Test_PT_Overbooking_Concurrency.sql
├── 08_Tests/Concurrency/Test_Payment_Concurrency.sql
├── 08_Tests/Concurrency/Test_Stock_Concurrency.sql
├── 08_Tests/Concurrency/Test_CheckIn_Concurrency.sql

PHASE 5: BENCHMARK (Chạy khi cần, schema perf cô lập)
├── 07_Benchmarks/01_Create_PerfSchema.sql
├── 07_Benchmarks/02_Generate_PerfData.sql
├── 07_Benchmarks/03_Validate_PerfData.sql
├── 07_Benchmarks/04_Benchmark_Queries.sql
├── 07_Benchmarks/05_Benchmark_Run.sql
├── 07_Benchmarks/99_Cleanup_PerfData.sql

PHASE 6: MAINTENANCE (Manual, scheduled)
├── 09_Maintenance/Maintenance_Partition_CheckIn.sql
```

---

## 4. SCRIPT PROPERTIES (CHẠY LẠI AN TOÀN)

| File | Chạy lại an toàn? | Lưu ý |
|------|-------------------|-------|
| `00_CreateDatabase.sql` | ✅ (IF NOT EXISTS) | Chạy 1 lần |
| `01_Partitioning_CheckIn.sql` | ✅ (THROW nếu config sai) | Không tự fix |
| `02_CreateTables.sql` | ✅ (THROW nếu schema lệch) | Không tự tạo lại |
| `03_Constraints.sql` | ⚠️ (Fail-fast nếu FK/PK/CHECK đã tồn tại) | Chạy 1 lần; chạy lại cần drop manual |
| `04_Indexes.sql` | ✅ (IF NOT EXISTS + verify) | Chạy lại an toàn |
| `05_VerifySchema.sql` | ✅ (Read-only) | Chạy bao nhiêu lần |
| `01_SeedReferenceData.sql` | ✅ (Idempotent INSERT WHERE NOT EXISTS) | Chạy lặp an toàn |
| `01_TTp_ChiTietHoaDon.sql` | ✅ (IF NOT EXISTS) | Chạy 1 lần |
| `02_Seq_MaHD.sql` | ✅ (IF NOT EXISTS) | Chạy 1 lần |
| `03_sp_LapHoaDon.sql` | ✅ (CREATE OR ALTER) | Chạy lại an toàn |
| `04_Sequences_Extra.sql` | ✅ (IF NOT EXISTS) | Chạy 1 lần |
| `05_sp_ThanhToanHoaDon.sql` | ✅ (CREATE OR ALTER) | Chạy lại an toàn |
| `06_sp_DatLichPT.sql` | ✅ (CREATE OR ALTER) | Chạy lại an toàn |
| `09_functions.sql` | ✅ (CREATE OR ALTER) | Chạy lại an toàn |
| `10_sp_CheckIn.sql` | ✅ (CREATE OR ALTER) | Chạy lại an toàn |
| `11_sp_CheckOut.sql` | ✅ (CREATE OR ALTER) | Chạy lại an toàn |
| `12_trg_LICHHENPT_KhongTrungLich.sql` | ✅ (CREATE OR ALTER) | Chạy lại an toàn |
| `13_views.sql` | ✅ (CREATE OR ALTER) | Chạy lại an toàn |
| `01_SeedReferenceData.sql` | ✅ (Idempotent) | Chạy lặp an toàn |
| NEW Trigger/SP files | ✅ (CREATE OR ALTER) | Chạy lại an toàn |

**Lưu ý:** `03_Constraints.sql` là file duy nhất **KHÔNG** an toàn để chạy lại (fail-fast nếu object đã tồn tại). Chỉ chạy 1 lần sau `02_CreateTables.sql`.

---

## 5. VALIDATION CHECKLIST (SAU KHI TRIỂN KHAI)

- [ ] `05_VerifySchema.sql` EXIT 0 (25 key columns, 1 PF row, 15 PS destinations, 48 indexes, 131 index columns, 46 CHECK, 12 DEFAULT, 23 FK, 16 PK/5 UNIQUE)
- [ ] Seed data: 583 rows (12+60+50+18+12+50+40+12+4+25+300)
- [ ] 5 SP, 2 TVF, 1 Trigger, 4 Views tồn tại
- [ ] 4 Functional Test Suite PASS (15+8+7+8 = 38 cases)
- [ ] Concurrency test 2-session PASS (PT overlap, Payment, Stock, Check-in)
- [ ] Benchmark data generation thành công (612k rows perf)
- [ ] 10 Query Scenarios chạy thành công, lưu Execution Plan
- [ ] Traceability Matrix 38 RB all mapped
- [ ] Decision Log cập nhật tất cả quyết định

---

## 6. LỊCH SỬ THAY ĐỔI

| Phiên bản | Ngày | Người tạo | Mô tả |
|-----------|------|-----------|-------|
| 1.0 | 2026-12-17 | AI Agent | Tạo từ audit report, existing files, Physical Design Specification |

---

**KẾT THÚC TÀI LIỆU – SQL Implementation Roadmap**