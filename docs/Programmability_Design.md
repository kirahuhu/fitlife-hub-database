# Programmability Design — FitLife Hub

> Dự án: FitLife Hub – Advanced Database Project  
> Môn học: CSC12002 – Cơ sở dữ liệu nâng cao  
> Mã số đồ án: 2627.ADB.01  
> DBMS: Microsoft SQL Server 2022 Developer  
> Trạng thái: **FINALIZED** – Sẵn sàng cho giai đoạn code SQL triển khai  

---

## 1. TỔNG QUAN

| Loại đối tượng | Số lượng | Trạng thái |
|----------------|----------|------------|
| Stored Procedure | 5 | 5 SOURCE READY (chờ deploy) |
| Function (inline TVF) | 2 | 2 SOURCE READY (chờ deploy) |
| Trigger | 1 | 1 SOURCE READY (chờ deploy) |
| View | 4 | 4 SOURCE READY (chờ deploy) |
| Sequence | 3 | 3 DEPLOYED |
| Table-Valued Parameter | 1 | 1 SOURCE READY (chờ deploy) |

---

## 2. STORED PROCEDURES (5 ĐỐI TƯỢNG)

### 2.1 sp_LapHoaDon

| Thuộc tính | Chi tiết |
|------------|----------|
| **Mục đích** | Tạo hóa đơn mới, thêm chi tiết, tính tổng tiền, trạng thái Chờ thanh toán |
| **Bảng READ** | HOIVIEN, NHANVIEN, CHINHANH, SANPHAM, GOIDICHVU, TONKHO |
| **Bảng WRITE** | HOADON, CHITIETBANHANG |
| **Input Parameters** | `@MaHV CHAR(10)`, `@MaNV CHAR(10)`, `@MaCN CHAR(5)`, `@ChiTiet dbo.TTp_ChiTietHoaDon READONLY`, `@GiamGia DECIMAL(12,0) = 0` |
| **Output** | Result set: `MaHD CHAR(10)`, `TongTien DECIMAL(15,0)`, `SoDong INT` |
| **Business Rules** | RB12 (chỉ hàng Đang KD), RB17 (khóa/tham chiếu), RB19 (mới = Chờ TT), RB20 (giá lịch sử), RB21 (TongTien = Σ - GiamGia), RB22 (XOR MaSP/MaGoi), RB14 (early stock check) |
| **Transaction** | Có (BEGIN TRAN). Nếu có outer transaction → SAVE TRANSACTION, không COMMIT. Nếu tự mở → COMMIT. |
| **Isolation Level** | READ COMMITTED (mặc định) |
| **Error Handling** | `SET XACT_ABORT OFF` → THROW kiểm soát không làm doomed. CATCH phân biệt `XACT_STATE()`: 1 = rollback own/savepoint; -1 = uncommittable (không rollback savepoint, báo caller ROLLBACK); 0 = không còn tran. Wrapper error 51015 cho doomed/rollback thất bại. |
| **Error Codes** | 51001 (TVP rỗng), 51002 (GiamGia âm), 51003 (XOR violation), 51004 (SoLuong ≤ 0), 51005 (SP/Goi không tồn tại), 51006 (SP/Goi ngừng KD), 51007 (HV không tồn tại), 51008 (NV không tồn tại), 51009 (CN không tồn tại), 51010 (tồn kho không đủ – early check), 51011 (overflow TongTien), 51012 (GiamGia > tổng), 51013 (tổng tiền sau ghi không khớp), 51014 (MaHD format sai), 51015 (wrapper doomed/rollback fail) |
| **MaHD Generation** | Sequence `Seq_MaHD` → `HD` + 8 digits (RIGHT + CONVERT) |
| **Đã test** | 15/15 PASS (Test_sp_LapHoaDon.sql) |

---

### 2.2 sp_ThanhToanHoaDon

