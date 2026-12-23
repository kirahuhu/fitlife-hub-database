# Báo cáo Benchmark — FitLife Hub (mức vật lý)

> Ngày đo: 18/12/2026 (thiết kế ban đầu), **đo lại 23/12/2026** sau khi nhóm duyệt sửa thiết kế (quyết định D3) · Người thực hiện: Đăng · DB đo: `FitLifeHub_Benchmark` (clone của `FitLifeHub`)
> Số liệu thô: `results/Benchmark_Results/`, plan: `results/Execution_Plans/`. Số trong báo cáo này là của lần đo 23/12; số của lần 18/12 chỉ nhắc lại khi cần so sánh trước/sau.

---

## 1. Tóm tắt

| # | Kết luận | Bằng chứng |
|---|---|---|
| 1 | **Index đúng thiết kế giảm logical reads từ 8 đến hơn 1.000 lần** ở 9/10 truy vấn nghiệp vụ (tra cứu HV, quyền check-in RB32, lịch sử check-in, HV đang trong phòng tập, hóa đơn, lịch PT…). Plan chuyển từ *Scan* sang *Seek*. | BM-01 → BM-09 |
| 2 | **Lỗi thiết kế đã sửa (D3):** filtered index `IX_CHECKIN_ChuaRa` trước đây **không được optimizer dùng** vì thiếu cột lọc `TGRa` (truy vấn "ai đang ở trong phòng tập" đọc 6.112 trang). Đã thêm `TGRa` vào `INCLUDE`: còn **3 trang** (ít hơn khoảng 2.000 lần). | BM-04, BM-11 |
| 3 | Với báo cáo tổng hợp (top sản phẩm tháng), index giảm reads 2,5 lần nhưng **chậm hơn** (78 ms so với 38 ms) vì plan chuyển sang Nested Loops. Index không phải lúc nào cũng nhanh hơn. | BM-10 |
| 4 | **Partition CHECKIN theo tháng**: truy vấn có lọc theo tháng chỉ đọc 1/14 partition (*partition elimination*), reads ít hơn 1,6 lần. Truy vấn **không** lọc thời gian thì tốn hơn (phải seek vào cả 14 partition). Thời gian chạy gần như nhau vì đã có clustered index trên `TGVao`. | BP-01 → BP-06 |
| 5 | **Lợi ích lớn nhất của partition là bảo trì:** xóa dữ liệu 1 tháng (88.320 dòng) bằng `TRUNCATE … WITH (PARTITIONS)` mất **0 ms và 63 KB log**, còn `DELETE` mất **1.052 ms và 52.913 KB log**. Rebuild index 1 tháng mất 42 ms, rebuild cả bảng mất 161 ms. | M-01, M-02 |
| 6 | **Lỗi thiết kế đã sửa (D3):** `PK_CHECKIN` trước đây là NONCLUSTERED trên `[PRIMARY]` (**không aligned**) nên `TRUNCATE`/`SWITCH` partition bị **lỗi 3756**. Nay PK là `(MaCheckIn, TGVao)` trên `PS_CheckIn_ByMonth`: mọi index của CHECKIN đều aligned, lợi ích ở mục 5 dùng được trên thiết kế thật. | M-02 |
| 7 | **Tác dụng phụ khi sửa mục 2:** index ChuaRa dùng được thì optimizer **có lúc chọn nó** cho truy vấn "lượt chưa ra của 1 hội viên" trong `sp_CheckIn`/`sp_CheckOut`. Index này xếp theo chi nhánh, nên phải đọc cả lượt đang mở của hội viên khác và **chờ khóa**. Load test có lần chỉ còn 4.084 lệnh/s. Đã chỉ định `IX_CHECKIN_HV` cho 2 truy vấn đó: 7.943–8.961 lệnh/s, ngang thiết kế cũ (7.140–8.551). | Mục 4.2 |
| 8 | Hai số bất thường cũ (34.872 ms và 91.564 ms) **không tái hiện được**: đo lại cùng truy vấn trên dữ liệu lớn hơn chỉ mất 16–32 ms. CPU nhỏ mà elapsed lớn nghĩa là thời gian khi đó bị tốn vào việc **chờ**, không phải do truy vấn. Không dùng 2 số cũ. | AN-01, AN-02 |

