# Báo cáo Benchmark — FitLife Hub (mức vật lý)

> Ngày đo: 18/12/2026 · Người thực hiện: Đăng · DB đo: `FitLifeHub_Benchmark` (clone của `FitLifeHub`)
> Thay cho bản cũ "Not measured / Blocked". Số liệu thô: `results/Benchmark_Results/`, plan: `results/Execution_Plans/`.

---

## 1. Tóm tắt

| # | Kết luận | Bằng chứng |
|---|---|---|
| 1 | **Index đúng thiết kế giảm logical reads từ 8 đến hơn 1.000 lần** ở 8/10 truy vấn nghiệp vụ (tra cứu HV, quyền check-in RB32, lịch sử check-in, hóa đơn, lịch PT…). Plan chuyển từ *Scan* sang *Seek*. | BM-01 → BM-09 |
| 2 | **Phát hiện lỗi thiết kế:** filtered index `IX_CHECKIN_ChuaRa` **không được optimizer dùng** vì thiếu cột lọc `TGRa`. Truy vấn "ai đang ở trong phòng tập" đọc 6.112 trang. Thêm `TGRa` vào `INCLUDE` thì chỉ còn **3 trang** (ít hơn khoảng 2.000 lần). | BM-04, BM-11 |
| 3 | Với báo cáo tổng hợp (top sản phẩm tháng), index giảm reads 2,5 lần nhưng **chậm hơn** (78 ms so với 40 ms) vì plan chuyển sang Nested Loops. Index không phải lúc nào cũng nhanh hơn. | BM-10 |
| 4 | **Partition CHECKIN theo tháng**: truy vấn có lọc theo tháng chỉ đọc 1/14 partition (*partition elimination*), reads ít hơn 1,6 lần. Truy vấn **không** lọc thời gian thì tốn hơn (phải seek vào cả 14 partition). Thời gian chạy gần như nhau vì đã có clustered index trên `TGVao`. | BP-01 → BP-06 |
| 5 | **Lợi ích lớn nhất của partition là bảo trì:** xóa dữ liệu 1 tháng (88.320 dòng) bằng `TRUNCATE … WITH (PARTITIONS)` mất **0 ms và 63 KB log**, còn `DELETE` mất **1.021 ms và 52.913 KB log**. Rebuild index 1 tháng mất 33 ms, rebuild cả bảng mất 149 ms. | M-01, M-02 |
| 6 | **Phát hiện lỗi thiết kế:** `PK_CHECKIN` là NONCLUSTERED trên `[PRIMARY]` (**không aligned**), nên `TRUNCATE`/`SWITCH` partition **bị lỗi 3756**. Cần đổi PK thành aligned, ví dụ `(MaCheckIn, TGVao)` trên `PS_CheckIn_ByMonth`, mới dùng được lợi ích ở mục 5. | M-02 |
| 7 | Hai số bất thường cũ (34.872 ms và 91.564 ms) **không tái hiện được**: đo lại cùng truy vấn trên dữ liệu lớn hơn chỉ mất 15–31 ms. CPU nhỏ mà elapsed lớn nghĩa là thời gian khi đó bị tốn vào việc **chờ**, không phải do truy vấn. Không dùng 2 số cũ. | AN-01, AN-02 |

---

## 2. Phương pháp

### 2.1 Vì sao dùng DB clone, không dùng schema `perf` cũ
Bộ script cũ (`legacy_perf_schema/`) chạy trên bảng giả `perf.*`. Các bảng này không có index của thiết kế, và `perf.CHECKIN` "không partition" lại khác cả index lẫn partition so với bản partition. Vì vậy bộ cũ không đo được "có/không index" của thiết kế thật. Bộ mới làm theo phương án "Tạo DB benchmark riêng" trong `docs/Performance_Benchmark_Plan.md` §3.1:

1. `01_Create_BenchDB.sql`: `BACKUP … COPY_ONLY` FitLifeHub rồi `RESTORE` thành `FitLifeHub_Benchmark`. DB mới có **đúng 16 bảng, toàn bộ index, partition, function và trigger** của thiết kế. DB chính không bị đụng tới.
2. `02_Generate_BenchData.sql`: sinh dữ liệu vào **bảng thật**, FK/CHECK vẫn bật. Trigger chỉ tắt trong lúc nạp hàng loạt, nạp xong bật lại. Sau đó `UPDATE STATISTICS … WITH FULLSCAN`.
3. "Không index" = `ALTER INDEX … DISABLE` **đúng index cần đo**; các index khác giữ nguyên. Đo xong thì `REBUILD`.
4. "Không partition" = bảng `CHECKIN_KhongPartition`: **cùng 1.000.000 dòng, cùng 6 index**, đặt trên `[PRIMARY]`. Khác biệt duy nhất so với `CHECKIN` là partition.

### 2.2 Cách đo (`Run_Benchmark.ps1`)
Mỗi truy vấn được đo như sau:
- **1 lần lạnh**: `CHECKPOINT; DBCC DROPCLEANBUFFERS` rồi chạy, ghi lại physical/read-ahead reads và elapsed.
- **5 lần ấm**: lấy trung vị elapsed/CPU (`SET STATISTICS TIME`), thời gian phía client và wait lớn nhất của phiên.
- **1 lần lấy plan**: `SET STATISTICS XML ON`, lưu file `.sqlplan` (Actual Execution Plan), đọc toán tử truy cập và số partition đã đọc.

**Chỉ số chính là logical reads** (số trang 8 KB đọc từ bộ nhớ). Chỉ số này ổn định giữa các lần chạy và không phụ thuộc máy. Thời gian chỉ để tham khảo vì 3 lý do:
- Toàn bộ dữ liệu (khoảng 580 MB) nằm gọn trong RAM 56 GB.
- Ổ là SSD.
- `CPU time` của Windows có độ phân giải khoảng 15,6 ms, nên các số 0, 15, 16 ms là làm tròn.

### 2.3 Môi trường
SQL Server 2025 Developer (17.0.1000.7, x64) · 16 CPU logic · RAM 56 GB · MAXDOP 8 · Windows 11 · READ COMMITTED (RCSI tắt).

### 2.4 Dữ liệu benchmark (ngày chốt 18/12/2026)

| Bảng | Số dòng | Dung lượng (MB, gồm index) | Ghi chú |
|---|---:|---:|---|
| CHECKIN (partition) | 1.000.000 | 212,0 | 01/01 → 17/12/2026, khoảng 85.000 dòng/tháng (partition 2–13), 277 lượt chưa check-out |
| CHECKIN_KhongPartition | 1.000.000 | 187,2 | bản sao, cùng index, trên `[PRIMARY]` |
| CHITIETBANHANG | 240.000 | 54,0 | dòng gói + dòng sản phẩm (CHECK XOR MaSP/MaGoi) |
| HOADON | 120.000 | 54,9 | 90% đã thanh toán, 5% chờ, 5% hủy |
| HOIVIEN | 100.000 | 30,8 | 40 seed + 99.960 sinh |
| DANGKYGOI | 80.000 | 19,8 | NgayHetHan = NgayBD + ThoiHan ngày; 24.268 đang hoạt động |
| LICHHENPT | 78.546 | 20,3 | 3 buổi/gói PT, **0 cặp trùng lịch** (RB27) |

Kiểm tra (`03_Validate_BenchData.sql`):
- Mọi bảng chính đều ≥ 70.000 dòng.
- Không có FK/CHECK nào bị *not trusted*.
- `DBCC CHECKCONSTRAINTS` không có vi phạm.
- Trigger đã bật lại.

---

## 3. Kết quả: có / không index

Logical reads lấy từ lần chạy ấm. Thời gian là trung vị client (5 lần ấm) và elapsed lạnh. Bảng đầy đủ: `results/Benchmark_Results/Benchmark_Summary.md`.

