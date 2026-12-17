# Performance Benchmark Plan — FitLife Hub

> Dự án: FitLife Hub – Advanced Database Project  
> Môn học: CSC12002 – Cơ sở dữ liệu nâng cao  
> Mã số đồ án: 2627.ADB.01  
> DBMS: Microsoft SQL Server 2022 Developer  
> Trạng thái: **FINALIZED** – Sẵn sàng cho giai đoạn code SQL triển khai  

---

## 1. MỤC TIÊU BENCHMARK

1. **Xác minh hiệu quả Index** – So sánh truy vấn có/không index
2. **Xác minh Partition Elimination** – CHECKIN partitioned vs non-partitioned
3. **Xác minh View/Function overhead** – Inline TVF vs scalar function (nếu có)
4. **Baseline cho tối ưu hóa sau này** – Số liệu tham chiếu cho Phase 2+
5. **Báo cáo so sánh** – Có/không index, có/không partition, có/không bảng tổng hợp

---

## 2. TRUY VẤN CẦN ĐO (TỪ SPEC §15.4, §16)

| Benchmark ID | Mô tả | Bảng liên quan | Index/Partition test | Metric chính |
|--------------|-------|----------------|----------------------|--------------|
| BM-01 | Tra cứu HV theo MaHV/SoDT/CCCD/MaThe | HOIVIEN | UK_HOIVIEN_* (có/không) | Elapsed, Logical Reads, Seek vs Scan |
| BM-02 | Kiểm tra quyền Check-in | HOIVIEN, DANGKYGOI, GOIDICHVU | `fn_KiemTraQuyenCheckIn` + IX_DANGKYGOI_TrangThai | Elapsed < 50ms target |
| BM-03 | Lịch sử Check-in 1 tháng | CHECKIN (partitioned) | CI_CHECKIN_TGVao (partitioned) vs non-partitioned | Partition Elimination (partitions accessed) |
| BM-04 | Lịch sử Check-in theo CN | CHECKIN | IX_CHECKIN_CNVao vs full scan | Logical Reads, Elapsed |
| BM-05 | Doanh thu theo CN/Tháng | HOADON, CHITIETBANHANG | IX_HOADON_NgayLap, IX_HOADON_TrangThai, IX_CTBH_HD | Group By performance |
| BM-06 | Lịch PT theo PT/CN | LICHHENPT | IX_LICHHENPT_PT (filtered), IX_LICHHENPT_CN | Seek vs Scan |
| BM-07 | Lịch sử công tác NV | CONGTAC | IX_CONGTAC_NV_Ngay, IX_CONGTAC_CN_Ngay | Join + Filter |
| BM-08 | Hiệu suất PT / Hoa hồng | LICHHENPT, HLV, CONGTAC, GOIDICHVU | `fn_LayChiNhanhTheoThoiDiem` + IX_CONGTAC_NV_Ngay | Inline TVF overhead |
| BM-09 | Tồn kho / Cảnh báo thấp | TONKHO, SANPHAM | IX_TONKHO_SoLuong (index thường), IX_TONKHO_MaCN | Predicate 2 cột efficiency |
| BM-10 | Tra cứu HV theo SĐT (Check-in path) | HOIVIEN | UK_HOIVIEN_SoDT / MaThe | < 50ms target |

---

## 3. CHIẾN LƯỢC SO SÁNH (BEFORE / AFTER)

### 3.1 So sánh Index (Có / Không Index)

| Bước | Mô tả |
|------|-------|
| 1 | Chạy truy vấn trên schema **KHÔNG có index** (chỉ PK/FK) → ghi nhận baseline |
| 2 | Tạo index theo thiết kế (48 index) |
| 3 | Chạy lại cùng truy vấn → ghi nhận optimized |
| 4 | So sánh: Elapsed Time, CPU Time, Logical Reads, Physical Reads, Execution Plan |

**Lưu ý:** Không DROP index trên DB chính. Tạo DB benchmark riêng (`FitLifeHub_Benchmark`) hoặc dùng schema `perf` đã có.

### 3.2 So sánh Partition (CHECKIN)

| Bước | Mô tả |
|------|-------|
| 1 | Tạo bảng `perf.CHECKIN_NonPartitioned` (copy schema, KHÔNG partitioned) |
| 2 | Insert 300k rows cùng dữ liệu |
| 3 | Chạy query `WHERE TGVao BETWEEN '2026-06-01' AND '2026-06-30'` trên cả 2 bảng |
| 4 | So sánh: Partitions accessed (Execution Plan), Logical Reads, Elapsed Time |

**Expected:** Partitioned table chỉ scan 1 partition (tháng 6) vs Non-partitioned scan toàn bảng.

### 3.3 So sáng View / Function