| Thuộc tính | Chi tiết |
|------------|----------|
| **Mục đích** | Xác nhận thanh toán HD Chờ TT, trừ kho 1 lần, kích hoạt gói (tạo DANGKYGOI), cập nhật Loyalty/ChiTieuNam |
| **Bảng READ** | HOADON, CHITIETBANHANG, TONKHO, GOIDICHVU, GOIPT, HOIVIEN |
| **Bảng WRITE** | HOADON, TONKHO, DANGKYGOI, HOIVIEN |
| **Input Parameters** | `@MaHD CHAR(10)`, `@HinhThucTT NVARCHAR(20)`, `@SoTienNhan DECIMAL(15,0) = NULL` |
| **Output** | Result set: `MaHD`, `TrangThai`, `TongTien`, `SoDiem`, `SoGoi`, `SoStock` |
| **Business Rules** | RB18 (hình thức TT hợp lệ), RB19 (Chờ → Đã TT), RB05 (1 điểm/100k, không trùng), RB06 (cộng dồn ChiTieuNam, **KHÔNG đổi HangTV** – thiếu ngưỡng), RB15 (trừ kho 1 lần qua DaTruKho), RB20 (giá lịch sử), RB23 (kích hoạt gói), RB10 (PT 1-1 có SoBuoiConLai từ GOIPT) |
| **Transaction** | Có. `XACT_ABORT OFF`. Outer tran → savepoint; tự mở → COMMIT. CATCH pattern giống sp_LapHoaDon. Wrapper 52010. |
| **Isolation Level** | READ COMMITTED |
| **Error Codes** | 52001 (HD không tồn tại), 52002 (trạng thái không Chờ TT), 52003 (hình thức TT không hợp lệ), 52004 (số tiền nhận không khớp), 52005 (DaTruKho=1 nhưng chưa TT), 52006 (tồn kho không đủ khi TT), 52007 (cập nhật HD thất bại), 52010 (wrapper) |
| **Idempotency** | Nếu HD đã `Đã thanh toán` → trả kết quả ngay, không trừ kho/kích hoạt/cộng điểm lại |
| **Loyalty** | `SoDiem = FLOOR(TongTien / 100000)`; cập nhật `DiemLoyalty += SoDiem`, `ChiTieuNam += TongTien`; **KHÔNG cập nhật HangTV** (thiếu ngưỡng chính thức) |
| **Đã test** | 8/8 PASS (Test_sp_ThanhToanHoaDon.sql) |

---

### 2.3 sp_DatLichPT

| Thuộc tính | Chi tiết |
|------------|----------|
| **Mục đích** | Đặt lịch PT 1-1, kiểm tra gói/PT/CN/giờ/chồng lấn, bảo vệ concurrency bằng `sp_getapplock` |
| **Bảng READ** | DANGKYGOI, GOIDICHVU, HLV, CHINHANH, CONGTAC, LICHHENPT |
| **Bảng WRITE** | LICHHENPT |
| **Input Parameters** | `@MaDKG CHAR(10)`, `@MaPT CHAR(10)`, `@MaCN CHAR(5)`, `@NgayGioTap DATETIME2`, `@ThoiLuongPhut INT = 60` |
| **Output** | Result set: `MaLH`, `MaDKG`, `MaPT`, `MaCN`, `NgayGioTap`, `TrangThai` |
| **Business Rules** | RB23 (DKG hoạt động, trong hạn), RB24 (nối tiếp), RB26 (điều kiện đặt), RB27 (PT có CONGTAC tại CN), RB28 (ngăn chồng lấn – applock + check) |
| **Transaction** | Có. `XACT_ABORT OFF`. `sp_getapplock @Resource = 'PT_' + @MaPT, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000`. Wrapper 53010. |
| **Isolation Level** | REPEATABLE READ / SERIALIZABLE (ngăn overbooking tuyệt đối) |
| **Error Codes** | 53001 (DKG không tồn tại), 53002 (DKG không hợp lệ/hết hạn), 53003 (gói không PT 1-1), 53004 (hết buổi), 53005 (PT không tồn tại), 53006 (CN không tồn tại), 53007 (ngoài giờ CN), 53008 (chồng lấn lịch), 53009 (không lấy được khóa), 53010 (wrapper) |
| **Giả định** | `@ThoiLuongPhut` mặc định 60 – **cần nhóm xác nhận thời lượng chuẩn** (LICHHENPT không có cột duration) |
| **Đã test** | 7/7 PASS (Test_sp_DatLichPT.sql) – concurrency 2 session thật chưa chạy |