| ID | Truy vấn nghiệp vụ | Index được đo | Reads có → không | Ít hơn | Toán tử: có → không | Client ấm (ms) | Elapsed lạnh (ms) |
|---|---|---|---|---:|---|---|---|
| BM-01 | Lễ tân tra HV theo SĐT | UK_HOIVIEN_SoDT | 6 → 2.333 | 389× | Index Seek → Clustered Index Scan (100.000 dòng) | 0,46 → 6,98 | 1 → 13 |
| BM-02 | Quyền check-in `fn_KiemTraQuyenCheckIn` (RB32) | IX_DANGKYGOI_HV/Goi/TrangThai | 7 → 931 | 133× | Index Seek → Clustered Index Scan (80.000 dòng) | 0,43 → 5,26 | 1 → 11 |
| BM-03 | Lịch sử check-in của 1 HV | IX_CHECKIN_HV, IX_CHECKIN_UQ_MaHV_TGVao | 35 → 6.273 | 179× | Index Seek → Index Scan song song | 0,53 → 13,01 | 4 → 23 |
| BM-04 | HV chưa check-out tại CN001 | IX_CHECKIN_ChuaRa (filtered) | **6.273 → 560** | *ngược* | Index Scan → Index Seek | 11,02 → 4,26 | 12 → 30 |
| BM-05 | Lượt check-in/ngày của 1 CN trong tháng | IX_CHECKIN_CNVao | 48 → 397 | 8,3× | Index Seek → Index Scan (1 partition) | 1,90 → 7,65 | 3 → 9 |
| BM-06 | Doanh thu theo CN trong tháng | IX_HOADON_NgayLap, IX_HOADON_TrangThai | 127 → 3.043 | 24× | Index Seek → Clustered Index Scan | 3,71 → 11,24 | 7 → 24 |
| BM-07 | Lịch sử hóa đơn của 1 HV | IX_HOADON_HV | 3 → 3.043 | 1.014× | Index Seek → Clustered Index Scan | 0,57 → 8,16 | 0 → 21 |
| BM-08 | Chi tiết hóa đơn của 1 HV (join) | IX_CTBH_HD | 6 → 1.805 | 301× | Index Seek → Clustered Index Scan (240.000 dòng) | 0,40 → 25,78 | 1 → 32 |
| BM-09 | Lịch dạy 1 tuần của PT (RB27) | IX_LICHHENPT_PT (filtered) | 4 → 593 | 148× | Index Seek → Index Scan | 0,49 → 4,15 | 0 → 5 |
| BM-10 | Top 10 sản phẩm trong tháng (join 3 bảng) | IX_HOADON_NgayLap/TrangThai, IX_CTBH_HD/SP | 1.182 → 2.916 | 2,5× | Seek + Adaptive Join (NL) → Hash Join + Scan | **78,9 → 39,9** | 86 → 52 |
| BM-11 | Như BM-04, **index đề xuất** | ChuaRa hiện tại → ChuaRa + `INCLUDE (TGRa)` | **6.112 → 3** | 2.037× | Index Scan song song → Index Seek | 10,43 → 0,38 | 15 → 0 |

**Nhận xét:**
- **BM-01…BM-09:** đây là các truy vấn tra cứu theo khóa (SĐT, MaHV, MaPT…). Khi có index thì chỉ đọc vài trang (Seek). Khi không có index thì phải quét toàn bảng, từ 80.000 đến 1.000.000 dòng. Bảng càng lớn thì chênh lệch càng tăng, vì Seek tốn O(log n) còn Scan tốn O(n).
- **BM-04 (lỗi thiết kế):** `IX_CHECKIN_ChuaRa` = `(MaCN, TGVao) INCLUDE (MaHV, CuaKiemSoat) WHERE TGRa IS NULL`.
  - Vì `TGRa` không nằm trong index, optimizer vẫn phải Key Lookup về bảng để kiểm tra `TGRa IS NULL`, nên không coi index là covering.
  - Kết quả là index này **không bao giờ được dùng** cho đúng truy vấn nó được tạo ra để phục vụ.
  - Tệ hơn, sự hiện diện của nó làm plan chuyển sang mức tối ưu FULL và chọn quét song song `IX_CHECKIN_CNVao` (6.273 reads). Khi disable nó, plan là TRIVIAL, seek `IX_CHECKIN_CNVao` chỉ 560 reads. Có thể xem `StatementOptmLevel` trong 2 file `.sqlplan`.
  - BM-11 chứng minh cách sửa: thêm `TGRa` vào `INCLUDE` thì chỉ còn **3 reads**.
