# Phân tích giao tác và lựa chọn chỉ mục — FitLife Hub

Theo Chương 7 (Physical Design), bước 1.2 *Design indexes*: phân tích giao tác bằng
ma trận tham chiếu truy vấn/quan hệ, bản đồ sử dụng giao tác và mẫu phân tích truy vấn;
sau đó chọn chỉ mục theo 8 gợi ý của chương.

Nguồn số liệu:

| Loại | Nguồn |
|---|---|
| Tần suất | `docs/ThietKeMucQuanNiem.md`, phần II (bảng chức năng của Quy trình 1–10) |
| Khối lượng (KL), (min, TB, max) | Đo trực tiếp trên DB `FitLifeHub_Benchmark` (sinh bởi `sql/07_Benchmarks/02_Generate_BenchData.sql`) |
| Logical reads, thời gian | `results/Benchmark_Results/Benchmark_Results.csv`, `reports/Physical_Design/Physical_Design_Benchmark_Report.md` |
| Câu SQL | Mã nguồn trong `sql/04_Procedures_Functions_Triggers/` |

Dữ liệu benchmark là dữ liệu sinh đều (mỗi hội viên đúng 10 lượt check-in, mỗi chi nhánh
10.000 hóa đơn), nên các giá trị (min, TB, max) ở mục 2 hẹp hơn thực tế. Chúng dùng để ước
lượng số lần truy xuất, không phải để mô tả hành vi khách hàng.

---

## 1. Bốn yêu cầu truy xuất thường xuyên

| # | Loại | Yêu cầu | Đối tượng CSDL | Tần suất (tài liệu nghiệp vụ) | RB |
|---|---|---|---|---|---|
| T1 | Tìm kiếm | Kiểm tra quyền vào cổng của hội viên tại một chi nhánh | `fn_KiemTraQuyenCheckIn(@MaHV, @MaCN, @ThoiDiem)` | ~10.000 lượt/ngày, tăng mạnh 17h–20h; yêu cầu < 50 ms | RB32 |
| T2 | Tìm kiếm | Doanh thu theo chi nhánh trong một tháng | `sp_BaoCao_DoanhThu` (đọc indexed view `vw_DoanhThu_CN_Ngay`) | 5–30 lần/ngày | RB04, Q10 |
| T3 | Cập nhật | Ghi nhận check-in | `sp_CheckIn` | ~10.000 lượt/ngày | RB32, RB33 |
| T4 | Cập nhật | Thanh toán hóa đơn: kích hoạt gói, trừ kho, cộng điểm, xét hạng | `sp_ThanhToanHoaDon` | 100–500 lần/ngày | RB05, RB06, RB14, RB15, RB18, RB19, RB23, RB24 |

Quy đổi ra lần/giờ (giả định của nhóm, ghi rõ để người chấm kiểm tra được):

- Chi nhánh mở khoảng 16 giờ/ngày (dữ liệu benchmark: 05:00–21:00).
- Giờ cao điểm 17h–20h (3 giờ) chiếm 40% lượt check-in trong ngày.

| # | Trung bình/giờ | Cao điểm/giờ |
|---|---|---|
| T1, T3 | 10.000 / 16 ≈ **625** | 10.000 × 40% / 3 ≈ **1.333** |
| T2 | 30 / 16 ≈ **2** | ≈ 5 (đầu tháng, khi chốt số) |
| T4 | 500 / 16 ≈ **31** | ≈ 60 (giả định gấp đôi trung bình) |

---

## 2. Ma trận tham chiếu truy vấn/quan hệ

### 2.1. Bốn giao tác chính (bao gồm thao tác do trigger thực hiện)

I = Insert, R = Read, U = Update, D = Delete.

| Quan hệ | T1 | T2 | T3 | T4 |
|---|---|---|---|---|
| HOIVIEN | | | | R U |
| DANGKYGOI | R | | R | R I |
| GOIDICHVU | R | | R | R |
| GOIPT | | | | R |
| CHINHANH_TIENICH | R | | R | |
| CHINHANH | | R | | |
| CHECKIN | | | R I | |
| HOADON | | R ¹ | | R U |
| CHITIETBANHANG | | | | R |
| TONKHO | | | | R U ² |
| HangTV_Threshold | | | | R |