---

## 2. Phương pháp

### 2.1 Vì sao dùng DB clone, không dùng schema `perf` cũ
Bộ script cũ (`legacy_perf_schema/`) chạy trên bảng giả `perf.*`. Các bảng này không có index của thiết kế, và `perf.CHECKIN` "không partition" lại khác cả index lẫn partition so với bản partition. Vì vậy bộ cũ không đo được "có/không index" của thiết kế thật. Bộ mới làm theo phương án "Tạo DB benchmark riêng" trong `docs/Performance_Benchmark_Plan.md` §3.1:

1. `01_Create_BenchDB.sql`: `BACKUP … COPY_ONLY` FitLifeHub rồi `RESTORE` thành `FitLifeHub_Benchmark`. DB mới có **đúng 16 bảng, toàn bộ index, partition, function và trigger** của thiết kế. DB chính không bị đụng tới.
2. `02_Generate_BenchData.sql`: sinh dữ liệu vào **bảng thật**, FK/CHECK vẫn bật. Trigger chỉ tắt trong lúc nạp hàng loạt, nạp xong bật lại. Sau đó `UPDATE STATISTICS … WITH FULLSCAN`.
3. "Không index" = `ALTER INDEX … DISABLE` **đúng index cần đo**; các index khác giữ nguyên. Đo xong thì `REBUILD`.
4. "Không partition" = bảng `CHECKIN_KhongPartition`: **cùng 1.000.000 dòng, cùng 6 index**, đặt trên `[PRIMARY]`. Khác biệt duy nhất so với `CHECKIN` là partition.
5. "Thiết kế cũ" (BM-11, M-02) = tạo tạm đúng index cũ trên DB benchmark, đo xong xóa ngay.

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

### 2.4 Dữ liệu benchmark (lần đo 23/12/2026; cùng số dòng và phân bố với lần 18/12)