| Bước | Mô tả |
|------|-------|
| 1 | Chạy query trực tiếp JOIN vs query qua View (`vw_Checkin_Stats`) |
| 2 | Chạy `fn_KiemTraQuyenCheckIn` inline TVF vs logic viết inline trong query |
| 3 | So sánh Execution Plan (inline TVF nên được expand) |

---

## 4. METRICS THU THẬP

| Metric | Tool | Ý nghĩa |
|--------|------|---------|
| **Elapsed Time** | `SET STATISTICS TIME ON` | Thời gian thực tế (wall clock) |
| **CPU Time** | `SET STATISTICS TIME ON` | Thời gian CPU tiêu thụ |
| **Logical Reads** | `SET STATISTICS IO ON` | Số page 8KB đọc từ buffer pool |
| **Physical Reads** | `SET STATISTICS IO ON` | Số page đọc từ disk |
| **Execution Plan (Actual)** | `SET STATISTICS XML ON` / SSMS | Index Seek/Scan, Partition Elimination, Join type, Row estimates |
| **Partitions Accessed** | Execution Plan → Partitioned operator | Số partition thực tế scan |
| **Index Seek vs Scan** | Execution Plan | Seek = tốt, Scan = cần review |
| **Row Estimates vs Actual** | Execution Plan | Cardinality estimation accuracy |
| **Memory Grant** | Execution Plan | Spill to tempdb? |
| **Parallelism** | Execution Plan | DOP, exchange operators |

---

## 5. BENCHMARK DATA (TỪ `sql/07_Benchmarks/02_Generate_PerfData.sql`)

| Dataset | Target Rows | Mô tả |
|---------|-------------|-------|
| `perf.CHECKIN` | 300,000 | Bảng không partitioned (control) |
| `perf.CHECKIN_Partitioned` | 300,000 | Bảng partitioned theo TGVao (test partition elimination) |
| `perf.HOADON` | 70,000 | Hóa đơn 'Đã thanh toán', 12 CN, 13 tháng |
| `perf.CHITIETBANHANG` | 140,000 | 2 dòng/HD, JOIN SANPHAM |
| `perf.HOIVIEN` | 1,000 | Lookup test |
| `perf.SANPHAM` | 100 | JOIN cho CHITIETBANHANG |
| `perf.TONKHO` | 1,200 | 12 CN × 100 SP |
| `perf.Numbers` | 1,000,000 | Helper table cho set-based generation |

**Phân bố dữ liệu CHECKIN:**
- Thời gian: 2026-01-02 đến 2027-07-28 (19 tháng)
- Tập trung 17h–20h (giờ cao điểm)
- 10% chưa check-out (TGRa IS NULL)

**Phân bố HOADON:**
- 12 CN, 13 tháng (2026-01 → 2026-12 + 2027-01)
- Trạng thái: 100% 'Đã thanh toán', DaTruKho=1
- TongTien phân bố 1M – 10M VNĐ

---

## 6. BENCHMARK EXECUTION PROCEDURE

### 6.1 Setup (Chạy 1 lần)

```bash
# 1. Tạo schema perf + tables + Numbers
sqlcmd -i sql/07_Benchmarks/01_Create_PerfSchema.sql

# 2. Generate data (có thể mất vài phút)
sqlcmd -i sql/07_Benchmarks/02_Generate_PerfData.sql

# 3. Validate
sqlcmd -i sql/07_Benchmarks/03_Validate_PerfData.sql
```

### 6.2 Chạy Benchmark Queries

```bash
# Chạy script benchmark (có STATISTICS IO/TIME/XML)
sqlcmd -i sql/07_Benchmarks/05_Benchmark_Run.sql -o results/Benchmark_Results/Benchmark_Raw_<YYYYMMDD>.txt
```

### 6.3 Extract Metrics

```bash
# Parse output để lấy metrics vào CSV
# Elapsed, CPU, Logical Reads, Partitions Accessed, Index Seek/Scan
```

### 6.4 Cleanup (Sau khi xong)

```bash
sqlcmd -i sql/07_Benchmarks/99_Cleanup_PerfData.sql
```

---

## 7. BENCHMARK QUERY TEMPLATES (TỪ `04_Benchmark_Queries.sql`)

### BM-01: Tra cứu HV
```sql
-- Có index
SELECT * FROM perf.HOIVIEN WHERE MaHV = 'HV00000001';
SELECT * FROM perf.HOIVIEN WHERE SoDT = '0920000001';
-- Không index: DROP INDEX UK_HOIVIEN_SoDT ON perf.HOIVIEN; ... run ... CREATE INDEX ...
```

### BM-02: Kiểm tra quyền Check-in
```sql
SELECT * FROM dbo.fn_KiemTraQuyenCheckIn(N'HV0001', '2026-12-20T18:00:00');
```