¹ T2 đọc indexed view `vw_DoanhThu_CN_Ngay`. View được SQL Server cập nhật cùng lúc với
thao tác ghi HOADON (trong T4), nên T4 cũng ghi vào view.

² Trigger `trg_TONKHO_CanhBaoTonThap` (RB16) đọc và có thể cập nhật lại cờ
`DaCanhBaoTonThap` trên cùng dòng TONKHO.

Nhận xét:

- **DANGKYGOI và GOIDICHVU** được 3/4 giao tác đọc. DANGKYGOI là quan hệ cần chỉ mục tốt
  nhất cho tra cứu theo `MaHV`.
- **CHECKIN** chỉ do T3 ghi, nhưng T3 có tần suất cao nhất (≈1.333 lần/giờ cao điểm) và
  bảng lớn nhất (1.000.000 dòng). Mỗi chỉ mục thêm trên CHECKIN làm chậm T3 (gợi ý 8).
- **HOADON** vừa được T2 đọc vừa được T4 ghi. Tần suất ghi thấp (≈31 lần/giờ), nên có thể
  duy trì thêm chỉ mục và indexed view.

### 2.2. Mở rộng cho 10 quy trình nghiệp vụ (Q1–Q10)

| Quan hệ | Q1 Chi nhánh | Q2 Nhân sự | Q3 Hội viên | Q4 Danh mục | Q5 Lập HĐ | Q6 Thanh toán | Q7 PT | Q8 Check-in | Q9 Kho | Q10 Báo cáo |
|---|---|---|---|---|---|---|---|---|---|---|
| CHINHANH | I R U | R | | | R | | R | | R | R |
| CHINHANH_TIENICH | I R U | | | | | | | R | | |
| NHANVIEN | | I R U | | | R | | R | | | |
| HLV | | I R U | | | | | R | | | |
| QUANLYCN | | I R U D | | | | | | | | |
| CONGTAC | | I R U | | | | | R | | | |
| HOIVIEN | | | I R U | | R | R U | R | | | R |
| GOIDICHVU | | | | I R U | R | R | R | R | | |
| GOIPT | | | | I R U | | R | | | | |
| SANPHAM | | | | I R U | R | | | | R | R |
| TONKHO | I | | | I | R | R U | | | R U | R |
| HOADON | | | | | I | R U | | | | R |
| CHITIETBANHANG | | | | | I | R | | | | R |
| DANGKYGOI | | | | | | R I | R U | R | | R |
| LICHHENPT | | | | | | | I R U | | | R |
| CHECKIN | | | | | | | | I R U | | R |

Các quy trình không có D (trừ QUANLYCN khi đổi quản lý): theo RB12, RB20, RB35, RB37 dữ liệu
nghiệp vụ không bị xóa mà chuyển trạng thái hoặc đóng ngày kết thúc.

---

## 3. Bản đồ sử dụng giao tác

### 3.1. Khối lượng dữ liệu (KL)

Đo bằng `sys.partitions` trên `FitLifeHub_Benchmark`:

| Quan hệ | KL | Quan hệ | KL |
|---|---|---|---|
| CHECKIN | 1.000.000 | CHINHANH | 12 |
| CHITIETBANHANG | 240.000 | CHINHANH_TIENICH | 60 |
| HOADON | 120.000 | GOIDICHVU | 12 |
| HOIVIEN | 100.000 | GOIPT | 4 |
| DANGKYGOI | 80.000 | TONKHO | 300 |
| LICHHENPT | 78.546 | SANPHAM | 25 |
| NHANVIEN | 50 | CONGTAC | 50 |

### 3.2. Số dòng liên kết (min, TB, max)

Mỗi dòng đếm số bản ghi phía "nhiều" ứng với một bản ghi phía "một":