| Bảng | Số dòng | Dung lượng (MB, gồm index) | Ghi chú |
|---|---:|---:|---|
| CHECKIN (partition) | 1.000.000 | 212,1 | 01/01 → 17/12/2026, khoảng 85.000 dòng/tháng (partition 2–13), 277 lượt chưa check-out |
| CHECKIN_KhongPartition | 1.000.000 | 187,2 | bản sao, cùng index, trên `[PRIMARY]` |
| CHITIETBANHANG | 240.000 | 54,0 | dòng gói + dòng sản phẩm (CHECK XOR MaSP/MaGoi) |
| HOADON | 120.000 | 56,2 | 90% đã thanh toán, 5% chờ, 5% hủy |
| HOIVIEN | 100.000 | 30,8 | 40 seed + 99.960 sinh; HangTV khớp ngưỡng RB06 đã chốt |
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
| BM-01 | Lễ tân tra HV theo SĐT | UK_HOIVIEN_SoDT | 6 → 2.333 | 389× | Index Seek → Clustered Index Scan (100.000 dòng) | 0,28 → 7,33 | 1 → 11 |
| BM-02 | Quyền check-in `fn_KiemTraQuyenCheckIn` (RB32) | IX_DANGKYGOI_HV/Goi/TrangThai | 7 → 931 | 133× | Index Seek → Clustered Index Scan (80.000 dòng) | 0,33 → 5,31 | 1 → 7 |
| BM-03 | Lịch sử check-in của 1 HV | IX_CHECKIN_HV, IX_CHECKIN_UQ_MaHV_TGVao | 35 → 6.273 | 179× | Index Seek → Index Scan song song | 0,40 → 13,40 | 7 → 22 |
| BM-04 | HV chưa check-out tại CN001 | IX_CHECKIN_ChuaRa (filtered) | 3 → 560 | 187× | Index Seek `IX_CHECKIN_ChuaRa` → Index Seek `IX_CHECKIN_CNVao` (83.340 dòng) | 0,19 → 4,20 | 0 → 23 |
| BM-05 | Lượt check-in/ngày của 1 CN trong tháng | IX_CHECKIN_CNVao | 48 → 397 | 8,3× | Index Seek → Index Scan (1 partition) | 2,45 → 8,02 | 4 → 9 |
| BM-06 | Doanh thu theo CN trong tháng | IX_HOADON_NgayLap, IX_HOADON_TrangThai | 125 → 3.157 | 25× | Index Seek → Clustered Index Scan | 3,73 → 11,66 | 7 → 23 |
| BM-07 | Lịch sử hóa đơn của 1 HV | IX_HOADON_HV | 3 → 3.157 | 1.052× | Index Seek → Clustered Index Scan | 0,36 → 8,88 | 1 → 19 |
| BM-08 | Chi tiết hóa đơn của 1 HV (join) | IX_CTBH_HD | 6 → 1.805 | 301× | Index Seek → Clustered Index Scan (240.000 dòng) | 0,34 → 25,31 | 1 → 36 |
| BM-09 | Lịch dạy 1 tuần của PT (RB27) | IX_LICHHENPT_PT (filtered) | 4 → 593 | 148× | Index Seek → Index Scan | 0,26 → 4,44 | 0 → 5 |
| BM-10 | Top 10 sản phẩm trong tháng (join 3 bảng) | IX_HOADON_NgayLap/TrangThai, IX_CTBH_HD/SP | 1.182 → 2.916 | 2,5× | Seek + Adaptive Join (NL) → Hash Join + Scan | **78,3 → 38,1** | 88 → 52 |
| BM-11 | Như BM-04: index **hiện tại** so với **thiết kế cũ** | ChuaRa + `INCLUDE (TGRa)` → ChuaRa thiếu `TGRa` | **3 → 6.112** | 2.037× | Index Seek → Index Scan song song `IX_CHECKIN_CNVao` | 0,19 → 10,84 | 0 → 14 |

**Nhận xét:**
- **BM-01…BM-09:** đây là các truy vấn tra cứu theo khóa (SĐT, MaHV, MaPT, chi nhánh…). Khi có index thì chỉ đọc vài trang (Seek). Khi không có index thì phải quét toàn bảng, từ 80.000 đến 1.000.000 dòng. Bảng càng lớn thì chênh lệch càng tăng, vì Seek tốn O(log n) còn Scan tốn O(n).
- **BM-04 và BM-11 (trước/sau khi sửa):**
  - Thiết kế cũ: `IX_CHECKIN_ChuaRa` = `(MaCN, TGVao) INCLUDE (MaHV, CuaKiemSoat) WHERE TGRa IS NULL`. Vì `TGRa` không nằm trong index, optimizer vẫn phải Key Lookup về bảng để kiểm tra `TGRa IS NULL`, nên không coi index là covering và **không bao giờ dùng** nó cho đúng truy vấn nó được tạo ra để phục vụ.
  - Tệ hơn, sự hiện diện của index cũ làm plan chuyển sang mức tối ưu FULL và chọn quét song song `IX_CHECKIN_CNVao` (6.112 reads). Lần đo 18/12, BM-04 vì vậy cho kết quả *ngược*: có index 6.273 reads, tắt index chỉ 560 reads.
  - Thiết kế hiện tại thêm `TGRa` vào `INCLUDE`: plan TRIVIAL, Index Seek `IX_CHECKIN_ChuaRa` chỉ 3 reads, đọc đúng 22 dòng cần trả về. Có thể xem `StatementOptmLevel` trong các file `BM-04_*.sqlplan`, `BM-11_*.sqlplan`.