---

### 2.4 sp_CheckIn

| Thuộc tính | Chi tiết |
|------------|----------|
| **Mục đích** | Ghi nhận lượt check-in sau khi xác thực quyền qua `fn_KiemTraQuyenCheckIn` |
| **Bảng READ** | HOIVIEN, DANGKYGOI, GOIDICHVU, CHINHANH, CHINHANH_TIENICH, CHECKIN |
| **Bảng WRITE** | CHECKIN |
| **Input Parameters** | `@MaHV CHAR(10)`, `@MaCN CHAR(5)`, `@TGVao DATETIME2`, `@CuaKiemSoat VARCHAR(10)` |
| **Output** | Result set: `MaCheckIn BIGINT`, `HasRight BIT`, `MaDKG CHAR(10)`, `MaGoi CHAR(10)`, `LyDo NVARCHAR` |
| **Business Rules** | RB32 (điều kiện check-in), RB33 (ghi nhận hợp lệ), RB34 (TGRa ≥ TGVao), RB35 (log bất biến) |
| **Transaction** | Có. Kiểm tra trùng check-in chưa ra (MaHV + TGRa IS NULL). Wrapper 54010. |
| **Isolation Level** | READ COMMITTED |
| **Error Codes** | 54001 (không có quyền check-in), 54002 (đang có lượt check-in chưa ra), 54010 (wrapper) |
| **Đã test** | PASS (Test_CheckIn_Functions_Trigger.sql) |

---

### 2.5 sp_CheckOut

| Thuộc tính | Chi tiết |
|------------|----------|
| **Mục đích** | Cập nhật TGRa cho lượt check-in chưa ra mới nhất của hội viên |
| **Bảng READ** | CHECKIN |
| **Bảng WRITE** | CHECKIN |
| **Input Parameters** | `@MaCheckIn BIGINT`, `@TGRa DATETIME2` |
| **Output** | Result set: success/failure |
| **Business Rules** | RB34 (TGRa ≥ TGVao), RB35 (chỉ ghi TGRa 1 lần) |
| **Transaction** | Có. Kiểm tra MaCheckIn tồn tại, TGRa IS NULL, TGRa ≥ TGVao. Wrapper 55010. |
| **Isolation Level** | READ COMMITTED |
| **Error Codes** | 55001 (lượt check-in không tồn tại), 55002 (đã check-out rồi), 55003 (TGRa < TGVao), 55010 (wrapper) |
| **Đã test** | PASS (Test_CheckIn_Functions_Trigger.sql) |

---

## 3. FUNCTIONS (2 INLINE TVF)

### 3.1 fn_KiemTraQuyenCheckIn

```sql
CREATE OR ALTER FUNCTION dbo.fn_KiemTraQuyenCheckIn
(
    @MaHV CHAR(10),
    @ThoiDiem DATETIME2
)
RETURNS TABLE
AS RETURN
SELECT
    CASE WHEN EXISTS (...) THEN 1 ELSE 0 END AS HasRight,
    (SELECT TOP 1 k.MaDKG FROM ...) AS MaDKG,
    (SELECT TOP 1 k.MaGoi FROM ...) AS MaGoi,
    CASE WHEN EXISTS (...) THEN N'OK' ELSE N'Không có gói đang hoạt động' END AS LyDo;
```