| Liên kết | min | TB | max |
|---|---|---|---|
| HOIVIEN → CHECKIN | 10 | 10 | 10 |
| HOIVIEN → DANGKYGOI | 0 | 0,8 | 2 |
| HOIVIEN → DANGKYGOI (Đang hoạt động) | 0 | 0,24 | 2 |
| HOIVIEN → HOADON | 1 | 1,2 | 2 |
| HOADON → CHITIETBANHANG | 1 | 2,0 | 3 |
| HOADON → DANGKYGOI | 0 | 0,67 | 1 |
| CHINHANH → CHECKIN | 83.326 | 83.333 | 83.340 |
| CHINHANH → CHECKIN trong 1 ngày | 186 | 237 | 337 |
| CHINHANH → HOADON | 10.000 | 10.000 | 10.000 |
| CHINHANH → TONKHO | 25 | 25 | 25 |
| GOIDICHVU → DANGKYGOI | 0 | 6.667 | 7.274 |
| DANGKYGOI (gói PT 1-1) → LICHHENPT | 0 | 2,7 | 3 |

### 3.3. Bản đồ

```text
                 (0; 0,8; 2)                    (1; 2; 3)
   HOIVIEN ─────────────────────► DANGKYGOI ◄──────── HOADON ─────────────► CHITIETBANHANG
   KL 100.000                      KL 80.000   (0;0,67;1) KL 120.000            KL 240.000
   MaHV/...                        MaDKG/MaHV,             MaHD/MaHV,MaCN,...   MaCTBH/MaHD,MaSP,MaGoi
      │                            MaGoi,MaHD,...              ▲
      │ (10; 10; 10)                   │ (n:1)                  │ (10.000; 10.000; 10.000)
      ▼                                ▼                        │
   CHECKIN ◄────────────────────── CHINHANH ─────────────────────┘
   KL 1.000.000  (83.326; 83.333;   KL 12            (25; 25; 25)
   MaCheckIn/     83.340)           MaCN/...  ────────────────────► TONKHO  KL 300
   MaHV,MaCN,TGVao                                                  (MaCN, MaSP)/...
                                       GOIDICHVU  KL 12 ── (0; 6.667; 7.274) ──► DANGKYGOI
                                       CHINHANH_TIENICH  KL 60 (5 dòng/chi nhánh)

   Tần suất (lần/giờ, TB – cao điểm):  T1, T3: 625 – 1.333   T4: 31 – 60   T2: 2 – 5
```

---

## 4. Mẫu phân tích truy vấn

### 4.1. T1 — Kiểm tra quyền check-in (tìm kiếm)

**MẪU PHÂN TÍCH TRUY VẤN** — 23/12/2026

**Truy vấn (T1):** Cho biết hội viên `@MaHV` có gói đang hoạt động, còn hạn tại thời điểm
`@ThoiDiem` và dùng được tại chi nhánh `@MaCN` hay không (RB32).

**Tần suất:** trung bình 625 lần/giờ; cao điểm 1.333 lần/giờ (17h–20h, mọi ngày).
Yêu cầu thời gian < 50 ms.

```sql
SELECT TOP (1) k.MaDKG, k.MaGoi
FROM dbo.DANGKYGOI k
JOIN dbo.GOIDICHVU p ON p.MaGoi = k.MaGoi
WHERE k.MaHV = @MaHV
  AND k.TrangThai = N'Đang hoạt động'
  AND k.NgayBD <= CAST(@ThoiDiem AS DATE)
  AND k.NgayHetHan >= CAST(@ThoiDiem AS DATE)
  AND p.TrangThaiKD = N'Đang kinh doanh'
  AND EXISTS (SELECT 1 FROM dbo.CHINHANH_TIENICH ct
              WHERE ct.MaCN = @MaCN
                AND ct.TienIch = CASE WHEN p.LoaiGoi = N'PT 1-1' THEN N'PT' ELSE p.LoaiGoi END
                AND ct.TrangThai = N'Đang cung cấp')
ORDER BY k.NgayBD DESC, k.MaDKG;
```