- **BM-10:** khi có index, optimizer chọn Adaptive Join và chạy Nested Loops: seek `IX_CTBH_SP` cho 25 sản phẩm, đọc 160.000 dòng. Reads ít hơn nhưng CPU nhiều hơn so với Hash Join quét toàn bảng. Với báo cáo tổng hợp đọc khoảng 10% dữ liệu, index không giúp nhanh hơn. Đây là kết quả trung thực, không phải lỗi.

---

## 4. Kết quả: có / không partition (CHECKIN)

| ID | Truy vấn | Reads partition → không | Partition đã đọc | Client ấm (ms) | Giải thích |
|---|---|---|---|---|---|
| BP-01 | Tổng lượt + phút tập TB tháng 11 | 397 → 644 | **1/14** [12] | 19,4 → 17,6 | Có partition: quét `IX_CHECKIN_HV` (hẹp) **chỉ của partition tháng 11**. Không partition: index phụ không chia theo tháng nên phải range-seek clustered (hàng rộng hơn). |
| BP-02 | Lượt check-in theo CN tháng 11 | 397 → 644 | 1/14 [12] | 18,1 → 16,6 | Như BP-01. |
| BP-03 | Top 10 HV quý 4 | 1.986 → 1.748 | 3/14 [11–13] (static) | 23,9 → 21,0 | Elimination đúng 3 tháng, nhưng range-seek clustered của bảng thường cũng chỉ đọc 3 tháng, nên tương đương. |
| BP-04 | Lịch sử 1 HV, **không** lọc thời gian | 35 → 3 | 14/14 | 0,45 → 0,38 | **Chi phí của partition:** index aligned bị chia 14 phần, nên phải seek 14 lần. |
| BP-05 | Lịch sử 1 HV trong tháng 11 | 5 → 3 | 2/14 [12–13] | 0,40 → 0,28 | Có elimination nhưng truy vấn vốn đã rất nhỏ. |
| BP-06 | Lọc `YEAR(TGVao)=2026 AND MONTH(TGVao)=11` | 4.643 → 4.676 | **14/14** | 44,1 → 28,4 | Điều kiện **không sargable** (hàm bọc cột) làm **mất partition elimination**, kết quả giống hệt BP-01 nhưng đọc gấp 12 lần. Phải viết `TGVao >= '2026-11-01' AND TGVao < '2026-12-01'`. |

### 4.1 Bảo trì (`07_Benchmark_Maintenance.sql`)

| Mã | Thao tác | Bảng | Số dòng | Thời gian (ms) | Log (KB) |
|---|---|---|---:|---:|---:|
| M-01 | `REBUILD` `IX_CHECKIN_CNVao` chỉ tháng 11 (`PARTITION = 12`) | CHECKIN | 85.470 | **33** | — |
| M-01 | `REBUILD` `IX_CHECKIN_CNVao` toàn bảng (không partition thì không rebuild riêng 1 tháng được) | CHECKIN_KhongPartition | 1.000.000 | 149 | — |
| M-02 | Xóa tháng 01/2026 bằng `DELETE` | CHECKIN_KhongPartition | 88.320 | 1.021 | **52.913** |
| M-02 | `TRUNCATE TABLE CHECKIN WITH (PARTITIONS (2))` với **PK hiện tại** | CHECKIN | — | — | **Lỗi 3756**: *Index 'PK_CHECKIN' is not partitioned, but table 'CHECKIN' uses partition function…* |
| M-02 | (1 lần) Tạo lại `PK_CHECKIN` aligned `(MaCheckIn, TGVao)` trên `PS_CheckIn_ByMonth` | CHECKIN | 1.000.000 | 466 | — |
| M-02 | Xóa tháng 01/2026 bằng `TRUNCATE … WITH (PARTITIONS (2))` | CHECKIN | 88.320 | **0** | **63** |

**Nhận xét:**
- Partition không làm truy vấn nhanh hơn đáng kể, vì clustered index trên `TGVao` đã gom dữ liệu theo thời gian rồi.
- Giá trị thật của partition nằm ở **vận hành**:
  - Xóa hoặc lưu trữ dữ liệu tháng cũ chỉ là thao tác metadata, nhanh hơn hàng nghìn lần và log nhỏ hơn khoảng 840 lần.
  - Bảo trì index có thể làm theo từng tháng.
- Nhưng với thiết kế hiện tại (`PK_CHECKIN` không aligned), lợi ích này **không dùng được** (lỗi 3756). Xem đề xuất ở mục 6.

