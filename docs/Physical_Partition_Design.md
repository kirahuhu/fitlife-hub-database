# Physical Partition Design — FitLife Hub

> Dự án: FitLife Hub – Advanced Database Project  
> Môn học: CSC12002 – Cơ sở dữ liệu nâng cao  
> Mã số đồ án: 2627.ADB.01  
> DBMS: Microsoft SQL Server 2022 Developer  
> Trạng thái: **FINALIZED** – Sẵn sàng cho giai đoạn code SQL triển khai  

---

## 1. NGUYÊN TẮC PHÂN VÙNG (§9.1)

Phân vùng **CHỈ** áp dụng cho các bảng thỏa mãn:

| Tiêu chí | Mô tả |
|----------|-------|
| Kích thước dữ liệu | > 70.000 dòng và tăng liên tục theo thời gian |
| Truy vấn theo thời gian | Nhiều truy vấn lọc theo cột ngày giờ |
| Cần quản lý dữ liệu cũ | Muốn archive hoặc phân phối dữ liệu cũ thành các phân vùng riêng |
| Tác động hiệu năng | Truy vấn trên toàn bảng đang chậm do dữ liệu lớn |

**Không** phân vùng tất cả bảng một cách máy móc.

---

## 2. PHÂN TÍCH TỪNG BẢNG (§9.2)

| Bảng | Dữ liệu tăng trưởng lớn? | Có cột thời gian? | Cần phân vùng? | Lý do |
|------|------------------------|------------------|---------------|-------|
| **CHECKIN** | **Có** (>300.000 dòng/tháng) | **Có (TGVao)** | **CÓ** | Vấn đề hiệu năng #1 & #3 trong đề cương |
| **HOADON** | Có (tăng theo ngày) | Có (NgayLap) | **ĐỀ XUẤT** | Dữ liệu giao dịch hàng ngày, báo cáo doanh thu theo tháng |
| **CHITIETBANHANG** | Có (liên kết HOADON) | Không trực tiếp | Không | Truy vấn qua MaHD, không lọc theo thời gian trực tiếp |
| **DANGKYGOI** | Trung bình | Có (NgayBD, NgayHetHan) | **ĐỀ XUẤT** | Dữ liệu lịch sử đăng ký gói |
| **LICHHENPT** | Trung bình | Có (NgayGioTap) | **ĐỀ XUẤT** | Dữ liệu lịch hẹn PT theo thời gian |
| **LOYALTY_HISTORY** (nếu có) | Có | Có (NgayThayDoi) | **ĐỀ XUẤT** | Lịch sử biến động điểm, tăng theo thời gian |
| **LICHSU_KHO** (nếu có) | Có | Có (NgayGiaoDich) | **ĐỀ XUẤT** | Lịch sử kho, tăng theo thời gian |
| Các bảng khác | Không hoặc thấp | Không hoặc ít | Không | Dữ liệu danh mục, tham chiếu, ít thay đổi |

---

## 3. THIẾT KẾ PHÂN VÙNG CHECKIN (ĐÃ CHỐT – PHƯƠNG ÁN A) (§9.3)

### 3.1 Thông số kỹ thuật

| Thuộc tính | Giá trị |
|------------|---------|
| **Cột phân vùng** | TGVao (DATETIME2) |
| **Granularity** | Theo tháng (mỗi partition = 1 tháng) |
| **Partition Function** | `PF_CheckIn_ByMonth` (RANGE RIGHT) |
| **Partition Scheme** | `PS_CheckIn_ByMonth` (ALL TO [PRIMARY]) |
| **Boundary Values** | 13 boundary: `2026-01-01` .. `2027-01-01` |
| **Partition Count** | 14 (boundary + 1) |
| **Filegroup** | PRIMARY (tất cả) |

### 3.2 Phân tích lựa chọn Granularity

| Granularity | Ưu điểm | Nhược điểm | Quyết định |
|-------------|---------|------------|------------|
| **Tháng** (đã chọn) | Phù hợp >300k dòng/tháng; mỗi partition quản lý được; dễ mở rộng hàng tháng | Nhiều partition hơn quý/năm | ✅ **Đã chọn** |
| Quý | Ít partition hơn | Partition lớn hơn; kém hiệu quả partition elimination cho truy vấn ngắn hạn | ❌ |
| Năm | Rất ít partition | Quá ít partition, không tối ưu quản lý dữ liệu tháng | ❌ |

### 3.3 Boundary Dates (13 boundary → 14 partition)

| Partition # | Range (RANGE RIGHT) | Mô tả |
|-------------|---------------------|-------|
| 1 | `(-∞, 2026-01-01)` | Dữ liệu trước 2026 (nếu có) |
| 2 | `[2026-01-01, 2026-02-01)` | Tháng 1/2026 |
| 3 | `[2026-02-01, 2026-03-01)` | Tháng 2/2026 |
| ... | ... | ... |
| 13 | `[2026-12-01, 2027-01-01)` | Tháng 12/2026 |
| 14 | `[2027-01-01, +∞)` | **Partition tương lai** – chứa dữ liệu 2027+ |