| Mục | Nội dung |
|---|---|
| Điều kiện | `k.MaHV = @MaHV`; `TrangThai`; `NgayBD ≤ ngày ≤ NgayHetHan`; `p.TrangThaiKD`; `ct.MaCN = @MaCN AND ct.TienIch = …` |
| Thuộc tính kết | `k.MaGoi = p.MaGoi`; `(ct.MaCN, ct.TienIch)` ↔ `(@MaCN, LoaiGoi)` |
| Thuộc tính sắp xếp | `NgayBD DESC, MaDKG` |
| Thuộc tính gom nhóm | không |
| Các hàm xây dựng | `CAST(@ThoiDiem AS DATE)`, `CASE` ánh xạ 'PT 1-1' → 'PT', `TOP (1)` |
| Thuộc tính cập nhật | không (chỉ đọc) |

**Đồ thị con đường truy xuất:**

```text
   DANGKYGOI (KL 80.000)  ──MaGoi──►  GOIDICHVU (KL 12)  ──(MaCN, TienIch)──►  CHINHANH_TIENICH (KL 60)
   seek IX_DANGKYGOI_HV              seek PK_GOIDICHVU                      seek PK_CHINHANH_TIENICH
   theo MaHV: (0; 0,8; 2) dòng       1 dòng / dòng DANGKYGOI                1 dòng / dòng DANGKYGOI
```

**Thông số truy xuất:**

| Truy xuất | Quan hệ | Loại | Trên truy vấn (dòng) | Trung bình/giờ | Cao điểm/giờ |
|---|---|---|---|---|---|
| 1 | DANGKYGOI | R (seek `IX_DANGKYGOI_HV`) | 0 – 2 | 0 – 1.250 | 0 – 2.666 |
| 2 | GOIDICHVU | R (seek PK) | 0 – 2 | 0 – 1.250 | 0 – 2.666 |
| 3 | CHINHANH_TIENICH | R (seek PK) | 0 – 2 | 0 – 1.250 | 0 – 2.666 |
| | **Tổng cộng** | | **0 – 6** | **0 – 3.750** | **0 – 7.998** |

**Kết quả đo (BM-02):**

| Phương án | Logical reads | Kế hoạch thực thi |
|---|---|---|
| Có `IX_DANGKYGOI_HV` | **7** | Index Seek DANGKYGOI → Clustered Index Seek GOIDICHVU, CHINHANH_TIENICH |
| Tắt chỉ mục | 931 | Clustered Index Scan DANGKYGOI (đọc 80.002 dòng) |

**Quyết định chỉ mục:**

- `IX_DANGKYGOI_HV (MaHV) INCLUDE (MaGoi, NgayBD, NgayHetHan, TrangThai, SoBuoiConLai)`.
  - Khóa `MaHV` vì là điều kiện tìm kiếm (gợi ý 3), có 100.000 giá trị khác nhau (gợi ý 4).
  - INCLUDE các cột còn lại của điều kiện để truy vấn được phủ (covering), không cần Key Lookup.
- GOIDICHVU và CHINHANH_TIENICH là bảng rất nhỏ, chỉ cần khóa chính (gợi ý 1, 2).
- `IX_DANGKYGOI_TrangThai` (filtered `TrangThai = N'Đang hoạt động'`) **không** được T1 dùng:
  điều kiện `MaHV` chọn lọc hơn nhiều.

### 4.2. T4 — Thanh toán hóa đơn (cập nhật)

**MẪU PHÂN TÍCH TRUY VẤN** — 23/12/2026

**Truy vấn (T4):** Xác nhận thanh toán hóa đơn `@MaHD`; trừ tồn kho tại chi nhánh lập hóa
đơn; kích hoạt gói (nối tiếp gói cùng loại còn hạn, RB24); cộng điểm Loyalty, chi tiêu
12 tháng và xét lại hạng hội viên (RB05, RB06).

**Tần suất:** trung bình 31 lần/giờ; cao điểm ~60 lần/giờ.

Các câu lệnh chính trong `sp_ThanhToanHoaDon`, trong một transaction:

```sql
-- (1) khóa hóa đơn, chống thanh toán trùng (RB18)
SELECT TongTien, TrangThai, MaHV, MaCN, NgayLap, DaTruKho
FROM dbo.HOADON WITH (UPDLOCK, ROWLOCK) WHERE MaHD = @MaHD;

-- (2) kiểm tra tồn kho, giữ khóa dòng TONKHO (RB14)
SELECT ... FROM (SELECT MaSP, SUM(SoLuong) FROM dbo.CHITIETBANHANG
                 WHERE MaHD = @MaHD AND MaSP IS NOT NULL GROUP BY MaSP) y
LEFT JOIN dbo.TONKHO t WITH (UPDLOCK, ROWLOCK) ON t.MaCN = @MaCN AND t.MaSP = y.MaSP
WHERE ISNULL(t.SoLuongTon, 0) < y.SoLuongYeuCau;

-- (3) trừ kho một lần (RB15)
UPDATE t SET t.SoLuongTon = t.SoLuongTon - x.SoLuongYeuCau
FROM dbo.TONKHO t JOIN (...CHITIETBANHANG theo MaHD...) x
  ON x.MaSP = t.MaSP AND t.MaCN = @MaCN;

-- (4) kích hoạt gói, ngày bắt đầu nối tiếp gói cùng loại (RB23, RB24)
INSERT INTO dbo.DANGKYGOI (...)
SELECT ... FROM (...CHITIETBANHANG WHERE MaHD = @MaHD AND MaGoi IS NOT NULL...) d
JOIN dbo.GOIDICHVU p ON p.MaGoi = d.MaGoi
LEFT JOIN dbo.GOIPT ip ON ip.MaGoi = d.MaGoi
OUTER APPLY (SELECT MAX(k2.NgayHetHan) FROM dbo.DANGKYGOI k2 JOIN dbo.GOIDICHVU p2 ...
             WHERE k2.MaHV = @MaHV AND p2.LoaiGoi = p.LoaiGoi
               AND k2.TrangThai = N'Đang hoạt động' AND k2.NgayHetHan >= @NgayBD) prev
...;

-- (5) đổi trạng thái hóa đơn
UPDATE dbo.HOADON SET HinhThucTT = @HinhThucTT, TrangThai = N'Đã thanh toán', DaTruKho = 1
WHERE MaHD = @MaHD AND TrangThai = N'Chờ thanh toán';

-- (6) điểm, chi tiêu, hạng (RB04–RB06)
UPDATE hv SET DiemLoyalty = DiemLoyalty + @SoDiem,
              ChiTieuNam  = ChiTieuNam + @ChiTieuCong,
              HangTV      = ISNULL(h.HangTV, hv.HangTV)
FROM dbo.HOIVIEN hv OUTER APPLY dbo.fn_GetHangTVByChiTieu(hv.ChiTieuNam + @ChiTieuCong) h
WHERE hv.MaHV = @MaHV;
```

| Mục | Nội dung |
|---|---|
| Điều kiện | `HOADON.MaHD = @MaHD`; `CHITIETBANHANG.MaHD = @MaHD`; `TONKHO.MaCN = @MaCN AND MaSP = …`; `DANGKYGOI.MaHV = @MaHV AND TrangThai AND NgayHetHan ≥ hôm nay`; `HOIVIEN.MaHV = @MaHV` |
| Thuộc tính kết | `CHITIETBANHANG.MaSP = TONKHO.MaSP`; `CHITIETBANHANG.MaGoi = GOIDICHVU.MaGoi = GOIPT.MaGoi`; `DANGKYGOI.MaGoi = GOIDICHVU.MaGoi` |
| Thuộc tính sắp xếp | không |
| Thuộc tính gom nhóm | `CHITIETBANHANG.MaSP`, `CHITIETBANHANG.MaGoi` |
| Các hàm xây dựng | `SUM(SoLuong)`, `MAX(NgayHetHan)`, `DATEADD`, `NEXT VALUE FOR Seq_MaDKG`, `fn_GetHangTVByChiTieu` |
| Thuộc tính cập nhật | `TONKHO.SoLuongTon` (và `DaCanhBaoTonThap` qua trigger); `HOADON.HinhThucTT, TrangThai, DaTruKho`; `HOIVIEN.DiemLoyalty, ChiTieuNam, HangTV`; INSERT `DANGKYGOI` |

