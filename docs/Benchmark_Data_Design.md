# Benchmark Data Design — FitLife Hub

> Dự án: FitLife Hub – Advanced Database Project  
> Môn học: CSC12002 – Cơ sở dữ liệu nâng cao  
> Mã số đồ án: 2627.ADB.01  
> DBMS: Microsoft SQL Server 2022 Developer  
> Trạng thái: **FINALIZED** – Sẵn sàng cho giai đoạn code SQL triển khai  

---

## 1. MỤC TIÊU

Thiết kế dữ liệu benchmark trong schema `perf` (cô lập, không đụng 16 bảng chính) để:
1. Kiểm chứng **Partition Elimination** trên CHECKIN (300k rows)
2. Kiểm chứng **Index Seek/Scan** trên workload thực tế
3. So sánh **Before/After** index, partition, view/function
4. Đủ lớn để thấy rõ sự khác biệt Execution Plan (≥ 70k rows/bảng chính theo đề cương)

---

## 2. SCHEMA `perf` – CẤU TRÚC

Schema `perf` tách biệt hoàn toàn với schema `dbo`:
- Chỉ chứa bảng benchmark, helper table `Numbers`
- Cleanup chỉ `DROP SCHEMA perf` (an toàn, không đụng dữ liệu chính)
- Không có FK/PK/CHECK/DEFAULT phức tạp – chỉ đủ để chạy query

| Bảng | Mô tả | Partitioned? |
|------|-------|--------------|
| `perf.CHECKIN` | Control – KHÔNG partitioned | Không |
| `perf.CHECKIN_Partitioned` | Test partition elimination | **CÓ** (PF_CheckIn_ByMonth) |
| `perf.HOADON` | 70k hóa đơn Đã TT | Không |
| `perf.CHITIETBANHANG` | 140k chi tiết (2/HD) | Không |
| `perf.HOIVIEN` | 1k hội viên | Không |
| `perf.SANPHAM` | 100 sản phẩm | Không |
| `perf.TONKHO` | 1.2k tồn kho (12 CN × 100 SP) | Không |
| `perf.Numbers` | Helper 1..1,000,000 | Không |

---

## 3. TARGET ROW COUNTS (TỪ `02_Generate_PerfData.sql`)

| Dataset | Target Rows | Rationale |
|---------|-------------|-----------|
| `perf.CHECKIN` | 300,000 | Bảng lớn nhất, minh hoạ partition elimination |
| `perf.CHECKIN_Partitioned` | 300,000 | Cùng dữ liệu, test partitioned table |
| `perf.HOADON` | 70,000 | Đủ lớn cho GROUP BY tháng/CN, báo cáo doanh thu |
| `perf.CHITIETBANHANG` | 140,000 | 2 dòng/HD trung bình, covering index test |
| `perf.HOIVIEN` | 1,000 | Đủ cho lookup test, không quá lớn |
| `perf.SANPHAM` | 100 | JOIN cho CHITIETBANHANG |
| `perf.TONKHO` | 1,200 | 12 CN × 100 SP = 1.200 cặp |
| `perf.Numbers` | 1,000,000 | Helper set-based generation |

**Tổng:** ~612,300 rows (lightweight, chạy nhanh)

---

## 4. PHÂN BỐ DỮ LIỆU CHI TIẾT

### 4.1 `perf.Numbers` (Helper)
```sql
-- 1 .. 1,000,000
-- Dùng GENERATE_SERIES hoặc recursive CTE
-- Dùng cho set-based INSERT tất cả bảng khác
```

### 4.2 `perf.HOIVIEN` (1,000 rows)
| Column | Generation Logic |
|--------|------------------|
| MaHV | `HV` + 8-digit zero-padded (1..1000) |
| HoTen | `N'Hội viên ' + CAST(n AS NVARCHAR)` |
| (Khác) | NULL hoặc default đơn giản |

**Lookup test values:** `HV00000001` .. `HV00001000`

### 4.3 `perf.SANPHAM` (100 rows)
| Column | Generation Logic |
|--------|------------------|
| MaSP | `SP` + 8-digit zero-padded (1..100) |
| TenSP | `N'Sản phẩm ' + CAST(n AS NVARCHAR)` |
| GiaBan | `100000 + (n % 500) * 10000` (100k – 5M VNĐ) |
| LoaiSP | Cycling qua các loại |
| TrangThaiKD | `Đang kinh doanh` |

### 4.4 `perf.TONKHO` (1,200 rows = 12 CN × 100 SP)
| Column | Generation Logic |
|--------|------------------|
| MaCN | `CN` + 3-digit: `((n-1)/100)+1` → CN001..CN012 |
| MaSP | `SP` + 8-digit: `((n-1)%100)+1` → SP00000001..SP00000100 |
| SoLuongTon | `100 + (n % 1000)` (100..1099) |
| NguongTonToiThieu | Default 50 (hoặc random) |
| DaCanhBaoTonThap | 0 |