### 3.4 Partition Elimination

| Truy vấn | Có Eliminate? | Giải thích |
|----------|---------------|------------|
| `WHERE TGVao >= '2026-06-01' AND TGVao < '2026-07-01'` | **CÓ** | Chỉ quét partition 7 (tháng 6/2026) |
| `WHERE TGVao >= '2026-01-01'` | **CÓ** | Bỏ qua partition 1 (trước 2026) |
| `WHERE MaCheckIn = 12345` | **KHÔNG** | Không lọc TGVao → quét toàn bộ 14 partition |
| `WHERE MaHV = 'HV0001'` | **KHÔNG** | Không lọc TGVao → quét toàn bộ |

### 3.5 Ảnh hưởng đến Unique Index (Quan trọng)

| Index | Chứa TGVao? | Có thể Partitioned? | Thực tế |
|-------|-------------|---------------------|---------|
| PK_CHECKIN (MaCheckIn) | **KHÔNG** | **KHÔNG** (unique nonclustered không chứa cột partition) | **Nonpartitioned** (nonaligned) |
| CI_CHECKIN_TGVao (TGVao) | **CÓ** | **CÓ** (clustered non-unique) | **Partitioned Aligned** |
| IX_CHECKIN_UQ_MaHV_TGVao (MaHV, TGVao) | **CÓ** | **CÓ** (unique nonclustered chứa cột partition) | **Partitioned Aligned** |
| IX_CHECKIN_HV (MaHV) | KHÔNG | KHÔNG (nếu nonaligned) | **Engine tự aligned** (deviation) |
| IX_CHECKIN_CNVao (MaCN, TGVao) | CÓ | CÓ (nếu aligned) | **Engine tự aligned** (deviation) |
| IX_CHECKIN_ChuaRa (MaCN, TGVao) | CÓ | CÓ (nếu aligned) | **Engine tự aligned** (deviation) |

**Quy tắc:** Mọi unique index trên bảng partitioned **PHẢI** chứa cột partition trong key columns. PK MaCheckIn không chứa TGVao → **bắt buộc nonpartitioned**.

### 3.6 Mở rộng Partition trong Tương Lai

```sql
-- Thêm partition cho tháng tới (ví dụ trước 2027-02-01 thêm boundary 2027-02-01)
-- Tạo partition rỗng cho 01/2027: [2027-01-01, 2027-02-01)

ALTER PARTITION SCHEME PS_CheckIn_ByMonth NEXT USED [PRIMARY];
ALTER PARTITION FUNCTION PF_CheckIn_ByMonth() SPLIT RANGE ('2027-02-01');
```

**Quy trình an toàn (Maintenance_Partition_CheckIn.sql):**
1. Kiểm tra boundary đã tồn tại (`sys.partition_range_values`) – đã có thì THROW, không split trùng
2. Kiểm tra filegroup `[PRIMARY]` tồn tại + ONLINE, database ONLINE
3. Liệt kê các partition scheme/index dùng chung PF (SPLIT ảnh hưởng tất cả)
4. Trước **MỖI** SPLIT chạy `ALTER PARTITION SCHEME ... NEXT USED [PRIMARY]`
5. SPLIT thủ công, mặc định OFF (`@do_split = 0`), chỉ chạy khi operator xác nhận trong khung bảo trì có backup
6. **KHÔNG** tự động MERGE/DROP Partition Function/Scheme

**Rủi ro SPLIT partition đã có dữ liệu:** Tốn I/O/log, có thể blocking/lock lâu; cần khung bảo trì + backup + theo dõi log/blocking.

---

## 4. THIẾT KẾ PHÂN VÙNG CÁC BẢNG KHÁC (ĐỀ XUẤT – CHỜ DUYỆT) (§9.4)

### 4.1 HOADON

| Thuộc tính | Giá trị |
|------------|---------|
| Lý do | Dữ liệu giao dịch hàng ngày, báo cáo doanh thu theo tháng |
| Cột phân vùng | NgayLap (DATETIME2) |
| Granularity | Theo tháng |
| Partition Elimination | Hỗ trợ truy vấn doanh thu theo tháng, quý, năm |
| Unique Index impact | PK MaHD không chứa NgayLap → nếu unique partitioned phải chứa NgayLap. Đề xuất: PK nonpartitioned unique nonclustered. |
| Trạng thái | **ĐỀ XUẤT – CHỜ NHÓM XÁC NHẬN** |

### 4.2 DANGKYGOI