### BM-03: Lịch sử Check-in 1 tháng (Partition Elimination)
```sql
-- Partitioned
SELECT COUNT_BIG(*) FROM perf.CHECKIN_Partitioned 
WHERE TGVao >= '2026-06-01' AND TGVao < '2026-07-01';
-- Non-partitioned
SELECT COUNT_BIG(*) FROM perf.CHECKIN 
WHERE TGVao >= '2026-06-01' AND TGVao < '2026-07-01';
```

### BM-04: Check-in theo CN
```sql
SELECT MaCN, COUNT_BIG(*) AS SoLan
FROM perf.CHECKIN
WHERE TGVao >= '2026-06-01' AND TGVao < '2026-07-01'
GROUP BY MaCN;
```

### BM-05: Doanh thu theo CN/Tháng
```sql
SELECT MaCN, YEAR(NgayLap) AS Nam, MONTH(NgayLap) AS Thang, SUM(TongTien) AS DoanhThu
FROM perf.HOADON
WHERE NgayLap >= '2026-01-01' AND NgayLap < '2027-01-01'
GROUP BY MaCN, YEAR(NgayLap), MONTH(NgayLap)
ORDER BY MaCN, Nam, Thang;
```

### BM-06: Lịch PT
```sql
SELECT MaPT, COUNT_BIG(*) AS SoBuoi
FROM perf.LICHHENPT
WHERE TrangThai = N'Đã hoàn thành'
GROUP BY MaPT;
```

### BM-07: Lịch sử công tác
```sql
SELECT ct.MaNV, ct.MaCN, COUNT_BIG(*) AS SoNgay
FROM perf.CONGTAC ct
GROUP BY ct.MaNV, ct.MaCN;
```

### BM-08: Hiệu suất PT
```sql
SELECT l.MaPT, COUNT_BIG(*) AS SoBuoi, AVG(CAST(l.DiemDanhGia AS FLOAT)) AS DiemTB
FROM perf.LICHHENPT l
WHERE l.TrangThai = N'Đã hoàn thành'
GROUP BY l.MaPT;
```

### BM-09: Tồn kho thấp
```sql
SELECT TOP (50) MaCN, MaSP, SoLuongTon, NguongTonToiThieu
FROM perf.TONKHO
WHERE SoLuongTon <= NguongTonToiThieu
ORDER BY SoLuongTon;
```

### BM-10: Tra cứu HV theo SĐT
```sql
SELECT MaHV, HoTen, HangTV, DiemLoyalty
FROM perf.HOIVIEN
WHERE SoDT = '0920000001';
```

---

## 8. REPORTING FORMAT

### 8.1 Bảng so sánh Index (Ví dụ BM-01)

| Query | Index State | Elapsed (ms) | CPU (ms) | Logical Reads | Physical Reads | Plan Type |
|-------|-------------|--------------|----------|---------------|----------------|-----------|
| BM-01 MaHV | No Index (PK only) | 15 | 12 | 120 | 5 | Clustered Index Scan |
| BM-01 MaHV | With UK_HOIVIEN_SoDT | 0 | 0 | 3 | 0 | Index Seek |
| BM-01 SoDT | No Index | 12 | 10 | 98 | 3 | Clustered Index Scan |
| BM-01 SoDT | With UK_HOIVIEN_SoDT | 0 | 0 | 3 | 0 | Index Seek |

### 8.2 Bảng so sánh Partition (BM-03)

| Table | Partitions Accessed | Logical Reads | Elapsed (ms) | Partition Elimination |
|-------|---------------------|---------------|--------------|----------------------|
| perf.CHECKIN_Partitioned | 1 (Partition 7) | 340 | 12 | YES |
| perf.CHECKIN (non-partitioned) | N/A (Heap/CI Scan) | 2,320 | 60 | NO |

### 8.3 Execution Plan Evidence

Lưu file `.xml` (Actual Execution Plan) cho mỗi query tại `results/Execution_Plans/BM-<ID>_<IndexState>.sqlplan`

---

## 9. EVIDENCE CHECKLIST

- [ ] Raw output `Benchmark_Raw_<YYYYMMDD>.txt`
- [ ] Parsed CSV metrics `Benchmark_Metrics_<YYYYMMDD>.csv`
- [ ] Execution Plan XML files (`results/Execution_Plans/`)
- [ ] Screenshots SSMS Execution Plan tab
- [ ] Comparison charts (Excel/Charts.js) cho báo cáo
- [ ] Notes về bất thường (parameter sniffing, spill, missing index hint)

---

## 10. LỊCH SỬ THAY ĐỔI

| Phiên bản | Ngày | Người tạo | Mô tả |
|-----------|------|-----------|-------|
| 1.0 | 2026-12-17 | AI Agent | Tạo từ Physical Design Specification §15, §16, audit report, 02_Generate_PerfData.sql |

---

**KẾT THÚC TÀI LIỆU – Performance Benchmark Plan**