**Unique mapping:** Mỗi (MaCN, MaSP) xuất hiện đúng 1 lần.

### 4.5 `perf.HOADON` (70,000 rows)
| Column | Generation Logic |
|--------|------------------|
| MaHD | `HD` + 8-digit zero-padded (1..70000) |
| MaHV | `HV` + 6-digit: `((n % 1000) + 1)` → HV000001..HV001000 |
| MaNV | `NV` + 6-digit: `((n % 50) + 1)` → NV000001..NV000050 |
| MaCN | `CN` + 3-digit: `((n % 12) + 1)` → CN001..CN012 |
| NgayLap | `DATEADD(DAY, -(n % 365), '2027-01-01')` → phân bố 365 ngày |
| TongTien | `1000000 + (n % 900000)` → 1M..10M VNĐ |
| GiamGia | 0 |
| HinhThucTT | `N'Tiền mặt'` |
| TrangThai | `N'Đã thanh toán'` |
| DaTruKho | 1 |

**Phân bố:** 70k rows across 12 CN × 13 tháng (2026-01 → 2027-01)

### 4.6 `perf.CHITIETBANHANG` (140,000 rows = 2 dòng/HD)
| Column | Generation Logic |
|--------|------------------|
| MaHD | Từ `perf.HOADON` (CROSS JOIN 2 rows/HD) |
| MaSP | Random từ 1..100 (`ABS(CHECKSUM(MaHD)) + g.n) % 100 + 1`) |
| MaGoi | NULL (chỉ test sản phẩm) |
| SoLuong | `1 + (g.n % 5)` → 1..5 |
| DonGia | FROM `perf.SANPHAM.GiaBan` (JOIN) |

**Logic:** Mỗi HD có 2 dòng chi tiết sản phẩm ngẫu nhiên.

### 4.7 `perf.CHECKIN` (300,000 rows – NON-PARTITIONED Control)
| Column | Generation Logic |
|--------|------------------|
| MaHV | `HV` + 6-digit: `((n % 1000) + 1)` |
| MaCN | `CN` + 3-digit: `((n % 12) + 1)` |
| TGVao | `DATEADD(MINUTE, (n % 3000000), DATEADD(DAY, -(n % 365), '2027-01-01'))` |
| TGRa | 90% có giá trị: `TGVao + 10..70 phút`; 10% NULL (chưa ra) |
| CuaKiemSoat | `QR` + 8-digit zero-padded |

**Phân bố thời gian:** 2026-01-02 đến 2027-07-28 (19 tháng), tập trung phút ngẫu nhiên trong ngày.

### 4.8 `perf.CHECKIN_Partitioned` (300,000 rows – PARTITIONED Test)
**Cùng dữ liệu y hệt `perf.CHECKIN`** nhưng insert vào bảng partitioned để test partition elimination.

---

## 5. GENERATION METHOD (SET-BASED, KHÔNG LOOP)

**Nguyên tắc:** Chỉ dùng `INSERT ... SELECT ... FROM perf.Numbers` – không `WHILE`, không `CURSOR`, không `GENERATE_SERIES` (không portable SQL Server 2022 RTM).

```sql
-- Ví dụ pattern chung:
INSERT INTO perf.HOIVIEN (MaHV, HoTen)
SELECT N'HV' + RIGHT(N'000000' + CAST(n.n AS NVARCHAR(10)), 8),
       N'Hội viên ' + CAST(n.n AS NVARCHAR(20))
FROM perf.Numbers n
WHERE n.n <= 1000;
```

**Ưu điểm:**
- Chạy nhanh (set-based, parallel execution plan)
- Dễ debug (từng bảng một)
- Idempotent (WHERE n.n <= X)
- Dễ điều chỉnh row count

---

## 6. REFERENTIAL INTEGRITY (FK VALIDATION)

Mặc dù schema `perf` không khai báo FK, dữ liệu generation đảm bảo:

| Bảng | FK Logical | Validation |
|------|------------|------------|
| `perf.HOADON.MaHV` | → `perf.HOIVIEN.MaHV` | `n % 1000 + 1` đảm bảo trong 1..1000 |
| `perf.HOADON.MaCN` | → `perf.CHINHANH` (logic) | `n % 12 + 1` → CN001..CN012 |
| `perf.CHITIETBANHANG.MaHD` | → `perf.HOADON.MaHD` | CROSS JOIN từ HOADON |
| `perf.CHITIETBANHANG.MaSP` | → `perf.SANPHAM.MaSP` | JOIN ON MaSP |
| `perf.TONKHO.MaCN` | → 12 CN logic | `((n-1)/100)+1` |
| `perf.TONKHO.MaSP` | → `perf.SANPHAM.MaSP` | `((n-1)%100)+1` |