| Thuộc tính | Chi tiết |
|------------|----------|
| **Mục đích** | Kiểm tra quyền check-in của HV tại thời điểm (gói hoạt động, trong hạn, CN cung cấp dịch vụ) |
| **Bảng sử dụng** | DANGKYGOI, GOIDICHVU |
| **Input** | `@MaHV CHAR(10)`, `@ThoiDiem DATETIME2` |
| **Output Columns** | `HasRight BIT`, `MaDKG CHAR(10)`, `MaGoi CHAR(10)`, `LyDo NVARCHAR` |
| **Logic** | EXISTS DKG: `TrangThai = 'Đang hoạt động'`, `NgayBD <= @ThoiDiem`, `NgayHetHan > @ThoiDiem`, `GOIDICHVU.TrangThaiKD = 'Đang kinh doanh'` |
| **RB Mapping** | RB32 |
| **Hiệu năng** | Inline TVF – được inline vào query plan, không overhead function call |
| **Đã test** | PASS (Test_CheckIn_Functions_Trigger.sql) |

---

### 3.2 fn_LayChiNhanhTheoThoiDiem

```sql
CREATE OR ALTER FUNCTION dbo.fn_LayChiNhanhTheoThoiDiem
(
    @MaNV CHAR(10),
    @ThoiDiem DATE
)
RETURNS TABLE
AS RETURN
SELECT TOP (1) c.MaCN, c.NgayBD, c.NgayKT, c.LoaiPhanCong
FROM dbo.CONGTAC c
WHERE c.MaNV = @MaNV
  AND c.NgayBD <= @ThoiDiem
  AND (c.NgayKT IS NULL OR c.NgayKT >= @ThoiDiem)
ORDER BY CASE WHEN c.LoaiPhanCong = N'Chính' THEN 0 ELSE 1 END, c.NgayBD DESC;
```

| Thuộc tính | Chi tiết |
|------------|----------|
| **Mục đích** | Tra chi nhánh công tác của NV tại thời điểm (ưu tiên 'Chính') |
| **Bảng sử dụng** | CONGTAC |
| **Input** | `@MaNV CHAR(10)`, `@ThoiDiem DATE` |
| **Output Columns** | `MaCN CHAR(5)`, `NgayBD DATE`, `NgayKT DATE`, `LoaiPhanCong NVARCHAR(20)` |
| **Logic** | Ưu tiên `LoaiPhanCong = 'Chính'`, sau đó `NgayBD DESC` |
| **RB Mapping** | RB27, RB37 |
| **Hiệu năng** | Inline TVF – index `IX_CONGTAC_NV_Ngay` hỗ trợ seek |
| **Đã test** | PASS (Test_CheckIn_Functions_Trigger.sql) |

---

## 4. TRIGGERS (1 ĐỐI TƯỢNG)

### 4.1 trg_LICHHENPT_KhongTrungLich

```sql
CREATE OR ALTER TRIGGER dbo.trg_LICHHENPT_KhongTrungLich
ON dbo.LICHHENPT
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.LICHHENPT l
          ON l.MaPT = i.MaPT
         AND l.MaLH <> i.MaLH
         AND l.TrangThai = N'Đã đặt'
         AND l.NgayGioTap < DATEADD(MINUTE, 60, i.NgayGioTap)
         AND i.NgayGioTap < DATEADD(MINUTE, 60, l.NgayGioTap)
    )
        THROW 56001, N'Lich PT bi chong lan (trigger).', 1;
END;
```

| Thuộc tính | Chi tiết |
|------------|----------|
| **Mục đích** | Chặn INSERT/UPDATE trực tiếp gây chồng lịch PT |
| **Table** | LICHHENPT |
| **Event** | AFTER INSERT, UPDATE |
| **Logic** | Kiểm tra overlap: cùng MaPT, TrangThai = 'Đã đặt', khoảng 60 phút (giả định) chồng lấn. Multi-row support qua `inserted`. |
| **RB Mapping** | RB28 |
| **Error Code** | 56001 |
| **Mối quan hệ với SP** | `sp_DatLichPT` là lớp chính xác (có `@ThoiLuongPhut` parameter + `sp_getapplock`). Trigger là **guard** cho DML trực tiếp bypass SP. |
| **Giả định** | 60 phút/buổi – **cần nhóm xác nhận**; nếu có cột duration thì sửa trigger. |
| **Đã test** | PASS (Test_CheckIn_Functions_Trigger.sql – Case 8 trigger 56001) |