- **BM-10:** khi có index, optimizer chọn Adaptive Join và chạy Nested Loops: seek `IX_CTBH_SP` cho 25 sản phẩm, đọc khoảng 170.000 dòng. Reads ít hơn nhưng CPU nhiều hơn so với Hash Join quét toàn bảng. Với báo cáo tổng hợp đọc khoảng 10% dữ liệu, index không giúp nhanh hơn. Đây là kết quả trung thực, không phải lỗi.

---

## 4. Kết quả: có / không partition (CHECKIN)

| ID | Truy vấn | Reads partition → không | Partition đã đọc | Client ấm (ms) | Giải thích |
|---|---|---|---|---|---|
| BP-01 | Tổng lượt + phút tập TB tháng 11 | 397 → 644 | **1/14** [12] | 19,8 → 17,2 | Có partition: quét `IX_CHECKIN_HV` (hẹp) **chỉ của partition tháng 11**. Không partition: index phụ không chia theo tháng nên phải range-seek clustered (hàng rộng hơn). |
| BP-02 | Lượt check-in theo CN tháng 11 | 397 → 644 | 1/14 [12] | 18,0 → 16,6 | Như BP-01. |
| BP-03 | Top 10 HV quý 4 | 1.986 → 1.746 | 3/14 [11–13] (static) | 21,8 → 20,8 | Elimination đúng 3 tháng, nhưng range-seek clustered của bảng thường cũng chỉ đọc 3 tháng, nên tương đương. |
| BP-04 | Lịch sử 1 HV, **không** lọc thời gian | 35 → 3 | 14/14 | 0,26 → 0,17 | **Chi phí của partition:** index aligned bị chia 14 phần, nên phải seek 14 lần. |
| BP-05 | Lịch sử 1 HV trong tháng 11 | 5 → 3 | 2/14 [12–13] | 0,33 → 0,28 | Có elimination nhưng truy vấn vốn đã rất nhỏ. |
| BP-06 | Lọc `YEAR(TGVao)=2026 AND MONTH(TGVao)=11` | 4.643 → 4.675 | **14/14** | 46,1 → 28,4 | Điều kiện **không sargable** (hàm bọc cột) làm **mất partition elimination**, kết quả giống hệt BP-01 nhưng đọc gấp 12 lần. Phải viết `TGVao >= '2026-11-01' AND TGVao < '2026-12-01'`. |

### 4.1 Bảo trì (`07_Benchmark_Maintenance.sql`)

| Mã | Thao tác | Bảng | Số dòng | Thời gian (ms) | Log (KB) |
|---|---|---|---:|---:|---:|
| M-01 | `REBUILD` `IX_CHECKIN_CNVao` chỉ tháng 11 (`PARTITION = 12`) | CHECKIN | 85.470 | **42** | — |
| M-01 | `REBUILD` `IX_CHECKIN_CNVao` toàn bảng (không partition thì không rebuild riêng 1 tháng được) | CHECKIN_KhongPartition | 1.000.000 | 161 | — |
| M-02 | Xóa tháng 01/2026 bằng `DELETE` | CHECKIN_KhongPartition | 88.320 | 1.052 | **52.913** |
| M-02 | Số index của CHECKIN **không** aligned (thiết kế hiện tại) | CHECKIN | 0 | — | — |
| M-02 | Thêm tạm 1 index không aligned giống PK cũ (`MaCheckIn` trên `[PRIMARY]`) rồi `TRUNCATE … WITH (PARTITIONS (2))` | CHECKIN | — | — | **Lỗi 3756**: *Index 'IX_CHECKIN_KhongAligned' is not partitioned, but table 'CHECKIN' uses partition function…* |
| M-02 | Xóa index tạm, `TRUNCATE TABLE CHECKIN WITH (PARTITIONS (2))` | CHECKIN | 88.320 | **0** | **63** |

