# GitHub Collaboration Guide — FitLife Hub

> Dự án: FitLife Hub – Advanced Database Project  
> Môn học: CSC12002 – Cơ sở dữ liệu nâng cao  
> Mã số đồ án: 2627.ADB.01  
> DBMS: Microsoft SQL Server 2022 Developer  
> Trạng thái: **FINALIZED** – Sẵn sàng cho team collaboration trên GitHub  

---

## 1. THÔNG TIN DỰ ÁN

| Thông tin | Chi tiết |
|-----------|----------|
| **Tên dự án** | FitLife Hub – Hệ thống quản lý chuỗi phòng tập |
| **Môn học** | CSC12002 – Cơ sở dữ liệu nâng cao |
| **Mã đồ án** | 2627.ADB.01 |
| **Nhóm** | 02 (4 thành viên) |
| **GVHD** | TS. Vũ Thị Mỹ Hằng, ThS. Tiết Gia Hồng |
| **Repository** | `https://github.com/<org>/FitLifeHub_Database_Project` |
| **Branch chính** | `main` (protected) |
| **Branch phát triển** | `develop`, `feature/*`, `fix/*`, `docs/*` |

---

## 2. CẤU TRÚC THƯ MỤC (REPO STRUCTURE)

```
FitLifeHub_Database_Project/
├── docs/                           # Tài liệu thiết kế (KHÔNG sửa file gốc PDF)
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
│   ├── SQL_Implementation_Roadmap.md
│   ├── GitHub_Collaboration_Guide.md (this file)
│   └── Decision_Log.md
├── sql/
│   ├── 00_Database/
│   ├── 01_Tables/
│   ├── 02_Constraints/
│   ├── 03_Indexes_Partitions/
│   ├── 04_Procedures_Functions_Triggers/
│   ├── 05_Views_Queries/
│   ├── 06_Data/
│   ├── 06_Query_Scenarios/
│   ├── 07_Benchmarks/
│   ├── 08_Tests/
│   │   ├── Functional/
│   │   ├── Concurrency/
│   │   └── Performance/
│   ├── 09_Maintenance/
│   ├── 99_Reset_DevOnly.sql
│   └── README.md
├── reports/
│   ├── Physical_Design/
│   └── Final_Report/
├── results/
│   ├── Benchmark/
│   ├── Benchmark_Results/
│   ├── Execution_Plans/
│   ├── Logs/
│   └── Screenshots/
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

## 3. QUY TẮC GIT (GIT WORKFLOW)

### 3.1 Branch Strategy

| Branch | Mục đích | Quy tắc |
|--------|----------|---------|
| `main` | Production-ready, stable | **Protected**: Chỉ merge qua PR, required review, CI pass |
| `develop` | Integration branch | Merge từ `feature/*`, `fix/*`; CI pass |
| `feature/<id>-<short-desc>` | Tính năng mới | Từ `develop`, merge back qua PR |
| `fix/<id>-<short-desc>` | Sửa lỗi | Từ `develop` hoặc `main` (hotfix) |
| `docs/<id>-<short-desc>` | Cập nhật tài liệu | Từ `develop` |
| `benchmark/<id>` | Benchmark data/scripts | Từ `develop` |

**Branch naming:** `<type>/<issue-id>-<kebab-case-description>`
- Ví dụ: `feature/UC-03-lap-hoa-don`, `fix/RB10-trigger-goidichvu`, `docs/traceability-matrix-update`

### 3.2 Commit Convention

**Format:** `<type>(<scope>): <subject>`

| Type | Mô tả | Ví dụ |
|------|-------|-------|
| `feat` | Tính năng mới | `feat(sp): add sp_DatLichPT with applock` |
| `fix` | Sửa lỗi | `fix(index): correct IX_CHECKIN_CNVao alignment` |
| `docs` | Tài liệu | `docs(traceability): add RB10 mapping` |
| `refactor` | Tái cấu trúc code | `refactor(sp): extract stock check to function` |
| `test` | Thêm/sửa test | `test(concurrency): add PT overbooking 2-session` |
| `perf` | Cải thiện hiệu năng | `perf(index): add filtered index on HOADON.TrangThai` |
| `chore` | Việc nhà (build, config) | `chore(gitignore): add .sqlplan to ignore` |
| `style` | Format code | `style(sql): indent 4 spaces` |

**Subject rules:**
- Tiếng Anh, imperative mood ("add" không phải "added")
- Không dấu chấm cuối
- ≤ 72 ký tự

### 3.3 Pull Request (PR) Process

1. **Tạo branch** từ `develop`
2. **Code & Test local** (chạy test suite liên quan)
3. **Commit** theo convention
4. **Push** và tạo PR vào `develop`
5. **PR Template** bắt buộc điền:
   - Mô tả thay đổi
   - Link issue/Jira
   - Test đã chạy (file, cases, kết quả)
   - Screenshots/Execution Plan (nếu có)
   - Checklist: [ ] Code review [ ] Test pass [ ] Docs updated [ ] No breaking change
6. **Review:** Tối thiểu 1 reviewer approve
7. **CI Checks:** Syntax check, test suite pass (nếu có CI)
8. **Merge:** Squash and merge (giữ history sạch)
9. **Delete branch** sau merge

---

## 4. QUY TẮC ĐẶT TÊN (NAMING CONVENTIONS)

### 4.1 Database Objects

| Object | Convention | Ví dụ |
|--------|------------|-------|
| Table | PascalCase, singular | `HOIVIEN`, `CHITIETBANHANG` |
| Column | PascalCase | `MaHV`, `NgayDangKy`, `TongTien` |
| Primary Key | `PK_<Table>` | `PK_HOIVIEN`, `PK_TONKHO` |
| Foreign Key | `FK_<Child>_<Parent>` | `FK_DANGKYGOI_HOIVIEN` |
| Unique Constraint | `UK_<Table>_<Column(s)>` | `UK_HOIVIEN_SoDT`, `UK_QUANLYCN_MaCN` |
| Check Constraint | `CK_<Table>_<Rule>` | `CK_HOIVIEN_HangTV`, `CK_CHECKIN_TGRa` |
| Default Constraint | (inline, không đặt tên) | `DEFAULT 0`, `DEFAULT GETDATE()` |
| Nonclustered Index | `IX_<Table>_<Purpose>` | `IX_HOADON_HV`, `IX_CHECKIN_CNVao` |
| Unique Nonclustered Index | `IX_<Table>_UQ_<Columns>` | `IX_CHECKIN_UQ_MaHV_TGVao` |
| Clustered Index (non-PK) | `CI_<Table>_<Column>` | `CI_CHECKIN_TGVao` |
| Partition Function | `PF_<Table>_<Granularity>` | `PF_CheckIn_ByMonth` |
| Partition Scheme | `PS_<Table>_<Granularity>` | `PS_CheckIn_ByMonth` |
| Sequence | `Seq_<Purpose>` | `Seq_MaHD`, `Seq_MaDKG` |
| Table-Valued Parameter | `TTp_<Purpose>` | `TTp_ChiTietHoaDon` |
| Stored Procedure | `sp_<Action><Entity>` | `sp_LapHoaDon`, `sp_ThanhToanHoaDon` |
| Function (inline TVF) | `fn_<Action>` | `fn_KiemTraQuyenCheckIn` |
| Trigger | `trg_<Table>_<Action>` | `trg_LICHHENPT_KhongTrungLich` |
| View | `vw_<Purpose>` | `vw_HoVien_GoiHieuLich` |

### 4.2 File SQL

| Loại | Pattern | Ví dụ |
|------|---------|-------|
| Foundation | `<NN>_<Description>.sql` | `00_CreateDatabase.sql`, `01_Partitioning_CheckIn.sql` |
| Programmable | `<NN>_<ObjectName>.sql` | `03_sp_LapHoaDon.sql`, `12_trg_LICHHENPT_KhongTrungLich.sql` |
| Test | `Test_<Target>.sql` | `Test_sp_LapHoaDon.sql` |
| Scenario | `Scenario_<NN>_<Name>.sql` | `Scenario_03_LapHoaDon.sql` |
| Benchmark | `<NN>_<Description>.sql` | `02_Generate_PerfData.sql` |
| Maintenance | `Maintenance_<Description>.sql` | `Maintenance_Partition_CheckIn.sql` |

---

## 5. QUY TẮC CODE REVIEW (SQL REVIEW CHECKLIST)

### 5.1 General
- [ ] Tuân thủ naming convention
- [ ] Có header comment (mục đích, input/output, RB mapping)
- [ ] `SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON;` cho filtered index/TVP
- [ ] `SET NOCOUNT ON;` ở đầu SP/Trigger
- [ ] `SET XACT_ABORT OFF` + `XACT_STATE()` handling trong SP có transaction
- [ ] `TRY...CATCH` với `XACT_STATE()` logic đúng (1/-1/0)
- [ ] Wrapper error codes (5xxxx) cho doomed/rollback fail
- [ ] `LEFT(@ErrorMessage, 2048)` trước `THROW`

### 5.2 Performance
- [ ] Không `SELECT *` – liệt kê column
- [ ] Không function trên column trong WHERE (SARGable)
- [ ] Index hint chỉ khi cần thiết, có comment lý do
- [ ] `NOLOCK` chỉ cho báo cáo read-only, có comment rủi ro
- [ ] Parameterized queries (không concatenate SQL)

### 5.3 Safety
- [ ] `IF NOT EXISTS` / `IF OBJECT_ID...` trước CREATE
- [ ] `CREATE OR ALTER` cho SP/Function/Trigger/View
- [ ] `THROW` thay vì `RAISERROR` (trừ khi cần severity tùy chỉnh)
- [ ] Không `DROP`/`TRUNCATE`/`DELETE` dữ liệu production trong script
- [ ] Test script phải có `BEGIN TRAN` + `ROLLBACK` (không commit test data)

### 5.4 Documentation
- [ ] Header comment đầy đủ: Purpose, Input, Output, RB, Tables R/W
- [ ] Inline comment cho logic phức tạp
- [ ] Cập nhật `Decision_Log.md` nếu có quyết định mới
- [ ] Cập nhật `Physical_Design_Traceability_Matrix.md` nếu thêm RB/object

---

## 6. QUY TẮC TEST & EVIDENCE

### 6.1 Test Execution
```bash
# Chạy test suite
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i tests/Functional/Test_sp_LapHoaDon.sql -o results/Logs/Test_sp_LapHoaDon_<YYYYMMDD_HHMMSS>.log
```

### 6.2 Evidence Collection
| Evidence | Location | Naming |
|----------|----------|--------|
| Test output log | `results/Logs/` | `Test_<Suite>_<YYYYMMDD_HHMMSS>.log` |
| Execution Plan (XML) | `results/Execution_Plans/` | `Plan_<Query>_<YYYYMMDD>.sqlplan` |
| STATISTICS IO/TIME | `results/Benchmark_Results/` | `Stats_<Query>_<YYYYMMDD>.txt` |
| Screenshots | `results/Screenshots/` | `SS_<TestID>_<YYYYMMDD>.png` |
| Concurrency log | `results/Logs/` | `Concurrency_<TC>_<YYYYMMDD>.log` |

### 6.3 Test Report Template
```markdown
# Test Report: <Suite Name>
- **Date:** YYYY-MM-DD
- **Executor:** <Name>
- **Environment:** SQL Server 2022, FitLifeHub DB
- **Test Cases:** <Total> / <Passed> / <Failed>
- **Duration:** <X> minutes
- **Evidence:** Link logs, plans, screenshots
- **Issues:** <List any FAIL with details>
```

---

## 7. QUY TẮC CẬP NHẬT TRACEABILITY MATRIX

Mỗi khi thêm/sửa RB hoặc object:

1. Mở `docs/Physical_Design_Traceability_Matrix.md`
2. Thêm/cập nhật row:
   - RB ID
   - Object Name / File SQL
   - Implementation Status
   - Test Case ID
   - Evidence Link
3. Commit với message: `docs(traceability): update RB<XX> mapping for <object>`

---

## 8. QUY TẮC CẬP NHẬT DECISION LOG

Mỗi quyết định kỹ thuật mới:

1. Mở `docs/Decision_Log.md`
2. Thêm vào section phù hợp (Đã chốt / Giả định / Cần nhóm xác nhận)
4. Format:
   ```markdown
   ## <Số thứ tự>. <Tóm tắt quyết định>
   - **Vấn đề:** ...
   - **Phân tích:** ...
   - **Quyết định:** ...
   - **Lý do:** ...
   - **Tác động:** ...
   - **Người quyết định:** ...
   - **Ngày:** YYYY-MM-DD
   ```
5. Commit: `docs(decision): add decision on <topic>`

---

## 9. CI/CD PIPELINE (GỢI Ý)

```yaml
# .github/workflows/sql-check.yml
name: SQL Syntax & Style Check

on: [push, pull_request]

jobs:
  sql-lint:
    runs-on: windows-latest
    steps:
      - uses: actions/checkout@v4
      - name: Install sqlcmd
        run: choco install sqlcmd -y
      - name: Check syntax (dry-run)
        run: |
          for file in sql/**/*.sql; do
            sqlcmd -S "(localdb)\MSSQLLocalDB" -i "$file" -b -f 65001 -o NUL 2>&1 || exit 1
          done
      - name: Naming convention check
        run: python scripts/check_naming.py sql/
