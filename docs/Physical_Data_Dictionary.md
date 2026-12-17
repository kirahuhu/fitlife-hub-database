# Physical Data Dictionary — FitLife Hub

> Dự án: FitLife Hub – Advanced Database Project  
> Môn học: CSC12002 – Cơ sở dữ liệu nâng cao  
> Mã số đồ án: 2627.ADB.01  
> DBMS: Microsoft SQL Server 2022 Developer  
> Trạng thái: **FINALIZED** – Sẵn sàng cho giai đoạn code SQL triển khai  

---

## 1. MỤC LỤC

1. [Tổng quan 16 bảng](#2-tổng-quan-16-bảng)
2. [Data Dictionary chi tiết từng bảng](#3-data-dictionary-chi-tiết-từng-bảng)
   - [3.1 HOIVIEN](#31-hoivien)
   - [3.2 DANGKYGOI](#32-dangkygoi)
   - [3.3 CHECKIN](#33-checkin)
   - [3.4 LICHHENPT](#34-lichhenpt)
   - [3.5 HOADON](#35-hoadon)
   - [3.6 CHITIETBANHANG](#36-chitietbanhang)
   - [3.7 SANPHAM](#37-sanpham)
   - [3.8 TONKHO](#38-tonkho)
   - [3.9 CHINHANH](#39-chinhanh)
   - [3.10 CHINHANH_TIENICH](#310-chinhanh_tienich)
   - [3.11 GOIDICHVU](#311-goidichvu)
   - [3.12 GOIPT](#312-goipt)
   - [3.13 NHANVIEN](#313-nhanvien)
   - [3.14 HLV](#314-hlv)
   - [3.15 QUANLYCN](#315-quanlycn)
   - [3.16 CONGTAC](#316-congtac)
3. [Schema Contract (Hợp đồng lược đồ)](#4-schema-contract-hợp-đồng-lược-đồ)
4. [Bảng bổ sung chờ duyệt](#5-bảng-bổ-sung-chờ-duyệt)

---

## 2. TỔNG QUAN 16 BẢNG

| STT | Bảng | Mảng nghiệp vụ | PK | Loại PK | Partition |
|-----|------|----------------|----|---------|-----------|
| 1 | HOIVIEN | Hội viên | MaHV | CLUSTERED | Không |
| 2 | DANGKYGOI | Hội viên | MaDKG | CLUSTERED | Không |
| 3 | CHECKIN | Hội viên | MaCheckIn | NONCLUSTERED (nonpartitioned) | Có (TGVao) |
| 4 | LICHHENPT | Hội viên | MaLH | CLUSTERED | Không |
| 5 | HOADON | Bán hàng | MaHD | CLUSTERED | Không |
| 6 | CHITIETBANHANG | Bán hàng | MaCTBH | CLUSTERED | Không |
| 7 | SANPHAM | Bán hàng | MaSP | CLUSTERED | Không |
| 8 | TONKHO | Bán hàng | (MaCN, MaSP) | CLUSTERED | Không |
| 9 | CHINHANH | Chi nhánh | MaCN | CLUSTERED | Không |
| 10 | CHINHANH_TIENICH | Chi nhánh | (MaCN, TienIch) | CLUSTERED | Không |
| 11 | GOIDICHVU | Danh mục | MaGoi | CLUSTERED | Không |
| 12 | GOIPT | Danh mục | MaGoi | CLUSTERED | Không |
| 13 | NHANVIEN | Nhân sự | MaNV | CLUSTERED | Không |
| 14 | HLV | Nhân sự | MaNV | CLUSTERED | Không |
| 15 | QUANLYCN | Nhân sự | MaNV | CLUSTERED | Không |
| 16 | CONGTAC | Nhân sự | (MaNV, MaCN, NgayBD) | CLUSTERED | Không |

**Lưu ý quan trọng:** CHECKIN là ngoại lệ – PK `MaCheckIn` là **NONCLUSTERED nonpartitioned** (theo Phương án A). Clustered Index là `IX_CHECKIN_TGVao` non-unique partitioned theo `TGVao`.

---

## 3. DATA DICTIONARY CHI TIẾT TỪNG BẢNG

### 3.1 HOIVIEN

| Column | SQL Type | Length/Precision | Nullable | Default | Key | Constraint | Ý nghĩa nghiệp vụ | RB liên quan |
|--------|----------|------------------|----------|---------|-----|------------|-------------------|--------------|
| MaHV | CHAR | 10 | NOT NULL | | PK | | Mã hội viên | RB01 |
| HoTen | NVARCHAR | 100 | NOT NULL | | | CK_HOIVIEN_HoTen_NotEmpty | Họ tên hội viên | RB01 |
| SoDT | VARCHAR | 10 | NOT NULL | | UK | CK_HOIVIEN_SoDT_Format | SĐT (10 chữ số) | RB01, RB02 |
| Email | VARCHAR | 100 | NULL | | | CK_HOIVIEN_Email_Format | Email liên hệ | - |
| CCCD | CHAR | 12 | NOT NULL | | UK | CK_HOIVIEN_CCCD_Format | Căn cước (12 chữ số) | RB02 |
| GioiTinh | NVARCHAR | 5 | NULL | | | CK_HOIVIEN_GioiTinh | Giới tính (Nam/Nữ/Khác) | - |
| NgaySinh | DATE | | NOT NULL | | | CK_HOIVIEN_NgaySinh | Ngày sinh | - |
| NgayDangKy | DATE | | NOT NULL | GETDATE() | | | Ngày đăng ký hồ sơ | - |
| TrangThai | NVARCHAR | 20 | NOT NULL | N'Đang hoạt động' | | CK_HOIVIEN_TrangThai | Trạng thái hồ sơ | - |
| MaThe | VARCHAR | 20 | NOT NULL | | UK | CK_HOIVIEN_MaThe_NotEmpty | Mã thẻ check-in | RB01, RB02 |
| HangTV | VARCHAR | 10 | NOT NULL | | | CK_HOIVIEN_HangTV | Hạng TV (Silver/Gold/Platinum) | RB03, RB04, RB06 |
| DiemLoyalty | INT | | NOT NULL | 0 | | ≥ 0 | Số dư điểm tích lũy | RB04, RB05 |
| ChiTieuNam | DECIMAL | (15,0) | NOT NULL | 0 | | ≥ 0 | Tổng chi tiêu kỳ 12 tháng | RB04, RB06 |

**Indexes:** PK_HOIVIEN (CLUSTERED, MaHV), UK_HOIVIEN_SoDT (SoDT INCLUDE MaHV,HoTen,HangTV), UK_HOIVIEN_CCCD (CCCD INCLUDE MaHV), UK_HOIVIEN_MaThe (MaThe INCLUDE MaHV), IX_HOIVIEN_HangTV (HangTV INCLUDE MaHV,DiemLoyalty,ChiTieuNam)

---

### 3.2 DANGKYGOI

| Column | SQL Type | Length/Precision | Nullable | Default | Key | Constraint | Ý nghĩa nghiệp vụ | RB liên quan |
|--------|----------|------------------|----------|---------|-----|------------|-------------------|--------------|
| MaDKG | CHAR | 10 | NOT NULL | | PK | | Mã đăng ký gói | RB23 |
| MaHV | CHAR | 10 | NOT NULL | | FK | FK_DANGKYGOI_HOIVIEN | Hội viên đăng ký | - |
| MaGoi | CHAR | 10 | NOT NULL | | FK | FK_DANGKYGOI_GOIDICHVU | Gói dịch vụ được mua | - |
| MaHD | CHAR | 10 | NOT NULL | | FK | FK_DANGKYGOI_HOADON | Hóa đơn thanh toán | - |
| NgayBD | DATE | | NOT NULL | | | | Ngày bắt đầu hiệu lực | RB23 |
| NgayHetHan | DATE | | NOT NULL | | | CK_DANGKYGOI_Ngay | Ngày hết hạn | RB23, RB24 |
| SoBuoiConLai | INT | | NULL | | | CK_DANGKYGOI_SoBuoiConLai | Số buổi PT còn lại | RB23, RB30 |
| GiaBan | DECIMAL | (12,0) | NOT NULL | | | CK_DANGKYGOI_GiaBan | Giá bán tại thời điểm đăng ký | RB20 |
| TrangThai | NVARCHAR | 20 | NOT NULL | N'Chưa kích hoạt' | | CK_DANGKYGOI_TrangThai | Trạng thái sử dụng gói | RB23 |

**Indexes:** PK_DANGKYGOI (CLUSTERED, MaDKG), IX_DANGKYGOI_HV (MaHV INCLUDE MaGoi,NgayBD,NgayHetHan,TrangThai,SoBuoiConLai), IX_DANGKYGOI_Goi (MaGoi,NgayBD,NgayHetHan INCLUDE MaHV,TrangThai,SoBuoiConLai), IX_DANGKYGOI_TrangThai (TrangThai INCLUDE MaHV,MaGoi WHERE TrangThai = N'Đang hoạt động')

**FK References:** MaHV → HOIVIEN, MaGoi → GOIDICHVU, MaHD → HOADON

---

### 3.3 CHECKIN

| Column | SQL Type | Length/Precision | Nullable | Default | Key | Constraint | Ý nghĩa nghiệp vụ | RB liên quan |
|--------|----------|------------------|----------|---------|-----|------------|-------------------|--------------|
| MaCheckIn | BIGINT | | NOT NULL | IDENTITY(1,1) | PK | PK_CHECKIN (NONCLUSTERED) | Mã lượt check-in | RB33 |
| MaHV | CHAR | 10 | NOT NULL | | FK | FK_CHECKIN_HOIVIEN | Hội viên ra/vào | RB32, RB33 |
| MaCN | CHAR | 5 | NOT NULL | | FK | FK_CHECKIN_CHINHANH | Chi nhánh phát sinh lượt vào | RB32, RB33 |
| TGVao | DATETIME2 | | NOT NULL | | | | Thời điểm vào | RB34 |
| TGRa | DATETIME2 | | NULL | | | CK_CHECKIN_TGRa | Thời điểm ra | RB34 |
| CuaKiemSoat | VARCHAR | 10 | NOT NULL | | | | Cửa kiểm soát ghi nhận lượt vào | RB33 |

**Partition:** PF_CheckIn_ByMonth / PS_CheckIn_ByMonth (RANGE RIGHT, DATETIME2 trên TGVao, 13 boundary 2026-01-01..2027-01-01, 14 partition, PRIMARY)

**Indexes:**
- PK_CHECKIN (NONCLUSTERED, MaCheckIn) – **nonpartitioned**
- IX_CHECKIN_TGVao (CLUSTERED, non-unique, TGVao) – **partitioned aligned**
- IX_CHECKIN_UQ_MaHV_TGVao (UNIQUE NONCLUSTERED, MaHV, TGVao) – **partitioned aligned**
- IX_CHECKIN_HV (NONCLUSTERED, MaHV INCLUDE MaCN,TGVao,TGRa) – **nonaligned** (đề xuất; hiện engine tự aligned)
- IX_CHECKIN_CNVao (NONCLUSTERED, MaCN, TGVao INCLUDE MaHV,TGRa,CuaKiemSoat) – **nonaligned**
- IX_CHECKIN_ChuaRa (NONCLUSTERED filtered, MaCN, TGVao INCLUDE MaHV,CuaKiemSoat WHERE TGRa IS NULL) – **nonaligned**

**FK References:** MaHV → HOIVIEN, MaCN → CHINHANH

---

### 3.4 LICHHENPT

| Column | SQL Type | Length/Precision | Nullable | Default | Key | Constraint | Ý nghĩa nghiệp vụ | RB liên quan |
|--------|----------|------------------|----------|---------|-----|------------|-------------------|--------------|
| MaLH | CHAR | 10 | NOT NULL | | PK | | Mã lịch hẹn | RB25 |
| MaDKG | CHAR | 10 | NOT NULL | | FK | FK_LICHHENPT_DANGKYGOI | Đăng ký gói PT dùng cho buổi tập | RB23, RB26 |
| MaPT | CHAR | 10 | NOT NULL | | FK | FK_LICHHENPT_HLV | Huấn luyện viên phụ trách | RB27 |
| MaCN | CHAR | 5 | NOT NULL | | FK | FK_LICHHENPT_CHINHANH | Chi nhánh diễn ra buổi tập | RB27 |
| NgayGioTap | DATETIME2 | | NOT NULL | | | | Ngày giờ bắt đầu buổi tập | RB28 |
| TrangThai | NVARCHAR | 20 | NOT NULL | N'Đã đặt' | | CK_LICHHENPT_TrangThai | Trạng thái lịch hẹn | RB25, RB29 |
| DiemDanhGia | TINYINT | | NULL | | | CK_LICHHENPT_DiemDanhGia, CK_LICHHENPT_DiemDanhGia_KhiHoanThanh | Điểm đánh giá buổi tập | RB31 |

**Indexes:** PK_LICHHENPT (CLUSTERED, MaLH), IX_LICHHENPT_DKG (MaDKG INCLUDE MaPT,MaCN,NgayGioTap,TrangThai), IX_LICHHENPT_PT (MaPT, NgayGioTap INCLUDE MaCN,TrangThai WHERE TrangThai <> N'Hủy'), IX_LICHHENPT_CN (MaCN, NgayGioTap INCLUDE MaPT,TrangThai)

**FK References:** MaDKG → DANGKYGOI, MaPT → HLV(MaNV), MaCN → CHINHANH

---

### 3.5 HOADON

| Column | SQL Type | Length/Precision | Nullable | Default | Key | Constraint | Ý nghĩa nghiệp vụ | RB liên quan |
|--------|----------|------------------|----------|---------|-----|------------|-------------------|--------------|
| MaHD | CHAR | 10 | NOT NULL | | PK | | Mã hóa đơn | RB17 |
| MaHV | CHAR | 10 | NOT NULL | | FK | FK_HOADON_HOIVIEN | Hội viên mua hàng | RB17 |
| MaNV | CHAR | 10 | NOT NULL | | FK | FK_HOADON_NHANVIEN | Nhân viên lập hóa đơn | RB17 |
| MaCN | CHAR | 5 | NOT NULL | | FK | FK_HOADON_CHINHANH | Chi nhánh phát sinh giao dịch | RB17 |
| NgayLap | DATETIME2 | | NOT NULL | | | | Thời điểm lập hóa đơn | - |
| GiamGia | DECIMAL | (12,0) | NOT NULL | 0 | | CK_HOADON_GiamGia | Số tiền được giảm | RB21 |
| HinhThucTT | NVARCHAR | 20 | NULL | | | CK_HOADON_HinhThucTT, CK_HOADON_HinhThucTT_KhiThanhToan | Hình thức thanh toán | RB18 |
| TongTien | DECIMAL | (15,0) | NOT NULL | | | CK_HOADON_TongTien | Số tiền phải trả sau giảm | RB21 |
| TrangThai | NVARCHAR | 20 | NOT NULL | N'Chờ thanh toán' | | CK_HOADON_TrangThai | Trạng thái hóa đơn | RB19 |
| DaTruKho | BIT | | NOT NULL | 0 | | CK_HOADON_DaTruKho | Đánh dấu đã trừ tồn kho | RB15 |

**Indexes:** PK_HOADON (CLUSTERED, MaHD), IX_HOADON_HV (MaHV INCLUDE NgayLap,TongTien,TrangThai), IX_HOADON_NgayLap (NgayLap INCLUDE MaHD,TongTien,TrangThai,MaCN), IX_HOADON_TrangThai (TrangThai INCLUDE MaHD,NgayLap WHERE TrangThai = N'Đã thanh toán')

**FK References:** MaHV → HOIVIEN, MaNV → NHANVIEN, MaCN → CHINHANH

---

### 3.6 CHITIETBANHANG

| Column | SQL Type | Length/Precision | Nullable | Default | Key | Constraint | Ý nghĩa nghiệp vụ | RB liên quan |
|--------|----------|------------------|----------|---------|-----|------------|-------------------|--------------|
| MaCTBH | BIGINT | | NOT NULL | IDENTITY(1,1) | PK | | Mã dòng chi tiết bán hàng | RB22 |
| MaHD | CHAR | 10 | NOT NULL | | FK | FK_CTBH_HOADON | Hóa đơn chứa dòng chi tiết | RB22 |
| MaSP | CHAR | 10 | NULL | | FK | FK_CTBH_SANPHAM | Sản phẩm bán lẻ | RB22 |
| MaGoi | CHAR | 10 | NULL | | FK | FK_CTBH_GOIDICHVU | Gói dịch vụ được bán | RB22 |
| SoLuong | INT | | NOT NULL | | | CK_CTBH_SoLuong | Số lượng | RB22 |
| DonGia | DECIMAL | (12,0) | NOT NULL | | | CK_CTBH_DonGia | Đơn giá tại thời điểm bán | RB20, RB22 |

**Indexes:** PK_CHITIETBANHANG (CLUSTERED, MaCTBH), IX_CTBH_HD (MaHD INCLUDE MaSP,MaGoi,SoLuong,DonGia), IX_CTBH_SP (MaSP INCLUDE MaHD,SoLuong,DonGia), IX_CTBH_Goi (MaGoi INCLUDE MaHD,SoLuong,DonGia)

**FK References:** MaHD → HOADON, MaSP → SANPHAM, MaGoi → GOIDICHVU

**XOR Constraint:** CK_CTBH_XOR – Mỗi dòng đúng một trong MaSP, MaGoi khác NULL

---

### 3.7 SANPHAM

| Column | SQL Type | Length/Precision | Nullable | Default | Key | Constraint | Ý nghĩa nghiệp vụ | RB liên quan |
|--------|----------|------------------|----------|---------|-----|------------|-------------------|--------------|
| MaSP | CHAR | 10 | NOT NULL | | PK | | Mã sản phẩm | RB11 |
| TenSP | NVARCHAR | 100 | NOT NULL | | | | Tên sản phẩm | RB11 |
| LoaiSP | NVARCHAR | 50 | NOT NULL | | | | Loại sản phẩm | RB11 |
| GiaBan | DECIMAL | (12,0) | NOT NULL | | | CK_SANPHAM_GiaBan | Giá bán hiện hành | RB11 |
| TrangThaiKD | NVARCHAR | 20 | NOT NULL | N'Đang kinh doanh' | | CK_SANPHAM_TrangThaiKD | Trạng thái kinh doanh | RB12 |

**Indexes:** PK_SANPHAM (CLUSTERED, MaSP), IX_SANPHAM_Loai (LoaiSP INCLUDE TenSP,GiaBan,TrangThaiKD)

---

### 3.8 TONKHO

| Column | SQL Type | Length/Precision | Nullable | Default | Key | Constraint | Ý nghĩa nghiệp vụ | RB liên quan |
|--------|----------|------------------|----------|---------|-----|------------|-------------------|--------------|
| MaCN | CHAR | 5 | NOT NULL | | PK, FK | FK_TONKHO_CHINHANH | Chi nhánh giữ hàng | - |
| MaSP | CHAR | 10 | NOT NULL | | PK, FK | FK_TONKHO_SANPHAM | Sản phẩm tồn kho | - |
| SoLuongTon | INT | | NOT NULL | | | CK_TONKHO_SoLuongTon | Số lượng tồn hiện tại | RB13, RB16 |
| NguongTonToiThieu | INT | | NOT NULL | | | CK_TONKHO_Nguong | Ngưỡng tồn tối thiểu cảnh báo | RB16 |
| DaCanhBaoTonThap | BIT | | NOT NULL | 0 | | | Đã gửi cảnh báo tồn thấp | RB16 |

**Indexes:** PK_TONKHO (CLUSTERED, MaCN, MaSP), IX_TONKHO_SoLuong (SoLuongTon INCLUDE NguongTonToiThieu) – **index thường, KHÔNG filtered** (predicate 2 cột không hợp lệ trong filtered index), IX_TONKHO_MaCN (MaCN INCLUDE MaSP, SoLuongTon)

**FK References:** MaCN → CHINHANH, MaSP → SANPHAM

**Lưu ý:** IX_TONKHO_SoLuong cần benchmark – chưa khẳng định chắc chắn tối ưu cho truy vấn cảnh báo tồn thấp.

---

### 3.9 CHINHANH

| Column | SQL Type | Length/Precision | Nullable | Default | Key | Constraint | Ý nghĩa nghiệp vụ | RB liên quan |
|--------|----------|------------------|----------|---------|-----|------------|-------------------|--------------|
| MaCN | CHAR | 5 | NOT NULL | | PK | | Mã chi nhánh | RB07 |
| TenCN | NVARCHAR | 100 | NOT NULL | | | CK_CHINHANH_TenCN_NotEmpty | Tên chi nhánh | RB07 |
| DiaChi | NVARCHAR | 200 | NOT NULL | | | CK_CHINHANH_DiaChi_NotEmpty | Địa chỉ chi nhánh | RB07 |
| SoDT | VARCHAR | 10 | NOT NULL | | | CK_CHINHANH_SoDT_Format | SĐT chi nhánh (10 chữ số) | RB07 |
| GioMo | TIME | | NOT NULL | | | | Giờ mở cửa | RB07 |
| GioDong | TIME | | NOT NULL | | | CK_CHINHANH_Gio | Giờ đóng cửa | RB07 |
| TrangThai | NVARCHAR | 20 | NOT NULL | | | CK_CHINHANH_TrangThai | Trạng thái hoạt động | RB07 |

**Indexes:** PK_CHINHANH (CLUSTERED, MaCN)

---

### 3.10 CHINHANH_TIENICH

| Column | SQL Type | Length/Precision | Nullable | Default | Key | Constraint | Ý nghĩa nghiệp vụ | RB liên quan |
|--------|----------|------------------|----------|---------|-----|------------|-------------------|--------------|
| MaCN | CHAR | 5 | NOT NULL | | PK, FK | FK_CHINHANH_TIENICH_CHINHANH | Chi nhánh cung cấp tiện ích | RB08 |
| TienIch | NVARCHAR | 30 | NOT NULL | | PK | CK_CHINHANH_TIENICH_TienIch | Tên tiện ích | RB08 |
| TrangThai | NVARCHAR | 20 | NOT NULL | | | CK_CHINHANH_TIENICH_TrangThai | Trạng thái cung cấp | RB08 |

**Indexes:** PK_CHINHANH_TIENICH (CLUSTERED, MaCN, TienIch)

**FK References:** MaCN → CHINHANH

---

### 3.11 GOIDICHVU

| Column | SQL Type | Length/Precision | Nullable | Default | Key | Constraint | Ý nghĩa nghiệp vụ | RB liên quan |
|--------|----------|------------------|----------|---------|-----|------------|-------------------|--------------|
| MaGoi | CHAR | 10 | NOT NULL | | PK | | Mã gói dịch vụ | RB09 |
| TenGoi | NVARCHAR | 100 | NOT NULL | | | | Tên gói | RB09 |
| LoaiGoi | NVARCHAR | 20 | NOT NULL | | | CK_GOIDICHVU_LoaiGoi | Loại gói | RB09 |
| ThoiHan | INT | | NOT NULL | | | CK_GOIDICHVU_ThoiHan | Thời hạn sử dụng (ngày) | RB09 |
| GiaTien | DECIMAL | (12,0) | NOT NULL | | | CK_GOIDICHVU_GiaTien | Giá niêm yết hiện hành | RB09 |
| TrangThaiKD | NVARCHAR | 20 | NOT NULL | N'Đang kinh doanh' | | CK_GOIDICHVU_TrangThaiKD | Trạng thái kinh doanh | RB12 |

**Indexes:** PK_GOIDICHVU (CLUSTERED, MaGoi), IX_GOIDICHVU_Loai (LoaiGoi INCLUDE TenGoi,GiaTien,TrangThaiKD), IX_GOIDICHVU_TrangThai (TrangThaiKD INCLUDE MaGoi,TenGoi WHERE TrangThaiKD = N'Đang kinh doanh')

---

### 3.12 GOIPT

| Column | SQL Type | Length/Precision | Nullable | Default | Key | Constraint | Ý nghĩa nghiệp vụ | RB liên quan |
|--------|----------|------------------|----------|---------|-----|------------|-------------------|--------------|
| MaGoi | CHAR | 10 | NOT NULL | | PK, FK | FK_GOIPT_GOIDICHVU | Mã gói PT 1-1 | RB10 |
| SoBuoiPT | INT | | NOT NULL | | | CK_GOIPT_SoBuoiPT | Số buổi PT của gói | RB10 |

**Indexes:** PK_GOIPT (CLUSTERED, MaGoi)

**FK References:** MaGoi → GOIDICHVU

**Lưu ý:** Chỉ gói có LoaiGoi = PT 1-1 mới có dòng trong GOIPT (RB10). GOIPT là quan hệ chuyên biệt hóa của GOIDICHVU.

---

### 3.13 NHANVIEN

| Column | SQL Type | Length/Precision | Nullable | Default | Key | Constraint | Ý nghĩa nghiệp vụ | RB liên quan |
|--------|----------|------------------|----------|---------|-----|------------|-------------------|--------------|
| MaNV | CHAR | 10 | NOT NULL | | PK | | Mã nhân viên | RB36 |
| HoTen | NVARCHAR | 100 | NOT NULL | | | | Họ tên nhân viên | RB36 |
| SoDT | VARCHAR | 10 | NOT NULL | | UK | | SĐT nhân viên (10 chữ số) | RB36 |
| ChucVu | NVARCHAR | 30 | NOT NULL | | | | Chức vụ (PT/Lễ tân/Quản lý/...) | RB36 |
| LuongCoBan | DECIMAL | (12,0) | NOT NULL | | | CK_NHANVIEN_Luong | Lương cơ bản | RB36 |

**Indexes:** PK_NHANVIEN (CLUSTERED, MaNV), UK_NHANVIEN_SoDT (SoDT INCLUDE MaNV,HoTen,ChucVu), IX_NHANVIEN_ChucVu (ChucVu INCLUDE MaNV,HoTen,LuongCoBan)

---

### 3.14 HLV

| Column | SQL Type | Length/Precision | Nullable | Default | Key | Constraint | Ý nghĩa nghiệp vụ | RB liên quan |
|--------|----------|------------------|----------|---------|-----|------------|-------------------|--------------|
| MaNV | CHAR | 10 | NOT NULL | | PK, FK | FK_HLV_NHANVIEN | Mã nhân viên là huấn luyện viên | - |
| ChuyenMon | NVARCHAR | 100 | NOT NULL | | | | Chuyên môn huấn luyện | - |
| TyLeHoaHong | DECIMAL | (5,2) | NOT NULL | | | CK_HLV_TyLeHoaHong | Tỷ lệ hoa hồng (%) | RB36 |

**Indexes:** PK_HLV (CLUSTERED, MaNV), IX_HLV_ChuyenMon (ChuyenMon INCLUDE MaNV,TyLeHoaHong)

**FK References:** MaNV → NHANVIEN

---

### 3.15 QUANLYCN

| Column | SQL Type | Length/Precision | Nullable | Default | Key | Constraint | Ý nghĩa nghiệp vụ | RB liên quan |
|--------|----------|------------------|----------|---------|-----|------------|-------------------|--------------|
| MaNV | CHAR | 10 | NOT NULL | | PK, FK | FK_QUANLYCN_NHANVIEN | Mã nhân viên quản lý | - |
| MaCN | CHAR | 5 | NOT NULL | | UK, FK | FK_QUANLYCN_CHINHANH | Chi nhánh được giao quản lý | - |

**Indexes:** PK_QUANLYCN (CLUSTERED, MaNV), UK_QUANLYCN_MaCN (MaCN INCLUDE MaNV)

**FK References:** MaNV → NHANVIEN, MaCN → CHINHANH

**Lưu ý:** QUANLYCN biểu diễn quan hệ một-một giữa nhân viên quản lý và chi nhánh (MaCN là UNIQUE).

---

### 3.16 CONGTAC

| Column | SQL Type | Length/Precision | Nullable | Default | Key | Constraint | Ý nghĩa nghiệp vụ | RB liên quan |
|--------|----------|------------------|----------|---------|-----|------------|-------------------|--------------|
| MaNV | CHAR | 10 | NOT NULL | | PK, FK | FK_CONGTAC_NHANVIEN | Nhân viên được phân công | RB37, RB38 |
| MaCN | CHAR | 5 | NOT NULL | | PK, FK | FK_CONGTAC_CHINHANH | Chi nhánh công tác | RB37, RB38 |
| NgayBD | DATE | | NOT NULL | | PK | | Ngày bắt đầu công tác | RB37 |
| NgayKT | DATE | | NULL | | | CK_CONGTAC_NgayKT | Ngày kết thúc công tác | RB37 |
| LoaiPhanCong | NVARCHAR | 20 | NOT NULL | | | CK_CONGTAC_LoaiPhanCong | Loại phân công (Chính/Kiêm nhiệm) | RB38 |

**Indexes:** PK_CONGTAC (CLUSTERED, MaNV, MaCN, NgayBD), IX_CONGTAC_NV_Ngay (MaNV, NgayBD INCLUDE MaCN,NgayKT,LoaiPhanCong), IX_CONGTAC_CN_Ngay (MaCN, NgayBD INCLUDE MaNV,NgayKT,LoaiPhanCong)

**FK References:** MaNV → NHANVIEN, MaCN → CHINHANH

---

## 4. SCHEMA CONTRACT (HỢP ĐỒNG LƯỢC ĐỒ)

Dưới đây là cấu trúc cuối cùng mà các file SQL triển khai phải tuân thủ. Mọi thay đổi so với bản này cần được ghi nhận trong Decision Log và có sự phê duyệt của nhóm.

### 4.1 Naming Conventions

| Object | Convention | Example |
|--------|------------|---------|
| Table | PascalCase, singular | `HOIVIEN`, `CHITIETBANHANG` |
| Column | PascalCase | `MaHV`, `NgayDangKy`, `TongTien` |
| Primary Key | `PK_<Table>` | `PK_HOIVIEN`, `PK_TONKHO` |
| Foreign Key | `FK_<Child>_<Parent>` | `FK_DANGKYGOI_HOIVIEN` |
| Unique Constraint | `UK_<Table>_<Column(s)>` | `UK_HOIVIEN_SoDT`, `UK_QUANLYCN_MaCN` |
| Check Constraint | `CK_<Table>_<Rule>` | `CK_HOIVIEN_HangTV`, `CK_CHECKIN_TGRa` |
| Default Constraint | (inline trong CREATE TABLE) | `DEFAULT 0`, `DEFAULT GETDATE()` |
| Nonclustered Index | `IX_<Table>_<Purpose>` | `IX_HOADON_HV`, `IX_CHECKIN_CNVao` |
| Unique Nonclustered Index | `IX_<Table>_UQ_<Columns>` | `IX_CHECKIN_UQ_MaHV_TGVao` |
| Clustered Index (non-PK) | `CI_<Table>_<Column>` | `CI_CHECKIN_TGVao` |
| Partition Function | `PF_<Table>_<Granularity>` | `PF_CheckIn_ByMonth` |
| Partition Scheme | `PS_<Table>_<Granularity>` | `PS_CheckIn_ByMonth` |
| Sequence | `Seq_<Purpose>` | `Seq_MaHD`, `Seq_MaDKG` |
| Table-Valued Parameter | `TTp_<Purpose>` | `TTp_ChiTietHoaDon` |
| Stored Procedure | `sp_<Action><Entity>` | `sp_LapHoaDon`, `sp_ThanhToanHoaDon` |
| Function | `fn_<Action>` | `fn_KiemTraQuyenCheckIn` |
| Trigger | `trg_<Table>_<Action>` | `trg_LICHHENPT_KhongTrungLich` |
| View | `vw_<Purpose>` | `vw_HoVien_GoiHieuLich` |

### 4.2 Data Type Standards

| Logical Type | SQL Server Type | Notes |
|--------------|-----------------|-------|
| Mã định danh lớn (MaHV, MaGoi, MaSP, MaHD, MaDKG, MaLH, MaNV) | CHAR(10) | Fixed length, NOT NULL |
| Mã chi nhánh (MaCN) | CHAR(5) | Fixed length, NOT NULL |
| Mã check-in, chi tiết (tự tăng) | BIGINT IDENTITY(1,1) | NOT NULL |
| Tiền tệ (VNĐ, không phần lẻ) | DECIMAL(12,0) hoặc DECIMAL(15,0) | ≥ 0 |
| Ngày giờ chính xác cao | DATETIME2 | NOT NULL cho thời điểm nghiệp vụ |
| Chỉ ngày | DATE | NOT NULL cho ngày sinh, ngày bắt đầu/kết thúc |
| Giờ | TIME | NOT NULL cho giờ mở/đóng cửa |
| Số lượng tồn/kho | INT | ≥ 0 |
| Điểm loyalty | INT | ≥ 0 |
| Tỷ lệ hoa hồng (%) | DECIMAL(5,2) | 0 – 100 |
| Đánh giá 1-5 | TINYINT | 1 – 5 |
| Cờ boolean | BIT | 0/1 |
| Văn bản Unicode | NVARCHAR(n) | Họ tên, địa chỉ, mô tả |
| Văn bản ASCII (SĐT, Email, CCCD) | VARCHAR(n) / CHAR(n) | Kiểm tra format bằng CHECK |

### 4.3 Partition Specification (CHECKIN)

| Property | Value |
|----------|-------|
| Partition Column | TGVao (DATETIME2) |
| Partition Function | PF_CheckIn_ByMonth (RANGE RIGHT) |
| Boundaries | 2026-01-01, 2026-02-01, ..., 2027-01-01 (13 boundaries) |
| Partition Count | 14 |
| Partition Scheme | PS_CheckIn_ByMonth (ALL TO [PRIMARY]) |
| Granularity | Tháng (mỗi partition = 1 tháng) |
| Alignment | Clustered Index (TGVao) + Unique Index (MaHV, TGVao) = aligned; PK (MaCheckIn) = nonaligned |

### 4.4 Sequence Specification

| Sequence | Start | Increment | Min | Max | Cycle | Cache |
|----------|-------|-----------|-----|-----|-------|-------|
| Seq_MaHD | 1 | 1 | 1 | 99999999 | NO | 50 |
| Seq_MaDKG | 1 | 1 | 1 | 99999999 | NO | 50 |
| Seq_MaLH | 1 | 1 | 1 | 99999999 | NO | 50 |

Format mã: `HD` + 8 digits (MaHD), `DG` + 8 digits (MaDKG), `LH` + 8 digits (MaLH)

### 4.5 TVP Specification

| Name | Columns |
|------|---------|
| dbo.TTp_ChiTietHoaDon | MaSP CHAR(10) NULL, MaGoi CHAR(10) NULL, SoLuong INT NOT NULL |

---

## 5. BẢNG BỔ SUNG CHỜ DUYỆT

Các bảng sau **KHÔNG** thuộc 16 bảng logic chính thức. Chỉ triển khai khi nhóm phê duyệt.

| Bảng | Trạng thái | Lý do | Ảnh hưởng |
|------|------------|-------|-----------|
| PHONGTAP | PENDING TEAM APPROVAL | Cần cho báo cáo tỷ lệ lấp đầy phòng tập (Q10) | Thêm FK từ CHECKIN hoặc bảng trung gian mới |
| LOYALTY_HISTORY | PENDING TEAM APPROVAL | Bắt buộc theo quy trình 6 (Q6) – lịch sử biến động điểm | FK → HOIVIEN, HOADON |
| LICHSU_KHO | PENDING TEAM APPROVAL | Bắt buộc theo quy trình 9 (Q9) – lịch sử nhập/xuất/điều chuyển/kiểm kê | FK → CHINHANH, SANPHAM, NHANVIEN |
| LUONG_HISTORY | PENDING TEAM APPROVAL | Mở rộng theo quy trình 2 (Q2) – lịch sử thay đổi lương | FK → NHANVIEN |

---

## 6. LỊCH SỬ THAY ĐỔI

| Phiên bản | Ngày | Người tạo | Mô tả |
|-----------|------|-----------|-------|
| 1.0 | 2026-12-17 | AI Agent | Tạo từ Physical Design Specification, Logical Design, và source SQL hiện có |

---

**KẾT THÚC TÀI LIỆU – Physical Data Dictionary**