**Nhận xét:**
- Partition không làm truy vấn nhanh hơn đáng kể, vì clustered index trên `TGVao` đã gom dữ liệu theo thời gian rồi.
- Giá trị thật của partition nằm ở **vận hành**:
  - Xóa hoặc lưu trữ dữ liệu tháng cũ chỉ là thao tác metadata, nhanh hơn hàng nghìn lần và log nhỏ hơn khoảng 840 lần.
  - Bảo trì index có thể làm theo từng tháng.
- Điều kiện để dùng được: **mọi** index của bảng phải aligned. Chỉ một index không aligned (như PK cũ) là `TRUNCATE`/`SWITCH` partition bị từ chối (lỗi 3756). Lần đo 18/12 lỗi này xảy ra với chính `PK_CHECKIN` của thiết kế; nay đã sửa (mục 6).

### 4.2 Ảnh hưởng tới giao dịch check-in/check-out (load test)

Sửa `IX_CHECKIN_ChuaRa` (BM-11) có tác dụng phụ ở đường check-in/check-out, phát hiện khi chạy load test (`tests/Performance/Auto/Run_LoadTest.ps1`: 100 phiên, 10.000 lượt check-in + 10.000 lượt check-out, cùng 1 chi nhánh).

- Trong `sp_CheckIn` (kiểm tra RB33 "đã có lượt chưa ra") và `sp_CheckOut` (tìm lượt chưa ra mới nhất) có truy vấn `WHERE MaHV = @MaHV AND TGRa IS NULL`.
  - Index cũ không dùng được nên optimizer luôn đi `IX_CHECKIN_HV`, tức là chỉ đọc dòng của chính hội viên đó.
  - Index mới dùng được, nên tùy thống kê lúc biên dịch, optimizer có lúc chọn `IX_CHECKIN_ChuaRa`. Khóa của index này là `MaCN`, nên phải đọc mọi lượt đang mở của chi nhánh, kể cả dòng đang bị phiên khác khóa (READ COMMITTED). Kết quả là phải **chờ khóa**.
- Bằng chứng: trong plan cache, câu `SELECT TOP (1)` của `sp_CheckOut` đi qua ChuaRa có elapsed trung bình 9,07 ms nhưng CPU chỉ 0,13 ms, tức gần như toàn bộ thời gian là chờ.
- Cách sửa: 2 truy vấn này chỉ định `WITH (INDEX (IX_CHECKIN_HV))`.
  - Hội viên đã được tuần tự hóa bằng `sp_getapplock`, nên đọc riêng dòng của hội viên đó không đụng phiên khác.
  - BM-04 ("ai đang trong phòng tập") vẫn dùng ChuaRa như thiết kế.
  - `sp_CheckOut` cập nhật theo `(MaCheckIn, TGVao)`, nên chỉ seek đúng 1 partition của PK mới.

| Cấu hình (cùng máy, đo liên tiếp 23/12) | Thông lượng (lệnh/s) | Check-in Avg / P99 (ms) | Check-out Avg / P99 (ms) |
|---|---|---|---|
| Thiết kế cũ (PK không aligned, ChuaRa thiếu TGRa) | 8.493 · 8.551 · 7.140 | 4,9–6,1 / 31–42 | 15,4–18,5 / 50–61 |
| PK mới + ChuaRa cũ | — | 6,0–6,9 / 30–33 | 14,2–15,6 / 50 |
| PK mới + ChuaRa mới, **không** hint | **4.084** (lần chậm nhất) | 5,7–11,2 / 31–49 | 15,5–35,2 / 50–110 |
| PK mới + ChuaRa mới + hint (thiết kế hiện tại) | 7.943 · 8.435 · 8.529 · 8.382 · 8.961 | 10,1–12,3 / 34–49 | 10,4–11,8 / 28–34 |