---

## 5. VIEWS (4 ĐỐI TƯỢNG)

### 5.1 vw_HoVien_GoiHieuLich

```sql
CREATE OR ALTER VIEW dbo.vw_HoVien_GoiHieuLich
AS
SELECT h.MaHV, h.HoTen, h.SoDT, h.Email,
       k.MaDKG, k.MaGoi, g.TenGoi, g.LoaiGoi,
       k.NgayBD, k.NgayHetHan, k.SoBuoiConLai, k.GiaBan, k.TrangThai
FROM dbo.HOIVIEN h
LEFT JOIN dbo.DANGKYGOI k ON k.MaHV = h.MaHV AND k.TrangThai = N'Đang hoạt động'
LEFT JOIN dbo.GOIDICHVU g ON g.MaGoi = k.MaGoi;
```

| Thuộc tính | Chi tiết |
|------------|----------|
| **Mục đích** | Tra cứu hội viên + gói đang hoạt động |
| **Bảng tham gia** | HOIVIEN, DANGKYGOI, GOIDICHVU |
| **Lọc** | Chỉ DKG `TrangThai = 'Đang hoạt động'` |
| **RB** | RB23, RB24, RB26 |
| **Sử dụng bởi** | Quy trình 3 (Q3), 5 (Q5), 6 (Q6) |

---

### 5.2 vw_HoaDon_ThanhToan

```sql
CREATE OR ALTER VIEW dbo.vw_HoaDon_ThanhToan
AS
SELECT h.MaHD, h.MaHV, iv.HoTen AS HoTenHoiVien,
       h.MaNV, n.HoTen AS HoTenNhanVien,
       h.MaCN, c.TenCN,
       h.NgayLap, h.TongTien, h.GiamGia, h.HinhThucTT, h.TrangThai, h.DaTruKho
FROM dbo.HOADON h
LEFT JOIN dbo.HOIVIEN iv ON iv.MaHV = h.MaHV
LEFT JOIN dbo.NHANVIEN n ON n.MaNV = h.MaNV
LEFT JOIN dbo.CHINHANH c ON c.MaCN = h.MaCN;
```

| Thuộc tính | Chi tiết |
|------------|----------|
| **Mục đích** | Hóa đơn + thông tin liên kết (HV, NV, CN) |
| **Bảng tham gia** | HOADON, HOIVIEN, NHANVIEN, CHINHANH |
| **RB** | RB17, RB18, RB19, RB21 |
| **Sử dụng bởi** | Quy trình 5 (Q5), 6 (Q6), 10 (Q10) |

---

### 5.3 vw_Checkin_Stats

```sql
CREATE OR ALTER VIEW dbo.vw_Checkin_Stats
AS
SELECT c.MaCN, CAST(c.TGVao AS DATE) AS Ngay,
       DATEPART(HOUR, c.TGVao) AS Gio,
       COUNT_BIG(*) AS SoLanVao,
       SUM(CASE WHEN c.TGRa IS NULL THEN 1 ELSE 0 END) AS SoLanDaVaoChuaRa
FROM dbo.CHECKIN c
GROUP BY c.MaCN, CAST(c.TGVao AS DATE), DATEPART(HOUR, c.TGVao);
```

| Thuộc tính | Chi tiết |
|------------|----------|
| **Mục đích** | Thống kê check-in theo CN/ngày/giờ; đếm lượt chưa ra |
| **Bảng tham gia** | CHECKIN |
| **Phân vùng** | CHECKIN partitioned → query có `WHERE TGVao ...` sẽ partition elimination |
| **RB** | RB32, RB33, RB34 |
| **Sử dụng bởi** | Quy trình 8 (Q8), 10 (Q10) |

---