```

---

## 10. ISSUE TEMPLATE

### Bug Report
```markdown
**Mô tả lỗi:** ...
**Steps to reproduce:**
1. ...
2. ...
**Expected:** ...
**Actual:** ...
**Environment:** SQL Server 2022, FitLifeHub DB
**Evidence:** Log/Plan/Screenshot
**Related RB:** RB<XX>
```

### Feature Request
```markdown
**Feature:** ...
**Business Value:** ...
**RB Mapping:** RB<XX>
**Technical Approach:** ...
**Dependencies:** ...
**Test Plan:** ...
```

---

## 11. BRANCH PROTECTION RULES (GITHUB SETTINGS)

| Rule | Setting |
|------|---------|
| Require PR before merge | ✅ Enabled |
| Required approving reviews | 1 |
| Dismiss stale reviews | ✅ Enabled |
| Require status checks | ✅ Enabled (sql-lint, test-suite) |
| Require branches up to date | ✅ Enabled |
| Restrict pushes to main | ✅ Enabled (admins only) |
| Allow force pushes | ❌ Disabled |
| Allow deletions | ❌ Disabled |

---

## 12. LỊCH SỬ THAY ĐỔI

| Phiên bản | Ngày | Người tạo | Mô tả |
|-----------|------|-----------|-------|
| 1.0 | 2026-12-17 | AI Agent | Tạo từ project structure, AGENTS.md, best practices |

---

**KẾT THÚC TÀI LIỆU – GitHub Collaboration Guide**