- Bản hiện tại có thông lượng ngang thiết kế cũ và ổn định giữa các lần chạy. Thời gian dồn bớt từ check-out sang check-in vì hai thao tác cùng chờ ghi log khi commit.
- Mọi lần chạy đều đạt mục tiêu: 10.000/10.000 lượt, 0 deadlock, check-in Avg < 50 ms, P99 < 100 ms.
- Bài học: thêm hoặc sửa index có thể **đổi plan của truy vấn khác**. Phải chạy lại cả test tải, không chỉ benchmark của truy vấn mục tiêu.

---

### 4.3 Báo cáo tổng hợp – bài toán 3 (`08_Benchmark_BaoCao.sql`, đo 24/12/2026)

Mục tiêu: báo cáo không quét log gốc. Có 2 cơ chế:
- doanh thu dùng indexed view `vw_DoanhThu_CN_Ngay`;
- check-in theo khung giờ dùng bảng tổng hợp `TONGHOP_CHECKIN_GIO`, do job ban đêm ghi.

Mỗi phép đo chạy 2 lần, lấy lần 2. Log: `results/Benchmark_Results/Benchmark_BaoCao_20261224.txt`.

| ID | Báo cáo (tháng 11, 12 chi nhánh) | Nguồn | Logical reads | CPU / elapsed (ms) | Kiểm tra số liệu |
|---|---|---|---|---|---|
| BR-01 | Doanh thu theo chi nhánh | HOADON qua `IX_HOADON_NgayLap` | 130 | 0 / 3 | |
| BR-01 | Doanh thu theo chi nhánh | `sp_BaoCao_DoanhThu` → indexed view | **4** (view 2 + CHINHANH 2) | 0 / 5 | Tổng 23.785.810.000 = HOADON (**khớp**) |
| BR-02 | Check-in theo ngày × giờ (6.120 dòng kết quả) | `sp_BaoCao_CheckInKhungGio`, chưa tổng hợp → đọc CHECKIN | CHECKIN 543 + CHINHANH 2 | 157–172 / 51–74 | |
| BR-02 | Như trên | `sp_BaoCao_CheckInKhungGio`, đã tổng hợp → đọc TONGHOP_CHECKIN_GIO | **54** (TONGHOP 52 + CHINHANH 2), CHECKIN **0** | 0–16 / 27–32 | 85.470 lượt = CHECKIN (**khớp**) |
| BR-03 | Job tổng hợp 1 ngày | `sp_TongHop_CheckIn` × 30 ngày | — | 324 ms cho 30 ngày, **TB 10 ms/ngày** | 6.120 dòng tổng hợp |

**Nhận xét:**
- **Doanh thu:** reads giảm từ 130 xuống 4 (32×). Thời gian ở quy mô 120.000 hóa đơn gần như không đổi (3 so với 5 ms; SP có `OPTION (RECOMPILE)` nên tốn thêm thời gian biên dịch). Lợi ích sẽ tăng theo số hóa đơn, vì view chỉ có 1 dòng cho mỗi (chi nhánh, ngày): 1.404 dòng thay cho 120.000.
- **Check-in theo giờ:**
  - Đọc bảng tổng hợp không chạm vào CHECKIN (0 reads) và CPU giảm khoảng 10 lần.
  - Elapsed còn khoảng 30 ms chủ yếu là thời gian gửi 6.120 dòng kết quả về client.
  - Khi đọc trực tiếp, CHECKIN chỉ tốn 543 reads vì optimizer dùng `IX_CHECKIN_CNVao` (hẹp) và chỉ đọc partition tháng 11. Nhờ vậy, ngay cả với ngày chưa tổng hợp (hôm nay), báo cáo vẫn nhanh.
- **Chi phí đánh đổi:** job ban đêm mất khoảng 10 ms/ngày. Lệnh ghi CHECKIN không phải làm thêm việc gì, nên không ảnh hưởng tới yêu cầu < 50 ms của check-in.

## 5. Đo lại 2 số bất thường trong `results/Benchmark/Benchmark_Raw.txt`