### 5.4 vw_LichSuCongTac

```sql
CREATE OR ALTER VIEW dbo.vw_LichSuCongTac
AS
SELECT ct.MaNV, nv.HoTen, ct.MaCN, cn.TenCN,
       ct.NgayBD, ct.NgayKT, ct.LoaiPhanCong
FROM dbo.CONGTAC ct
JOIN dbo.NHANVIEN nv ON nv.MaNV = ct.MaNV
LEFT JOIN dbo.CHINHANH cn ON cn.MaCN = ct.MaCN;
```

| Thuộc tính | Chi tiết |
|------------|----------|
| **Mục đích** | Lịch sử công tác nhân viên (có tên NV, tên CN) |
| **Bảng tham gia** | CONGTAC, NHANVIEN, CHINHANH |
| **RB** | RB37, RB38 |
| **Sử dụng bởi** | Quy trình 2 (Q2), 10 (Q10) |

---

## 6. SEQUENCES (3 ĐỐI TƯỢNG – ĐÃ DEPLOYED)

| Sequence | Start | Increment | Min | Max | Cycle | Cache | Format mã | Sử dụng bởi |
|----------|-------|-----------|-----|-----|-------|-------|-----------|-------------|
| Seq_MaHD | 1 | 1 | 1 | 99999999 | NO | 50 | `HD` + 8 digits | sp_LapHoaDon |
| Seq_MaDKG | 1 | 1 | 1 | 99999999 | NO | 50 | `DG` + 8 digits | sp_ThanhToanHoaDon |
| Seq_MaLH | 1 | 1 | 1 | 99999999 | NO | 50 | `LH` + 8 digits | sp_DatLichPT |

**Lưu ý:** Sequence có thể gap khi rollback (chấp nhận).

---

## 7. TABLE-VALUED PARAMETER (1 ĐỐI TƯỐNG)

### 7.1 TTp_ChiTietHoaDon

```sql
CREATE TYPE dbo.TTp_ChiTietHoaDon AS TABLE
(
    MaSP    CHAR(10) NULL,
    MaGoi   CHAR(10) NULL,
    SoLuong INT      NOT NULL
);
```

| Thuộc tính | Chi tiết |
|------------|----------|
| **Mục đích** | Truyền nhiều dòng chi tiết hóa đơn trong một lần gọi SP |
| **Columns** | MaSP (NULL nếu gói), MaGoi (NULL nếu SP), SoLuong (>0) |
| **Ràng buộc nghiệp vụ** | XOR (RB22), SoLuong > 0 – được kiểm tra trong SP (không trong type) |
| **READONLY** | SP không sửa TVP, chỉ đọc |
| **Sử dụng bởi** | sp_LapHoaDon |

---

## 8. QUY TẮC CHỌN LOẠI ĐỐI TƯỢNG (TỪ SPEC §12)

| Loại | Khi nào dùng |
|------|--------------|
| **Stored Procedure** | Nghiệp vụ nhiều bước, cần transaction, xử lý lỗi phức tạp, ghi nhiều bảng |
| **Function (inline TVF)** | Tính toán đơn giản, tra cứu giá trị, không thay đổi dữ liệu, cần inline vào query plan |
| **Trigger** | Ràng buộc toàn vẹn đa bảng, bảo vệ dữ liệu log gốc, phản ứng tự động khi trạng thái thay đổi |

---

## 9. TRẠNG THÁI TRIỂN KHAI