**Đồ thị con đường truy xuất:**

```text
                  ┌──MaHD──► CHITIETBANHANG (KL 240.000; 1–3 dòng)
                  │              │ MaSP ──► TONKHO (KL 300; 0–3 dòng, R + U)
   HOADON ────────┤              │ MaGoi ─► GOIDICHVU (KL 12) ─► GOIPT (KL 4)
   (KL 120.000;   │                                   │
    1 dòng, R+U)  ├──MaHV──► DANGKYGOI (KL 80.000; đọc 0–2 dòng của HV, INSERT 0–1 dòng)
                  └──MaHV──► HOIVIEN (KL 100.000; 1 dòng, U)
                                  └─► HangTV_Threshold (KL 3)
```

**Thông số truy xuất** (số dòng/lần lấy từ mục 3.2; 31 và 60 lần/giờ):

| Truy xuất | Quan hệ | Loại | Trên truy vấn (dòng) | Trung bình/giờ | Cao điểm/giờ |
|---|---|---|---|---|---|
| 1 | HOADON | R (seek PK, UPDLOCK) | 1 | 31 | 60 |
| 2 | CHITIETBANHANG | R (seek `IX_CTBH_HD`, 4 lần đọc) | 4 – 12 | 124 – 372 | 240 – 720 |
| 3 | TONKHO | R + U (seek PK `(MaCN, MaSP)`) | 0 – 6 | 0 – 186 | 0 – 360 |
| 4 | GOIDICHVU, GOIPT | R (seek PK) | 0 – 4 | 0 – 124 | 0 – 240 |
| 5 | DANGKYGOI | R (seek `IX_DANGKYGOI_HV`) + I | 0 – 3 | 0 – 93 | 0 – 180 |
| 6 | HOADON | U (PK) | 1 | 31 | 60 |
| 7 | HOIVIEN | U (PK) + R HangTV_Threshold | 2 | 62 | 120 |
| | **Tổng cộng** | | **8 – 29** | **248 – 899** | **480 – 1.740** |

**Quyết định chỉ mục:**

- Mọi truy xuất của T4 đều theo khóa chính hoặc khóa ngoại → seek, không quét bảng.
- `IX_CTBH_HD (MaHD) INCLUDE (MaSP, MaGoi, SoLuong, DonGia)` phủ cả 4 lần đọc
  CHITIETBANHANG (kiểm tra tồn, trừ kho, đếm sản phẩm, kích hoạt gói). Đo BM-08 (HOADON JOIN CHITIETBANHANG): **6** reads có chỉ mục, 1.805 khi tắt.
- `IX_DANGKYGOI_HV` dùng lại cho câu `OUTER APPLY` của RB24.
- T4 là giao tác ghi, nên chỉ mục trên HOADON (3 chỉ mục phụ + indexed view) làm tăng chi
  phí ghi. Chấp nhận được vì tần suất ghi chỉ ~31 lần/giờ, trong khi các báo cáo đọc HOADON
  được lợi nhiều (BM-06, BM-07, T2).
- Load test đồng thời (`tests/Performance/Auto/Run_LoadTest.ps1`, 100 luồng × 100 lệnh) và
  kịch bản đồng thời CC02/CC03 (`tests/Concurrency/Auto/`) xác nhận không bán vượt tồn và
  không thanh toán trùng.

### 4.3. T2 — Doanh thu chi nhánh theo tháng (tìm kiếm, tóm tắt)

| Mục | Nội dung |
|---|---|
| SQL | `EXEC sp_BaoCao_DoanhThu @TuNgay, @DenNgay, @Nhom = 'THANG'` → đọc `vw_DoanhThu_CN_Ngay WITH (NOEXPAND)` JOIN CHINHANH |
| Điều kiện | `Ngay BETWEEN @TuNgay AND @DenNgay`, tùy chọn `MaCN` |
| Gom nhóm | `MaCN`, tháng (`DATEFROMPARTS(YEAR, MONTH, 1)`) |
| Hàm | `SUM(DoanhThu)`, `SUM(SoHoaDon)` |
| KL view | 1.404 dòng (12 chi nhánh × số ngày có hóa đơn) thay cho 120.000 dòng HOADON |