| Truy vấn cũ | Lần đo cũ (schema perf, 300k dòng) | Đo lại (bảng thật, 1.000.000 dòng) | Wait lớn nhất khi đo lại |
|---|---|---|---|
| Q4 "Check-in by branch" (12 dòng kết quả) | CPU 47 ms, **elapsed 34.872 ms** | CPU 108 ms, elapsed 16 ms (lạnh 21 ms) | HTBUILD_AGG (chờ nội bộ của plan song song) |
| Q10 "Multi-table join" | CPU 157 ms, **elapsed 91.564 ms** | CPU 234 ms, elapsed 32 ms (lạnh 46 ms) | SESSION_WAIT_STATS_CHILDREN (luồng song song) |

**Kết luận:**
- Khi đo lại, elapsed ≤ CPU (plan song song), không thấy wait bất thường (không có lock, không có `ASYNC_NETWORK_IO`).
- Lần đo cũ có CPU vài chục ms nhưng elapsed vài chục giây, nghĩa là truy vấn khi đó phải **chờ** bên ngoài: chờ khóa, chờ I/O do phiên khác đang sinh dữ liệu, hoặc chờ client đọc kết quả. Lần chạy đó không ghi wait stats nên không xác định được chính xác.
- Hai số đó **không phản ánh hiệu năng truy vấn** và không được dùng trong báo cáo. Runner mới ghi wait lớn nhất cho từng truy vấn để tránh nhầm lẫn kiểu này.

---

## 6. Thay đổi thiết kế vật lý sau benchmark (nhóm duyệt D3 ngày 23/12/2026, đã sửa script deploy)

1. **`IX_CHECKIN_ChuaRa`: thêm `TGRa` vào `INCLUDE`** (`sql/03_Indexes_Partitions/04_Indexes.sql`, kể cả khối kiểm tra cấu trúc THROW 50034).
   ```sql
   CREATE NONCLUSTERED INDEX IX_CHECKIN_ChuaRa ON dbo.CHECKIN (MaCN, TGVao)
       INCLUDE (MaHV, CuaKiemSoat, TGRa) WHERE TGRa IS NULL;
   ```
   Hiệu quả: 6.112 → 3 reads (BM-11).
2. **`PK_CHECKIN` aligned với partition** (`sql/02_Constraints/03_Constraints.sql`):
   ```sql
   ALTER TABLE dbo.CHECKIN ADD CONSTRAINT PK_CHECKIN PRIMARY KEY NONCLUSTERED (MaCheckIn, TGVao)
       ON PS_CheckIn_ByMonth (TGVao);
   ```
   - Lợi: `TRUNCATE`/`SWITCH` partition dùng được để lưu trữ dữ liệu cũ (M-02).
   - Đánh đổi: tính duy nhất của riêng `MaCheckIn` không còn do PK bảo đảm. `MaCheckIn` là IDENTITY nên trên thực tế vẫn duy nhất.
   - Không có FK nào tham chiếu tới CHECKIN.
   - Load test: PK mới không làm chậm check-in/check-out (mục 4.2, dòng "PK mới + ChuaRa cũ").
3. **`sp_CheckIn`, `sp_CheckOut`**: tra lượt chưa ra theo hội viên qua `IX_CHECKIN_HV` (index hint); `sp_CheckOut` cập nhật theo `(MaCheckIn, TGVao)` (mục 4.2).
4. Quy ước viết truy vấn trên CHECKIN: **luôn lọc theo khoảng `TGVao >= … AND TGVao < …`**, không bọc hàm quanh `TGVao` (BP-06). Nếu có thể, luôn kèm điều kiện thời gian để có partition elimination (BP-04 so với BP-05).