| Thuộc tính | Giá trị |
|------------|---------|
| Lý do | Dữ liệu lịch sử đăng ký gói tăng theo thời gian |
| Cột phân vùng | NgayBD (DATE) hoặc NgayHetHan (DATE) |
| Granularity | Theo tháng |
| Partition Elimination | Hỗ trợ truy vấn đăng ký trong khoảng thời gian, gói hết hạn theo tháng |
| Trạng thái | **ĐỀ XUẤT – CHỜ NHÓM XÁC NHẬN** |

### 4.3 LICHHENPT

| Thuộc tính | Giá trị |
|------------|---------|
| Lý do | Dữ liệu lịch hẹn PT theo thời gian |
| Cột phân vùng | NgayGioTap (DATETIME2) |
| Granularity | Theo tháng |
| Partition Elimination | Hỗ trợ tra cứu lịch hẹn trong khoảng thời gian |
| Trạng thái | **ĐỀ XUẤT – CHỜ NHÓM XÁC NHẬN** |

### 4.4 Các bảng lịch sử (nếu được phê duyệt)

| Bảng | Cột phân vùng | Granularity | Trạng thái |
|------|--------------|-------------|------------|
| LOYALTY_HISTORY | NgayThayDoi | Tháng | CHỜ NHÓM XÁC NHẬN |
| LICHSU_KHO | NgayGiaoDich | Tháng | CHỜ NHÓM XÁC NHẬN |
| LUONG_HISTORY | NgayApDung | Tháng | CHỜ NHÓM XÁC NHẬN |

---

## 5. FILE TRIỂN KHAI LIÊN QUAN

| File | Mục đích | Trạng thái |
|------|----------|------------|
| `sql/03_Indexes_Partitions/01_Partitioning_CheckIn.sql` | Tạo PF/PS CheckIn | COMPLETE (executed) |
| `sql/03_Indexes_Partitions/Maintenance_Partition_CheckIn.sql` | Logic bảo trì partition hàng tháng (file riêng, KHÔNG gộp vào luồng 1-7) | COMPLETE (source ready) |
| `sql/03_Indexes_Partitions/05_VerifySchema.sql` | Xác minh partition metadata | COMPLETE (executed) |

---

## 6. KIỂM THỬ PARTITION

| Test Case | Mô tả | Expected |
|-----------|-------|----------|
| TC-PT-01 | Kiểm tra PF tồn tại, RANGE RIGHT, 13 boundary | PASS |
| TC-PT-02 | Kiểm tra PS gắn đúng PF, 14 partition, ALL TO PRIMARY | PASS |
| TC-PT-03 | Insert dữ liệu tháng 6/2026 → chỉ ghi partition 7 | PASS |
| TC-PT-04 | Query `WHERE TGVao BETWEEN '2026-06-01' AND '2026-06-30'` → chỉ scan 1 partition | PASS |
| TC-PT-05 | Query không lọc TGVao (ví dụ `WHERE MaCheckIn = 123`) → scan 14 partition | PASS (expected) |
| TC-PT-06 | SPLIT boundary mới trước khi tháng bắt đầu → partition rỗng sẵn sàng | PASS (manual) |
| TC-PT-06 | SPLIT trùng boundary → THROW 50002 | PASS |
| TC-PT-07 | PK_CHECKIN nonpartitioned (data_space = 1) | PASS |
| TC-PT-08 | CI_CHECKIN_TGVao partitioned aligned (data_space = PS) | PASS |
| TC-PT-09 | IX_CHECKIN_UQ_MaHV_TGVao partitioned aligned | PASS |
| TC-PT-10 | 3 index deviation (IX_CHECKIN_HV, IX_CHECKIN_CNVao, IX_CHECKIN_ChuaRa) → engine tự aligned | DOCUMENTED |

---

## 7. QUY TẮC TRIỂN KHAI PARTITION

1. **Chỉ CHECKIN** được phân vùng trong phạm vi bắt buộc (đã chốt).
2. **HOADON, DANGKYGOI, LICHHENPT** chỉ triển khai khi nhóm phê duyệt.
3. **KHÔNG** tự động MERGE/DROP Partition Function/Scheme.
4. **KHÔNG** triển khai Partition Switching (đề cương không bắt buộc).
5. Boundary được thêm **TRƯỚC** khi tháng mới bắt đầu (ví dụ trước 2027-01-01 thêm 2027-02-01).
6. File bảo trì (`Maintenance_Partition_CheckIn.sql`) tách riêng, không gộp vào luồng triển khai 1-7.
7. Mọi thay đổi partition phải có backup và chạy trong khung bảo trì.

---

## 7. LỊCH SỬ THAY ĐỔI

| Phiên bản | Ngày | Người tạo | Mô tả |
|-----------|------|-----------|-------|
| 1.0 | 2026-12-17 | AI Agent | Tạo từ Physical Design Specification §9, 01_Partitioning_CheckIn.sql, Maintenance_Partition_CheckIn.sql |

---

**KẾT THÚC TÀI LIỆU – Physical Partition Design**