| Đối tượng | File | Trạng thái |
|-----------|------|------------|
| Seq_MaHD | 02_Seq_MaHD.sql | DEPLOYED |
| Seq_MaDKG, Seq_MaLH | 04_Sequences_Extra.sql | DEPLOYED |
| TTp_ChiTietHoaDon | 01_TTp_ChiTietHoaDon.sql | SOURCE READY |
| sp_LapHoaDon | 03_sp_LapHoaDon.sql | SOURCE READY (15/15 PASS) |
| sp_ThanhToanHoaDon | 05_sp_ThanhToanHoaDon.sql | SOURCE READY (8/8 PASS) |
| sp_DatLichPT | 06_sp_DatLichPT.sql | SOURCE READY (7/7 PASS) |
| sp_CheckIn | 10_sp_CheckIn.sql | SOURCE READY (PASS) |
| sp_CheckOut | 11_sp_CheckOut.sql | SOURCE READY (PASS) |
| fn_KiemTraQuyenCheckIn | 09_functions.sql | SOURCE READY (PASS) |
| fn_LayChiNhanhTheoThoiDiem | 09_functions.sql | SOURCE READY (PASS) |
| trg_LICHHENPT_KhongTrungLich | 12_trg_LICHHENPT_KhongTrungLich.sql | SOURCE READY (PASS) |
| vw_HoVien_GoiHieuLich | 13_views.sql | SOURCE READY |
| vw_HoaDon_ThanhToan | 13_views.sql | SOURCE READY |
| vw_Checkin_Stats | 13_views.sql | SOURCE READY |
| vw_LichSuCongTac | 13_views.sql | SOURCE READY |

---

## 10. CÁC ĐỐI TƯỢNG CHƯA CÓ / PENDING

| Đối tượng | Lý do | Trạng thái |
|-----------|-------|------------|
| trg_HOADON_ThanhToan | Tự động kích hoạt gói, cộng điểm, cộng chi tiêu khi HD chuyển sang Đã TT (RB05, RB06, RB23) | PENDING TEAM APPROVAL |
| trg_CHITIETBANHANG_TruKho | Kiểm tra tồn kho trước khi thêm/sửa chi tiết (RB13, RB14) | PENDING |
| trg_HOADON_DaTruKho | Đảm bảo trừ kho 1 lần khi HD Đã TT (RB15) | PENDING |
| trg_CHECKIN_BatDau | Kiểm tra điều kiện check-in trước khi ghi (RB32, RB33) | PENDING |
| trg_CHECKIN_KhongSuaLog | Bảo vệ log CHECKIN không được sửa MaHV, MaCN, TGVao, CuaKiemSoat (RB35) | PENDING |
| trg_DANGKYGOI_KiemTraHD | Đảm bảo MaHV trong DKG khớp HD tham chiếu | PENDING |
| trg_GOIDICHVU_GoiPT | Đảm bảo PT 1-1 có dòng GOIPT, gói khác không (RB10) | PENDING TEAM APPROVAL |
| sp_KichHoatGoi | Kích hoạt gói dịch vụ sau TT (RB23, RB10, RB24) – đã merge vào sp_ThanhToanHoaDon | NOT NEEDED |
| sp_TruKhoMotLan | Trừ kho 1 lần (RB15) – đã merge vào sp_ThanhToanHoaDon | NOT NEEDED |
| sp_CongDiemLoyalty | Cộng điểm Loyalty (RB05) – đã merge vào sp_ThanhToanHoaDon | NOT NEEDED |
| sp_CapNhatChiTieuNam | Cập nhật ChiTieuNam/HangTV (RB06) – đã merge vào sp_ThanhToanHoaDon | NOT NEEDED |
| sp_HuyLichPT | Hủy lịch PT (RB29) | MISSING |
| sp_XacNhanHoanTap | Xác nhận hoàn thành buổi PT (RB30, RB31) | MISSING |
| sp_DieuChuyenNV | Điều chuyển NV giữa CN (RB36, RB37, RB38) | MISSING |
| sp_CapNhatDuLieuTongHop | Cập nhật bảng tổng hợp báo cáo | MISSING (Pending approval) |

---

## 11. LỊCH SỬ THAY ĐỔI

| Phiên bản | Ngày | Người tạo | Mô tả |
|-----------|------|-----------|-------|
| 1.0 | 2026-12-17 | AI Agent | Tạo từ Physical Design Specification §12, source SQL 04_Procedures_Functions_Triggers/, test results |

---

**KẾT THÚC TÀI LIỆU – Programmability Design**