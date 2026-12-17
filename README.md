# FitLife Hub Database Project

> **CSC12002 – Cơ sở dữ liệu nâng cao** | **Mã đồ án: 2627.ADB.01**  
> **Nhóm 02** – Trường ĐH Khoa học Tự nhiên, ĐHQG TP.HCM  
> **GVHD:** TS. Vũ Thị Mỹ Hằng, ThS. Tiết Gia Hồng  

---

## 📖 MỤC LỤC

1. [Tổng quan dự án](#-tổng-quan-dự-án)
2. [Công nghệ](#-công-nghệ)
3. [Kiến trúc cơ sở dữ liệu](#-kiến-trúc-cơ-sở-dữ-liệu)
4. [Cấu trúc thư mục](#-cấu-trúc-thư-mục)
5. [Hướng dẫn bắt đầu](#-hướng-dẫn-bắt-đầu)
6. [Triển khai cơ sở dữ liệu](#-triển-khai-cơ-sở-dữ-liệu)
7. [Kiểm thử](#-kiểm-thử)
8. [Benchmark hiệu năng](#-benchmark-hiệu-năng)
9. [Tài liệu thiết kế](#-tài-liệu-thiết-kế)
10. [Quy trình cộng tác GitHub](#-quy-trình-cộng-tác-github)
11. [Thành viên nhóm](#-thành-viên-nhóm)

---

## 🎯 TỔNG QUAN DỰ ÁN

**FitLife Hub** là hệ thống quản lý chuỗi 12 chi nhánh phòng tập trên toàn quốc, bao gồm các nghiệp vụ:

- **Quản lý chi nhánh & tiện ích** (12 CN, Gym/Yoga/GroupX/PT/Spa/Sauna/Cửa hàng)
- **Quản lý nhân sự & điều chuyển công tác** (PT, Lễ tân, Quản lý CN, NV bán hàng)
- **Quản lý hội viên & đăng ký gói** (Silver/Gold/Platinum, Loyalty 1 điểm/100k VNĐ)
- **Danh mục gói dịch vụ & sản phẩm** (Gym/Yoga/GroupX/PT 1-1/Spa, Whey/Phụ kiện)
- **Lập & thanh toán hóa đơn** (Tiền mặt/VNPay/Thẻ, giảm giá, trừ kho 1 lần)
- **Đặt lịch PT 1-1** (Chống overbooking bằng `sp_getapplock`)
- **Check-in / Check-out** (QR/RFID, < 50ms tại giờ cao điểm)
- **Quản lý kho & tồn kho** (Cảnh báo ngưỡng, nhập/xuất/điều chuyển)
- **Thống kê & Báo cáo quản trị** (Doanh thu, Hiệu suất PT, Tỷ lệ lấp đầy, Hoa hồng)

**5 Vấn đề hiệu năng cần giải quyết:**
1. Nghẽn Check-in giờ cao điểm (>10k lượt đồng thời, target < 50ms)
2. Overbooking lịch PT (Race condition đồng thời)
3. Bùng nổ dữ liệu Log & Báo cáo chậm (>300k rows/tháng)
4. Tính toán hạng hội viên quá tải (Cộng dồn ChiTieuNam, không quét lại)
5. Sai lệch hoa hồng PT do lịch sử công tác không chính xác

---

## ⚙️ CÔNG NGHỆ

| Thành phần | Công nghệ |
|------------|-----------|
| **DBMS** | Microsoft SQL Server 2022 Developer (16.0.1230.4) |
| **Ngôn ngữ** | T-SQL |
| **Ký tự** | Unicode (NVARCHAR), Tiền tệ DECIMAL(12,0)/DECIMAL(15,0) |
| **Mã định danh** | CHAR(10) (MaHV, MaGoi, MaSP, MaHD, MaDKG, MaLH, MaNV), CHAR(5) (MaCN), BIGINT IDENTITY (MaCheckIn, MaCTBH) |
| **Thời gian** | DATETIME2, DATE, TIME |
| **Phân vùng** | CHECKIN partitioned by TGVao (RANGE RIGHT, 13 boundary, 14 partitions) |
| **Công cụ** | sqlcmd, SSMS, Git, GitHub |

---

## 🏗️ KIẾN TRÚC CƠ SỞ DỮ LIỆU

### 16 Bảng chính thức (4 mảng nghiệp vụ)

| Mảng | Bảng | Mô tả |
|------|------|-------|
| **Hội viên** | `HOIVIEN` | Hồ sơ HV, hạng TV, điểm Loyalty, chi tiêu năm |
| | `DANGKYGOI` | Đăng ký gói dịch vụ, số buổi PT còn lại |
| | `CHECKIN` | Log ra/vào (Partitioned by TGVao) |
| | `LICHHENPT` | Lịch hẹn PT 1-1, trạng thái, đánh giá |
| **Bán hàng** | `HOADON` | Hóa đơn, tổng tiền, trạng thái, đã trừ kho |
| | `CHITIETBANHANG` | Dòng chi tiết (XOR: SP hoặc Goi), đơn giá lịch sử |
| | `SANPHAM` | Danh mục SP bán lẻ, giá, trạng thái KD |
| | `TONKHO` | Tồn kho theo CN+SP, ngưỡng cảnh báo |
| **Chi nhánh & Danh mục** | `CHINHANH` | 12 CN, địa chỉ, giờ mở/đóng, trạng thái |
| | `CHINHANH_TIENICH` | Tiện ích/CSVC tại từng CN (Gym, Yoga, PT, Spa...) |
| | `GOIDICHVU` | Danh mục gói (Gym, Yoga, GroupX, PT 1-1, Spa) |
| | `GOIPT` | Chuyên biệt hóa cho gói PT 1-1 (Số buổi) |
| **Nhân sự** | `NHANVIEN` | NV, chức vụ, lương cơ bản |
| | `HLV` | Chuyên môn, tỷ lệ hoa hồng (0-100%) |
| | `QUANLYCN` | Quan hệ 1-1 NV quản lý - CN |
| | `CONGTAC` | Lịch sử điều chuyển NV giữa CN (khóa ghép 3 cột) |

### 38 Ràng buộc nghiệp vụ (RB01–RB38)
- Định danh HV (RB01-RB02), Hạng TV (RB03), Loyalty/Chi tiêu (RB04-RB06)
- Chi nhánh/Tiện ích (RB07-RB08), Gói dịch vụ/PT (RB09-RB10)
- Sản phẩm/Tồn kho (RB11-RB16), Hóa đơn/Chi tiết (RB17-RB22)
- Đăng ký gói (RB23-RB24), Lịch PT (RB25-RB31)
- Check-in/out (RB32-RB35), Nhân sự/Công tác (RB36-RB38)

### Đối tượng programmable
| Loại | Số lượng | Danh sách |
|------|----------|-----------|
| **Stored Procedure** | 5 | `sp_LapHoaDon`, `sp_ThanhToanHoaDon`, `sp_DatLichPT`, `sp_CheckIn`, `sp_CheckOut` |
| **Function (inline TVF)** | 2 | `fn_KiemTraQuyenCheckIn`, `fn_LayChiNhanhTheoThoiDiem` |
| **Trigger** | 1 | `trg_LICHHENPT_KhongTrungLich` |
| **View** | 4 | `vw_HoVien_GoiHieuLich`, `vw_HoaDon_ThanhToan`, `vw_Checkin_Stats`, `vw_LichSuCongTac` |
| **Sequence** | 3 | `Seq_MaHD`, `Seq_MaDKG`, `Seq_MaLH` |
| **TVP** | 1 | `TTp_ChiTietHoaDon` |

### Index & Partition
- **48 Index** (15 PK CLUSTERED, 1 PK NONCLUSTERED CHECKIN, 27 Nonclustered, 5 Filtered)
- **CHECKIN Partition**: `PF_CheckIn_ByMonth` / `PS_CheckIn_ByMonth` (RANGE RIGHT, DATETIME2 TGVao, 13 boundary 2026-01-01..2027-01-01, 14 partitions, PRIMARY)
- **3 CHECKIN core index**: PK (NONCLUSTERED nonpartitioned), CI TGVao (CLUSTERED partitioned), UQ MaHV+TGVao (UNIQUE partitioned aligned)
- **3 index deviation**: IX_CHECKIN_HV, IX_CHECKIN_CNVao, IX_CHECKIN_ChuaRa – spec yêu cầu Nonaligned nhưng engine tự Aligned

---

## 📁 CẤU TRÚC THƯ MỤC

```
FitLifeHub_Database_Project/
├── docs/                           # Tài liệu thiết kế (Markdown)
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
│   ├── SQL_Implementation_Task_Breakdown.md
│   ├── GitHub_Collaboration_Guide.md
│   └── Decision_Log.md
├── sql/
│   ├── 00_Database/00_CreateDatabase.sql
│   ├── 01_Tables/02_CreateTables.sql
│   ├── 02_Constraints/03_Constraints.sql
│   ├── 03_Indexes_Partitions/
│   │   ├── 01_Partitioning_CheckIn.sql
│   │   ├── 04_Indexes.sql
│   │   ├── 05_VerifySchema.sql
│   │   └── Maintenance_Partition_CheckIn.sql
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
│   │   └── (NEW triggers/SPs pending)
│   ├── 06_Data/01_SeedReferenceData.sql
│   ├── 06_Query_Scenarios/ (10 scenario files)
│   ├── 07_Benchmarks/ (7 files)
│   ├── 08_Tests/
│   │   ├── Functional/ (4 test suites)
│   │   ├── Concurrency/ (4 test cases)
│   │   └── Performance/ (1 load test)
│   ├── 09_Maintenance/
│   ├── 99_Reset_DevOnly.sql
│   └── README.md
├── tests/ (legacy - moving to sql/08_Tests/)
├── reports/
│   ├── Physical_Design/ (8 reports)
│   └── Final_Report/Execution_Report.md
├── results/
│   ├── Benchmark/, Benchmark_Results/, Execution_Plans/, Logs/, Screenshots/
├── resources/Diagrams/, Sample_Data/
├── app/
├── .vscode/, .kilo/
├── .gitignore, AGENTS.md, kilo.json, README.md
```

---

## 🚀 HƯỚNG DẪN BẮT ĐẦU

### Yêu cầu hệ thống
- Windows 10/11 hoặc Windows Server 2019+
- SQL Server 2022 Developer Edition (hoặc Express)
- SQL Server Management Studio (SSMS) 19+
- `sqlcmd` utility (có sẵn với SQL Server)
- Git 2.40+

### Cài đặt nhanh
```bash
# 1. Clone repository
git clone https://github.com/<org>/FitLifeHub_Database_Project.git
cd FitLifeHub_Database_Project

# 2. Tạo database & schema (chạy lần 1)
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/00_Database/00_CreateDatabase.sql
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/03_Indexes_Partitions/01_Partitioning_CheckIn.sql
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/01_Tables/02_CreateTables.sql
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/02_Constraints/03_Constraints.sql
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/03_Indexes_Partitions/04_Indexes.sql
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/03_Indexes_Partitions/05_VerifySchema.sql

# 3. Seed data (583 rows)
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/06_Data/01_SeedReferenceData.sql

# 4. Deploy programmable objects
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/04_Procedures_Functions_Triggers/01_TTp_ChiTietHoaDon.sql
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/04_Procedures_Functions_Triggers/02_Seq_MaHD.sql
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/04_Procedures_Functions_Triggers/03_sp_LapHoaDon.sql
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/04_Procedures_Functions_Triggers/04_Sequences_Extra.sql
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/04_Procedures_Functions_Triggers/05_sp_ThanhToanHoaDon.sql
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/04_Procedures_Functions_Triggers/06_sp_DatLichPT.sql
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/04_Procedures_Functions_Triggers/09_functions.sql
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/04_Procedures_Functions_Triggers/10_sp_CheckIn.sql
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/04_Procedures_Functions_Triggers/11_sp_CheckOut.sql
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/04_Procedures_Functions_Triggers/12_trg_LICHHENPT_KhongTrungLich.sql
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/04_Procedures_Functions_Triggers/13_views.sql
```

---

## 🗄️ TRIỂN KHAI CƠ SỞ DỮ LIỆU

### Thứ tự triển khai (Dependency Order)

```
Phase 1: Foundation
├── 00_Database/00_CreateDatabase.sql
├── 03_Indexes_Partitions/01_Partitioning_CheckIn.sql
├── 01_Tables/02_CreateTables.sql
├── 02_Constraints/03_Constraints.sql
├── 03_Indexes_Partitions/04_Indexes.sql
├── 03_Indexes_Partitions/05_VerifySchema.sql
└── 06_Data/01_SeedReferenceData.sql

Phase 2: Programmable Objects (idempotent - CREATE OR ALTER)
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
└── (NEW triggers/SPs)

Phase 3: Query Scenarios (read-only)
├── 06_Query_Scenarios/Scenario_01..10.sql

Phase 4: Tests
├── 08_Tests/Functional/*.sql
├── 08_Tests/Concurrency/*.sql

Phase 5: Benchmark (isolated schema perf)
├── 07_Benchmarks/01_Create_PerfSchema.sql
├── 07_Benchmarks/02_Generate_PerfData.sql
├── 07_Benchmarks/03_Validate_PerfData.sql
├── 07_Benchmarks/04_Benchmark_Queries.sql
├── 07_Benchmarks/05_Benchmark_Run.sql
└── 07_Benchmarks/99_Cleanup_PerfData.sql
```

### Lưu ý quan trọng
- **`03_Constraints.sql`**: CHỈ CHẠY 1 LẦN (fail-fast nếu object đã tồn tại)
- **Seed data**: Idempotent – chạy lại an toàn (INSERT WHERE NOT EXISTS)
- **Programmable objects**: `CREATE OR ALTER` – chạy lại an toàn
- **Benchmark**: Schema `perf` cô lập – cleanup chỉ đụng `perf.*`

---

## 🧪 KIỂM THỬ

### Functional Tests (4 suites, 38 cases)

```bash
# Chạy test suite
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i tests/Functional/Test_sp_LapHoaDon.sql -o results/Logs/Test_sp_LapHoaDon_$(date +%Y%m%d_%H%M%S).log
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i tests/Functional/Test_sp_ThanhToanHoaDon.sql -o results/Logs/Test_sp_ThanhToanHoaDon_$(date +%Y%m%d_%H%M%S).log
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i tests/Functional/Test_sp_DatLichPT.sql -o results/Logs/Test_sp_DatLichPT_$(date +%Y%m%d_%H%M%S).log
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i tests/Functional/Test_CheckIn_Functions_Trigger.sql -o results/Logs/Test_CheckIn_Func_Trigger_$(date +%Y%m%d_%H%M%S).log
```

**Kết quả mong đợi:**
- `Test_sp_LapHoaDon`: 15/15 PASS
- `Test_sp_ThanhToanHoaDon`: 8/8 PASS  
- `Test_sp_DatLichPT`: 7/7 PASS
- `Test_CheckIn_Functions_Trigger`: PASS (assertions + trigger guard)

### Concurrency Tests (2-session)

```bash
# Mở 2 cửa sổ SSMS, chạy song song SessionA.sql & SessionB.sql
# TC-CONC-01: PT Overbooking → A: SUCCESS, B: 53008
# TC-CONC-02: Payment Double-Submit → A: SUCCESS, B: Early return
# TC-CONC-03: Stock Race → A: SUCCESS (stock=0), B: 52006
# TC-CONC-04: Check-in Concurrent → A: SUCCESS, B: 54002
```

### Load Test (Optional)
```bash
# 10.000 check-in đồng thời
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i tests/Performance/LoadTest_10k_CheckIn.sql
# Target: Avg < 50ms, 99th percentile < 100ms, 0 deadlock (error 1205)
```

---

## ⚡ BENCHMARK HIỆU NĂNG

### Dữ liệu benchmark (Schema `perf` - cô lập)

| Bảng | Target Rows | Mô tả |
|------|-------------|-------|
| `perf.CHECKIN` | 300,000 | Control (non-partitioned) |
| `perf.CHECKIN_Partitioned` | 300,000 | Test partition elimination |
| `perf.HOADON` | 70,000 | 12 CN × 13 tháng, Đã TT |
| `perf.CHITIETBANHANG` | 140,000 | 2 dòng/HD |
| `perf.HOIVIEN` | 1,000 | Lookup test |
| `perf.SANPHAM` | 100 | JOIN cho CTBH |
| `perf.TONKHO` | 1,200 | 12 CN × 100 SP |

### Chạy benchmark

```bash
# 1. Tạo schema perf + tables + Numbers (1M)
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/07_Benchmarks/01_Create_PerfSchema.sql

# 2. Generate data (~2-5 phút)
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/07_Benchmarks/02_Generate_PerfData.sql

# 3. Validate
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/07_Benchmarks/03_Validate_PerfData.sql

# 4. Chạy benchmark queries (có STATISTICS IO/TIME/XML)
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/07_Benchmarks/05_Benchmark_Run.sql -o results/Benchmark_Results/Benchmark_Raw_$(date +%Y%m%d).txt

# 5. Cleanup khi xong
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i sql/07_Benchmarks/99_Cleanup_PerfData.sql
```

### 10 Benchmark Queries (BM-01..BM-10)

| BM | Mô tả | Key Metric |
|----|-------|------------|
| BM-01 | Tra cứu HV theo MaHV/SoDT/CCCD/MaThe | Index Seek < 1ms |
| BM-02 | Kiểm tra quyền Check-in | Inline TVF < 50ms |
| BM-03 | Lịch sử Check-in 1 tháng | Partition Elimination (1/14 partitions) |
| BM-04 | Check-in theo CN | IX_CHECKIN_CNVao Seek |
| BM-05 | Doanh thu theo CN/Tháng | Group By + Covering Index |
| BM-06 | Lịch PT theo PT/CN | IX_LICHHENPT_PT Filtered |
| BM-07 | Lịch sử công tác NV | IX_CONGTAC_NV_Ngay |
| BM-08 | Hiệu suất PT / Hoa hồng | Inline TVF + Join |
| BM-09 | Tồn kho / Cảnh báo thấp | IX_TONKHO_SoLuong (benchmark needed) |
| BM-10 | Tra cứu HV theo SĐT | UK_HOIVIEN_SoDT Seek |

**Evidence thu thập:** `results/Execution_Plans/*.sqlplan`, `results/Benchmark_Results/*.csv`, `results/Screenshots/*.png`

---

## 📚 TÀI LIỆU THIẾT KẾ

| File | Mô tả |
|------|-------|
| `docs/DeCuong_DoAn.md` | Đề cương đồ án (từ PDF) |
| `docs/ThietKeMucQuanNiem.md` | Thiết kế mức quan niệm (10 quy trình, 38 RB, tần suất) |
| `docs/ThietKeMucLogic.md` | Thiết kế mức logic (16 bảng, khóa, PTH, dạng chuẩn, RB chi tiết) |
| `docs/Physical_Design_Specification.md` | **Spec chính** – Physical design đầy đủ (1198 lines) |
| `docs/Physical_Data_Dictionary.md` | Data Dictionary 16 bảng + Schema Contract |
| `docs/Physical_Constraint_Design.md` | Ma trận PK/FK/UK/CHECK/DEFAULT + RB mapping |
| `docs/Physical_Index_Design.md` | 48 Index chi tiết + deviation + benchmark plan |
| `docs/Physical_Partition_Design.md` | CHECKIN partition chi tiết + maintenance |
| `docs/Programmability_Design.md` | 5 SP, 2 TVF, 1 Trigger, 4 Views spec |
| `docs/Transaction_Concurrency_Design.md` | Isolation level, locking, deadlock prevention |
| `docs/Usage_Scenarios_Specification.md` | 10 Usage Scenarios (UC-01..UC-10) |
| `docs/Functional_Test_Strategy.md` | Test strategy + 200+ test cases |
| `docs/Concurrency_Test_Plan.md` | 4 concurrency test cases chi tiết |
| `docs/Performance_Benchmark_Plan.md` | Benchmark plan + metrics + reporting |
| `docs/Benchmark_Data_Design.md` | Perf schema data design (612k rows) |
| `docs/Physical_Design_Traceability_Matrix.md` | 38 RB → Object/File/Test mapping |
| `docs/SQL_Implementation_Roadmap.md` | File inventory, dependency order, validation |
| `docs/SQL_Implementation_Task_Breakdown.md` | Task breakdown cho 4 thành viên (10 tuần) |
| `docs/GitHub_Collaboration_Guide.md` | Git workflow, naming, review, CI/CD |
| `docs/Decision_Log.md` | 23 quyết định kỹ thuật đã chốt/pending |
| `reports/Physical_Design/*.md` | 8 báo cáo chi tiết |
| `reports/Final_Report/Execution_Report.md` | Lịch sử triển khai & test thực tế |

---

## 🤝 QUY TRÌNH CỘNG TÁC GITHUB

### Branch Strategy
| Branch | Purpose | Protection |
|--------|---------|------------|
| `main` | Production-ready | Required PR, 1 review, CI pass |
| `develop` | Integration | Merge from feature/fix |
| `feature/<id>-<desc>` | New feature | From develop |
| `fix/<id>-<desc>` | Bug fix | From develop/main |
| `docs/<id>-<desc>` | Documentation | From develop |

### Commit Convention
```
<type>(<scope>): <subject>

feat(sp): add sp_DatLichPT with applock
fix(index): correct IX_CHECKIN_CNVao alignment
docs(traceability): add RB10 mapping
test(concurrency): add PT overbooking 2-session
```

### PR Process
1. Tạo branch từ `develop`
2. Code + Test local
3. Commit theo convention
4. Push & tạo PR vào `develop`
4. PR Template: Mô tả, Issue link, Test evidence, Checklist
5. Review: ≥ 1 approve
6. CI: Syntax check + Test suite pass
7. Squash & merge → Delete branch

### Code Review Checklist (SQL)
- [ ] Naming convention đúng
- [ ] Header comment đầy đủ (Purpose, Input, Output, RB, Tables R/W)
- [ ] `SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON;` cho filtered index/TVP
- [ ] `SET XACT_ABORT OFF` + `XACT_STATE()` handling
- [ ] `TRY...CATCH` với `XACT_STATE()` logic (1/-1/0)
- [ ] Wrapper error codes (5xxxx) cho doomed/rollback fail
- [ ] `LEFT(@ErrorMessage, 2048)` trước `THROW`
- [ ] Không `SELECT *`, không function trên column trong WHERE
- [ ] `IF NOT EXISTS` / `CREATE OR ALTER` an toàn
- [ ] Cập nhật `Decision_Log.md` + `Traceability_Matrix.md` nếu cần

---

## 👥 THÀNH VIÊN NHÓM

| MSSV | Họ tên | Vai trò | Mảng phụ trách (Theo thiết kế logic) |
|------|--------|---------|--------------------------------------|
| **24127064** | **Lương Minh Khôi** | Database Engineer | Hội viên: HOIVIEN, DANGKYGOI, CHECKIN, LICHHENPT (RB01-RB06, RB23-RB24, RB32-RB35) |
| **24127116** | **Phạm Lâm Quyền** (Nhóm trưởng) | Team Lead + DB Engineer | Bán hàng: HOADON, CHITIETBANHANG, SANPHAM, TONKHO (RB11, RB13-RB22) |
| **24127339** | **Trần Nhật Đăng** | DB Engineer | Chi nhánh & Danh mục: CHINHANH, CHINHANH_TIENICH, GOIDICHVU, GOIPT (RB07-RB10, RB12) |
| **24127354** | **Phan Ngọc Duy** | DB Engineer | Nhân sự: NHANVIEN, HLV, QUANLYCN, CONGTAC (RB25-RB31, RB36-RB38) |

**GVHD:** TS. Vũ Thị Mỹ Hằng (hthvy@fit.hcmus.edu.vn), ThS. Tiết Gia Hồng (tghong@fit.hcmus.edu.vn)

---

## 📄 LICENSE & ACKNOWLEDGMENTS

- Dự án môn học **CSC12002 – Cơ sở dữ liệu nâng cao** – HK2 2025-2026
- Mã đồ án: **2627.ADB.01** – Nhóm 02
- Trường Đại học Khoa học Tự nhiên, ĐHQG TP.HCM
- Tài liệu tham khảo: `docs/DeCuong_DoAn.md`, `docs/ThietKeMucQuanNiem.md`, `docs/ThietKeMucLogic.md`

---

## 📞 LIÊN HỆ

- **Repository:** https://github.com/<org>/FitLifeHub_Database_Project
- **Issues:** GitHub Issues cho bug/feature request
- **Discussions:** GitHub Discussions cho thiết kế/kiến trúc
- **Email GVHD:** hthvy@fit.hcmus.edu.vn, tghong@fit.hcmus.edu.vn

---

*Last updated: 2026-12-17 | Version 1.0 | FitLife Hub Database Project Team*