---

## 5. Đo lại 2 số bất thường trong `results/Benchmark/Benchmark_Raw.txt`

| Truy vấn cũ | Lần đo cũ (schema perf, 300k dòng) | Đo lại (bảng thật, 1.000.000 dòng) | Wait lớn nhất khi đo lại |
|---|---|---|---|
| Q4 "Check-in by branch" (12 dòng kết quả) | CPU 47 ms, **elapsed 34.872 ms** | CPU 63 ms, elapsed 15 ms (lạnh 20 ms) | HTBUILD_AGG (chờ nội bộ của plan song song) |
| Q10 "Multi-table join" | CPU 157 ms, **elapsed 91.564 ms** | CPU 205 ms, elapsed 31 ms (lạnh 40 ms) | SESSION_WAIT_STATS_CHILDREN (luồng song song) |

**Kết luận:**
- Khi đo lại, elapsed ≤ CPU (plan song song), không thấy wait bất thường (không có lock, không có `ASYNC_NETWORK_IO`).
- Lần đo cũ có CPU vài chục ms nhưng elapsed vài chục giây, nghĩa là truy vấn khi đó phải **chờ** bên ngoài: chờ khóa, chờ I/O do phiên khác đang sinh dữ liệu, hoặc chờ client đọc kết quả. Lần chạy đó không ghi wait stats nên không xác định được chính xác.
- Hai số đó **không phản ánh hiệu năng truy vấn** và không được dùng trong báo cáo. Runner mới ghi wait lớn nhất cho từng truy vấn để tránh nhầm lẫn kiểu này.

---

## 6. Đề xuất cho thiết kế vật lý (chờ nhóm duyệt; chưa sửa script deploy)

1. **`IX_CHECKIN_ChuaRa`: thêm `TGRa` vào `INCLUDE`.**
   ```sql
   CREATE NONCLUSTERED INDEX IX_CHECKIN_ChuaRa ON dbo.CHECKIN (MaCN, TGVao)
       INCLUDE (MaHV, CuaKiemSoat, TGRa) WHERE TGRa IS NULL
       WITH (DROP_EXISTING = ON);
   ```
   Hiệu quả: 6.112 → 3 reads (BM-11). Phải sửa cả khối kiểm tra cấu trúc trong `sql/03_Indexes_Partitions/04_Indexes.sql` (THROW 50034).
2. **`PK_CHECKIN` aligned với partition:** `PRIMARY KEY NONCLUSTERED (MaCheckIn, TGVao) ON PS_CheckIn_ByMonth(TGVao)`.
   - Lợi: bật được `TRUNCATE`/`SWITCH` partition để lưu trữ dữ liệu cũ (M-02).
   - Đánh đổi: tính duy nhất của `MaCheckIn` không còn được PK bảo đảm riêng. `MaCheckIn` là IDENTITY nên trên thực tế vẫn duy nhất.
   - Không có FK nào tham chiếu tới CHECKIN.
3. Quy ước viết truy vấn trên CHECKIN: **luôn lọc theo khoảng `TGVao >= … AND TGVao < …`**, không bọc hàm quanh `TGVao` (BP-06). Nếu có thể, luôn kèm điều kiện thời gian để có partition elimination (BP-04 so với BP-05).

---

## 7. Ảnh cần chụp trong SSMS (cho báo cáo cuối)

Kết nối `localhost` và chọn DB `FitLifeHub_Benchmark` (đã có sẵn dữ liệu). Có 2 cách:
- **Nhanh:** File → Open → mở file `.sqlplan` trong `results/Execution_Plans/`. SSMS hiển thị Actual Plan đúng như lúc đo.
- **Chạy trực tiếp:** mở `sql/07_Benchmarks/04_…` hoặc `05_…`, bấm Ctrl+M (Include Actual Execution Plan), bôi đen từng batch rồi F5. Tab *Messages* có STATISTICS IO/TIME.