Kiểm thử: `tests/Functional/Test_Partition_CheckIn.sql` kiểm mọi index aligned, PK đúng cấu trúc, ChuaRa có `TGRa`, `TRUNCATE … WITH (PARTITIONS)` chạy được và `sp_CheckOut` ghi đúng lượt. Chạy trên thiết kế cũ: FAIL 4/5 (có lỗi 3756); thiết kế hiện tại: PASS 5/5.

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
| `BM-11_HIEN_TAI.png` / `BM-11_THIET_KE_CU.png` | Index Seek `IX_CHECKIN_ChuaRa` (3 reads) so với Index Scan song song `IX_CHECKIN_CNVao` khi chỉ có index cũ thiếu `TGRa` (6.112 reads) |
| `BP-01_PARTITION.png` | Chọn toán tử Index Scan, bấm F4: **Actual Partition Count = 1**, Actual Partitions Accessed = 12 |
| `BP-01_KHONG_PARTITION.png` | Clustered Index Seek trên `CHECKIN_KhongPartition`, không có thuộc tính partition |
| `BP-06_PARTITION.png` | YEAR()/MONTH(): **Actual Partition Count = 14** (mất elimination) |
| `BR-01_VIEW.png`, `BR-02_TONG_HOP.png` | Tab Messages (STATISTICS IO): BR-01 chỉ đọc `vw_DoanhThu_CN_Ngay` (2) + `CHINHANH` (2), không đọc HOADON; BR-02 chỉ đọc `TONGHOP_CHECKIN_GIO` (52, thêm 2 để tìm ngày tổng hợp cuối) + `CHINHANH` (2), không đọc CHECKIN |
| `M-02_Maintenance.png` | Kết quả `07_Benchmark_Maintenance.sql`: DELETE so với TRUNCATE partition, dòng "0 index không aligned" và dòng lỗi 3756 của index tạm. Ảnh là lần chạy riêng trong SSMS ngày 24/12: DELETE 910 ms / 52.913 KB, TRUNCATE 1 ms / 72 KB (bảng ở mục 4.1 là lần đo 23/12: 1.052 ms / 52.913 KB và 0 ms / 63 KB) |
| `Validate_Data.png` | Kết quả `03_Validate_BenchData.sql`: số dòng ≥ 70k, phân bố 14 partition |

> Chạy `07_Benchmark_Maintenance.sql` sẽ xóa tháng 01 trong DB benchmark. Chụp các ảnh khác trước, hoặc chạy lại `02_Generate_BenchData.sql` sau khi chụp.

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
| `sql/07_Benchmarks/04_Benchmark_Index.sql` | BM-01 → BM-11 (có/không index; BM-11 so index hiện tại với thiết kế cũ) |
| `sql/07_Benchmarks/05_Benchmark_Partition.sql` | BP-01 → BP-06 (có/không partition) |
| `sql/07_Benchmarks/06_Recheck_Anomaly.sql` | Đo lại 2 số bất thường |
| `sql/07_Benchmarks/07_Benchmark_Maintenance.sql` | M-01, M-02 (bảo trì partition) |
| `sql/07_Benchmarks/99_Drop_BenchDB.sql` | Xóa DB benchmark |
| `sql/07_Benchmarks/Run_Benchmark.ps1` | Chạy, đo, xuất CSV/MD/.sqlplan |
| `sql/07_Benchmarks/legacy_perf_schema/` | Bộ script cũ (schema `perf`), giữ để đối chiếu với `docs/` |
| `results/Benchmark_Results/Benchmark_Results.csv`, `Benchmark_Summary.md`, `Benchmark_Maintenance.txt`, `Benchmark_Run_20261223_2103.txt` | Số liệu và log lần đo 23/12/2026 (thiết kế hiện tại) |
| `results/Benchmark_Results/Benchmark_Run_20261218_2321.txt` | Log lần đo 18/12/2026 (thiết kế ban đầu, trước D3) |
| `results/Execution_Plans/*.sqlplan` | 36 Actual Execution Plan (lần đo 23/12) |
| `results/Benchmark/*.txt` | Kết quả lần chạy cũ trên schema `perf` (chỉ để đối chiếu mục 5) |