**Validation Script (`03_Validate_PerfData.sql`):**
- Orphan check: `LEFT JOIN ... WHERE parent IS NULL` → 0 rows
- Negative stock: `WHERE SoLuongTon < 0` → 0 rows
- Row counts match target
- Partition distribution: `sys.partitions` → 14 partitions CHECKIN_Partitioned

---

## 7. FILE TRIỂN KHAI LIÊN QUAN

| File | Mục đích | Trạng thái |
|------|----------|------------|
| `sql/07_Benchmarks/01_Create_PerfSchema.sql` | Tạo schema `perf`, 8 bảng, `perf.Numbers` (1M rows) | SOURCE READY |
| `sql/07_Benchmarks/02_Generate_PerfData.sql` | Sinh 612k+ rows set-based | SOURCE READY |
| `sql/07_Benchmarks/03_Validate_PerfData.sql` | Xác minh row counts, orphan, partition distribution | SOURCE READY |
| `sql/07_Benchmarks/04_Benchmark_Queries.sql` | 10 query template cho benchmark | SOURCE READY |
| `sql/07_Benchmarks/05_Benchmark_Run.sql` | Runner với STATISTICS IO/TIME/XML | SOURCE READY |
| `sql/07_Benchmarks/99_Cleanup_PerfData.sql` | `DROP SCHEMA perf` (an toàn) | SOURCE READY |

---

## 8. EXECUTION FLOW

```bash
# 1. Tạo schema + tables + Numbers (1M)
sqlcmd -i sql/07_Benchmarks/01_Create_PerfSchema.sql

# 2. Generate data (~2-5 phút tùy hardware)
sqlcmd -i sql/07_Benchmarks/02_Generate_PerfData.sql

# 3. Validate
sqlcmd -i sql/07_Benchmarks/03_Validate_PerfData.sql

# 4. Chạy benchmark queries (có STATISTICS IO/TIME/XML)
sqlcmd -i sql/07_Benchmarks/05_Benchmark_Run.sql -o results/Benchmark_Results/Benchmark_Raw_<YYYYMMDD>.txt

# 5. Parse metrics, lưu Execution Plan XML

# 6. Cleanup (khi xong)
sqlcmd -i sql/07_Benchmarks/99_Cleanup_PerfData.sql
```

---

## 9. PHÂN BIỆT 3 LOẠI DỮ LIỆU

| Loại | Mô tả | Ví dụ | Scope |
|------|-------|-------|-------|
| **Seed Reference Data** | Dữ liệu tham chiếu cố định, ít thay đổi | 583 rows trong 11 bảng `dbo` (CHINHANH, NHANVIEN, HOIVIEN 40, ...) | Production / Functional Test |
| **Functional Test Data** | Dữ liệu tạm tạo trong test suite, rollback sau mỗi case | `#Baseline`, fixture DKG/HD trong test SP | Test Suite (tempdb/rollback) |
| **Performance Benchmark Data** | Dữ liệu lớn, cô lập schema `perf`, persist cho multiple runs | 612k rows trong `perf.*` | Benchmark / Performance Test |

**Quan trọng:** Benchmark data **KHÔNG** dùng cho functional test và ngược lại. Schema `perf` tách biệt hoàn toàn.

---

## 10. VALIDATION CHECKLIST (SAU GENERATE)

- [ ] `perf.CHECKIN` = 300,000 rows
- [ ] `perf.CHECKIN_Partitioned` = 300,000 rows, 14 partitions (sys.partitions)
- [ ] `perf.HOADON` = 70,000 rows, 12 CN, 13 tháng
- [ ] `perf.CHITIETBANHANG` = 140,000 rows, JOIN MaSP valid
- [ ] `perf.HOIVIEN` = 1,000 rows
- [ ] `perf.SANPHAM` = 100 rows
- [ ] `perf.TONKHO` = 1,200 rows (12×100 unique MaCN+MaSP)
- [ ] Orphan check = 0 cho tất cả logical FK
- [ ] `SoLuongTon >= 0` cho tất cả TONKHO
- [ ] Partition distribution CHECKIN_Partitioned: 14 partitions có dữ liệu phân bố hợp lý

---

## 11. LỊCH SỬ THAY ĐỔI

| Phiên bản | Ngày | Người tạo | Mô tả |
|-----------|------|-----------|-------|
| 1.0 | 2026-12-17 | AI Agent | Tạo từ `02_Generate_PerfData.sql`, `03_Validate_PerfData.sql`, Physical Design Spec §15 |

---

**KẾT THÚC TÀI LIỆU – Benchmark Data Design**