| Ảnh (lưu vào `results/Screenshots/`) | Nội dung cần thấy |
|---|---|
| `BM-01_CO_INDEX.png` / `BM-01_KHONG_INDEX.png` | Index Seek `UK_HOIVIEN_SoDT` so với Clustered Index Scan; tab Messages: logical reads 6 so với 2.333 |
| `BM-02_CO_INDEX.png` / `BM-02_KHONG_INDEX.png` | `fn_KiemTraQuyenCheckIn`: Seek `IX_DANGKYGOI_HV` so với Scan `PK_DANGKYGOI` |
| `BM-07_*.png` hoặc `BM-08_*.png` | Seek so với Scan trên HOADON / CHITIETBANHANG |
| `BM-11_HIEN_TAI.png` / `BM-11_DE_XUAT.png` | Index Scan song song `IX_CHECKIN_CNVao` (6.112 reads) so với Index Seek `IX_CHECKIN_ChuaRa_DeXuat` (3 reads) |
| `BP-01_PARTITION.png` | Chọn toán tử Index Scan, bấm F4: **Actual Partition Count = 1**, Actual Partitions Accessed = 12 |
| `BP-01_KHONG_PARTITION.png` | Clustered Index Seek trên `CHECKIN_KhongPartition`, không có thuộc tính partition |
| `BP-06_PARTITION.png` | YEAR()/MONTH(): **Actual Partition Count = 14** (mất elimination) |
| `M-02_Maintenance.png` | Kết quả `07_Benchmark_Maintenance.sql`: DELETE 1.021 ms / 52.913 KB so với TRUNCATE partition 0 ms / 63 KB, và dòng lỗi 3756 |
| `Validate_Data.png` | Kết quả `03_Validate_BenchData.sql`: số dòng ≥ 70k, phân bố 14 partition |

> Chạy `07_Benchmark_Maintenance.sql` sẽ xóa tháng 01 và đổi PK trong DB benchmark. Chụp các ảnh khác trước, hoặc chạy lại `02_Generate_BenchData.sql` sau khi chụp. Sau 07 thì PK đã aligned; muốn trả về như cũ thì chạy lại `01`.

---

## 8. Chạy lại

```powershell
cd sql\07_Benchmarks
# Trọn bộ: tạo DB benchmark + sinh dữ liệu + kiểm tra + đo 04/05/06 + bảo trì 07 (khoảng 1–2 phút)
powershell -ExecutionPolicy Bypass -File Run_Benchmark.ps1 -Setup -Maintenance
# Xóa DB benchmark khi xong
sqlcmd -S localhost -E -C -I -b -f 65001 -i 99_Drop_BenchDB.sql
```

| File | Vai trò |
|---|---|
| `sql/07_Benchmarks/01_Create_BenchDB.sql` | Clone FitLifeHub thành FitLifeHub_Benchmark |
| `sql/07_Benchmarks/02_Generate_BenchData.sql` | Sinh dữ liệu (khoảng 40 giây) + bảng `CHECKIN_KhongPartition` |
| `sql/07_Benchmarks/03_Validate_BenchData.sql` | Kiểm tra số dòng, partition, constraint, trùng lịch PT |
| `sql/07_Benchmarks/04_Benchmark_Index.sql` | BM-01 → BM-11 (có/không index) |
| `sql/07_Benchmarks/05_Benchmark_Partition.sql` | BP-01 → BP-06 (có/không partition) |
| `sql/07_Benchmarks/06_Recheck_Anomaly.sql` | Đo lại 2 số bất thường |
| `sql/07_Benchmarks/07_Benchmark_Maintenance.sql` | M-01, M-02 (bảo trì partition) |
| `sql/07_Benchmarks/99_Drop_BenchDB.sql` | Xóa DB benchmark |
| `sql/07_Benchmarks/Run_Benchmark.ps1` | Chạy, đo, xuất CSV/MD/.sqlplan |
| `sql/07_Benchmarks/legacy_perf_schema/` | Bộ script cũ (schema `perf`), giữ để đối chiếu với `docs/` |
| `results/Benchmark_Results/Benchmark_Results.csv`, `Benchmark_Summary.md`, `Benchmark_Maintenance.txt`, `Benchmark_Run_*.txt` | Số liệu và log lần đo 18/12/2026 |
| `results/Execution_Plans/*.sqlplan` | 36 Actual Execution Plan |
| `results/Benchmark/*.txt` | Kết quả lần chạy cũ trên schema `perf` (chỉ để đối chiếu mục 5) |