So sánh trên `FitLifeHub_Benchmark`, tháng 11/2026:

| Phương án | Logical reads |
|---|---|
| Đọc HOADON, không chỉ mục (BM-06) | 3.157 |
| Đọc HOADON qua `IX_HOADON_NgayLap` covering (BM-06) | 125 |
| `sp_BaoCao_DoanhThu` qua indexed view | **4** (view 2 + CHINHANH 2) |

### 4.4. T3 — Ghi nhận check-in (cập nhật, tóm tắt)

| Bước trong `sp_CheckIn` | Quan hệ | Loại | Chỉ mục dùng |
|---|---|---|---|
| `sp_getapplock 'CHECKIN_' + MaHV` | (khóa ứng dụng) | — | chống quẹt trùng đồng thời (lỗi 54003) |
| Gọi T1 | DANGKYGOI, GOIDICHVU, CHINHANH_TIENICH | R | như mục 4.1 |
| Kiểm tra còn lượt chưa check-out | CHECKIN | R | `IX_CHECKIN_HV` (ép bằng hint, xem gợi ý 8) |
| Ghi lượt vào | CHECKIN | I | cập nhật 1 heap/clustered + PK + 4 chỉ mục phụ |
| Lấy `MaCheckIn` | CHECKIN | R | `IX_CHECKIN_UQ_MaHV_TGVao` |

Load test 10.000 lượt (100 luồng × 100, thiết kế hiện tại, 5 lần đo ngày 23/12):
**10.000/10.000 thành công**, 0 deadlock, check-in trung bình 10,1–12,3 ms, P99 34–49 ms,
thông lượng 7.943–8.961 lệnh/s — đạt yêu cầu < 50 ms của RB32
(chi tiết: `Physical_Design_Benchmark_Report.md` mục 4.2).

---

## 5. Đối chiếu 8 gợi ý chọn chỉ mục (Chương 7)

| # | Gợi ý | Áp dụng trong FitLife Hub | Bằng chứng |
|---|---|---|---|
| 1 | Dùng chỉ mục trên bảng lớn | Chỉ mục phụ tập trung ở CHECKIN (1M), CHITIETBANHANG (240k), HOADON (120k), HOIVIEN (100k), DANGKYGOI (80k), LICHHENPT (78k) | BM-01..BM-09: giảm logical reads 8×–1.000× |
| 2 | Chỉ mục khóa chính (nếu DBMS chưa tạo) | SQL Server tự tạo chỉ mục cho PK/UNIQUE. CHECKIN dùng PK `NONCLUSTERED (MaCheckIn, TGVao)` aligned với partition scheme, vì clustered index đã dành cho `TGVao` | `Test_Partition_CheckIn.sql` 5/5; M-02 TRUNCATE partition 0 ms |
| 3 | Chỉ mục trường tìm kiếm, sắp xếp, gom nhóm | `IX_CHECKIN_HV` (MaHV), `IX_CHECKIN_CNVao` (MaCN, TGVao — lọc + gom theo ngày), `IX_HOADON_NgayLap`, `IX_LICHHENPT_PT` (MaPT, NgayGioTap — tìm + sắp xếp lịch) | BM-03 35 vs 6.273; BM-05 48 vs 397; BM-06 125 vs 3.157; BM-09 4 vs 593 |
| 4 | Chỉ đánh chỉ mục cột > 100 giá trị khác nhau | Thỏa: MaHV, MaHD, MaDKG, SoDT, TGVao, NgayLap. **Không thỏa**: `IX_HOIVIEN_HangTV` (3 giá trị), `IX_GOIDICHVU_Loai`, `IX_SANPHAM_Loai`, `IX_NHANVIEN_ChucVu`, `IX_HLV_ChuyenMon`, `IX_TONKHO_SoLuong` (bảng ≤ 300 dòng) | Các chỉ mục này chưa được đo; xem mục 6 |
| 5 | Giới hạn số chỉ mục của DBMS | SQL Server cho tối đa 999 chỉ mục phụ/bảng; bảng nhiều nhất là CHECKIN với 5 cấu trúc phụ | — |
| 6 | Nén khi đánh chỉ mục trên cột dài | Không có khóa chỉ mục trên cột dài (khóa dài nhất là cột `TrangThai NVARCHAR(20)`); chưa cần nén | — |
| 7 | Giá trị NULL không được chỉ mục tham chiếu | Đúng với Oracle B-tree, **không đúng với SQL Server**: SQL Server có lưu NULL trong chỉ mục. Nhóm tận dụng điều này bằng filtered index `IX_CHECKIN_ChuaRa ... WHERE TGRa IS NULL` (chỉ chứa lượt chưa check-out) | BM-04 3 vs 560; BM-11 3 (có TGRa trong INCLUDE) vs 6.112 (thiết kế cũ) |
| 8 | Dùng nhiều chỉ mục khi CSDL ít thay đổi; hạn chế khi CSDL biến động | CHECKIN được ghi ~1.333 lần/giờ cao điểm → chỉ giữ chỉ mục phục vụ trực tiếp RB32–RB35 và báo cáo; báo cáo theo giờ dùng bảng tổng hợp `TONGHOP_CHECKIN_GIO` (job ban đêm) thay vì indexed view trên CHECKIN. Bảng ít ghi (GOIDICHVU, SANPHAM) có thể thêm chỉ mục mà không ảnh hưởng | Load test: check-in trung bình 10,1–12,3 ms, 0 deadlock |

Hai trường hợp chỉ mục **không** cho kết quả tốt hơn, ghi lại trung thực:

- **BM-10** (Top 10 sản phẩm bán chạy trong tháng, HOADON JOIN CHITIETBANHANG JOIN SANPHAM):
  - có chỉ mục: 1.182 reads, **78,3 ms**;
  - không chỉ mục: 2.916 reads, **38,1 ms**.

  Optimizer chọn Adaptive Join / Nested Loops nên ít đọc trang hơn nhưng tốn CPU hơn so với
  Hash Join khi quét cả bảng. Nguyên nhân nằm ở phép kết HOADON–CHITIETBANHANG, không liên
  quan tới việc CHECKIN được ghi liên tục.
- **Partition** (BP-01): partition elimination chỉ đọc 1/14 partition nhưng thời gian gần như
  không đổi trên 1 triệu dòng. Lợi ích chính của partition là bảo trì: xóa dữ liệu 1 tháng
  bằng `TRUNCATE ... WITH (PARTITIONS)` mất 0 ms / 63 KB log, so với `DELETE` 1.052 ms /
  52.913 KB log (M-02).

---

## 6. Hạn chế và đề xuất

1. Các chỉ mục trên bảng nhỏ / ít giá trị khác nhau ở gợi ý 4 chưa được benchmark. Với bảng
   ≤ 300 dòng, quét toàn bảng chỉ tốn 1–2 trang, nên các chỉ mục này gần như không có lợi.
   Đề xuất để nguyên cho đồ án (chi phí ghi không đáng kể vì các bảng này ít thay đổi) và
   nêu rõ trong vấn đáp.
2. `sp_CheckIn`/`sp_CheckOut` dùng hint `WITH (INDEX (IX_CHECKIN_HV))`. Khi không có hint,
   optimizer đôi khi chọn `IX_CHECKIN_ChuaRa` và phải chờ khóa của các phiên đang ghi cùng chi
   nhánh. Load test đo được:
   - không có hint: có lần chỉ đạt 4.084 lệnh/s;
   - có hint: 7.943–8.961 lệnh/s (ngang thiết kế cũ 7.140–8.551).

   Hint được thêm sau khi đo, không phải giả định trước.
3. Tần suất cao điểm (40% lượt trong 17h–20h) là giả định của nhóm; tài liệu nghiệp vụ chỉ
   ghi "tăng mạnh từ 17h00–20h00".
