# Physical Constraint Design — FitLife Hub

> Dự án: FitLife Hub – Advanced Database Project  
> Môn học: CSC12002 – Cơ sở dữ liệu nâng cao  
> Mã số đồ án: 2627.ADB.01  
> DBMS: Microsoft SQL Server 2022 Developer  
> Trạng thái: **FINALIZED** – Sẵn sàng cho giai đoạn code SQL triển khai  

---

## 1. TỔNG QUAN RÀNG BUỘC

Hệ thống 16 bảng có tổng cộng các ràng buộc sau:

| Loại ràng buộc | Số lượng | Ghi chú |
|----------------|----------|---------|
| Primary Key | 16 | 15 CLUSTERED + 1 NONCLUSTERED (CHECKIN) |
| Foreign Key | 23 | Tất cả NO ACTION (ON DELETE/UPDATE) |
| Unique Constraint | 5 | SoDT/CCCD/MaThe (HOIVIEN), SoDT (NHANVIEN), MaCN (QUANLYCN), (MaHV,TGVao) CHECKIN (partitioned) |
| Check Constraint | 46 | Đơn bảng, không truy vấn bảng khác |
| Default Constraint | 12 | Đã khai báo inline trong CREATE TABLE |
| **Tổng** | **102** | |

---

## 2. MA TRẬN PK / FK / UNIQUE / CHECK / DEFAULT

### 2.1 Primary Key (16)

| Constraint Name | Table | Columns | Type | Clustered? | Partitioned? | RB Mapping |
|-----------------|-------|---------|------|------------|--------------|------------|
| PK_HOIVIEN | HOIVIEN | MaHV | Đơn | CLUSTERED | Không | RB01 |
| PK_DANGKYGOI | DANGKYGOI | MaDKG | Đơn | CLUSTERED | Không | RB23 |
| PK_CHECKIN | CHECKIN | MaCheckIn | Đơn | **NONCLUSTERED** | **Nonpartitioned** | RB33 |
| PK_LICHHENPT | LICHHENPT | MaLH | Đơn | CLUSTERED | Không | RB25 |
| PK_HOADON | HOADON | MaHD | Đơn | CLUSTERED | Không | RB17 |
| PK_CHITIETBANHANG | CHITIETBANHANG | MaCTBH | Đơn | CLUSTERED | Không | RB22 |
| PK_SANPHAM | SANPHAM | MaSP | Đơn | CLUSTERED | Không | RB11 |
| PK_TONKHO | TONKHO | (MaCN, MaSP) | Ghép | CLUSTERED | Không | RB13 |
| PK_CHINHANH | CHINHANH | MaCN | Đơn | CLUSTERED | Không | RB07 |
| PK_CHINHANH_TIENICH | CHINHANH_TIENICH | (MaCN, TienIch) | Ghép | CLUSTERED | Không | RB08 |
| PK_GOIDICHVU | GOIDICHVU | MaGoi | Đơn | CLUSTERED | Không | RB09 |
| PK_GOIPT | GOIPT | MaGoi | Đơn | CLUSTERED | Không | RB10 |
| PK_NHANVIEN | NHANVIEN | MaNV | Đơn | CLUSTERED | Không | RB36 |
| PK_HLV | HLV | MaNV | Đơn | CLUSTERED | Không | - |
| PK_QUANLYCN | QUANLYCN | MaNV | Đơn | CLUSTERED | Không | - |
| PK_CONGTAC | CONGTAC | (MaNV, MaCN, NgayBD) | Ghép 3 cột | CLUSTERED | Không | RB37 |

**Quyết định chốt:** 15 bảng (ngoài CHECKIN) dùng PK CLUSTERED. CHECKIN là ngoại lệ: PK MaCheckIn NONCLUSTERED nonpartitioned (Phương án A).

---

### 2.2 Foreign Key (23)

| Constraint Name | Child Table | Child Column(s) | Parent Table | Parent Column(s) | ON DELETE | ON UPDATE | RB Mapping |
|-----------------|-------------|-----------------|--------------|------------------|-----------|-----------|------------|
| FK_DANGKYGOI_HOIVIEN | DANGKYGOI | MaHV | HOIVIEN | MaHV | NO ACTION | NO ACTION | RB23 |
| FK_DANGKYGOI_GOIDICHVU | DANGKYGOI | MaGoi | GOIDICHVU | MaGoi | NO ACTION | NO ACTION | RB23 |
| FK_DANGKYGOI_HOADON | DANGKYGOI | MaHD | HOADON | MaHD | NO ACTION | NO ACTION | RB23 |
| FK_CHECKIN_HOIVIEN | CHECKIN | MaHV | HOIVIEN | MaHV | NO ACTION | NO ACTION | RB32, RB33 |
| FK_CHECKIN_CHINHANH | CHECKIN | MaCN | CHINHANH | MaCN | NO ACTION | NO ACTION | RB32, RB33 |
| FK_LICHHENPT_DANGKYGOI | LICHHENPT | MaDKG | DANGKYGOI | MaDKG | NO ACTION | NO ACTION | RB26 |
| FK_LICHHENPT_HLV | LICHHENPT | MaPT | HLV | MaNV | NO ACTION | NO ACTION | RB27 |
| FK_LICHHENPT_CHINHANH | LICHHENPT | MaCN | CHINHANH | MaCN | NO ACTION | NO ACTION | RB27 |
| FK_HOADON_HOIVIEN | HOADON | MaHV | HOIVIEN | MaHV | NO ACTION | NO ACTION | RB17 |
| FK_HOADON_NHANVIEN | HOADON | MaNV | NHANVIEN | MaNV | NO ACTION | NO ACTION | RB17 |
| FK_HOADON_CHINHANH | HOADON | MaCN | CHINHANH | MaCN | NO ACTION | NO ACTION | RB17 |
| FK_CTBH_HOADON | CHITIETBANHANG | MaHD | HOADON | MaHD | NO ACTION | NO ACTION | RB22 |
| FK_CTBH_SANPHAM | CHITIETBANHANG | MaSP | SANPHAM | MaSP | NO ACTION | NO ACTION | RB22 |
| FK_CTBH_GOIDICHVU | CHITIETBANHANG | MaGoi | GOIDICHVU | MaGoi | NO ACTION | NO ACTION | RB22 |
| FK_TONKHO_CHINHANH | TONKHO | MaCN | CHINHANH | MaCN | NO ACTION | NO ACTION | RB13 |
| FK_TONKHO_SANPHAM | TONKHO | MaSP | SANPHAM | MaSP | NO ACTION | NO ACTION | RB13 |
| FK_CHINHANH_TIENICH_CHINHANH | CHINHANH_TIENICH | MaCN | CHINHANH | MaCN | NO ACTION | NO ACTION | RB08 |
| FK_GOIPT_GOIDICHVU | GOIPT | MaGoi | GOIDICHVU | MaGoi | NO ACTION | NO ACTION | RB10 |
| FK_HLV_NHANVIEN | HLV | MaNV | NHANVIEN | MaNV | NO ACTION | NO ACTION | - |
| FK_QUANLYCN_NHANVIEN | QUANLYCN | MaNV | NHANVIEN | MaNV | NO ACTION | NO ACTION | - |
| FK_QUANLYCN_CHINHANH | QUANLYCN | MaCN | CHINHANH | MaCN | NO ACTION | NO ACTION | - |
| FK_CONGTAC_NHANVIEN | CONGTAC | MaNV | NHANVIEN | MaNV | NO ACTION | NO ACTION | RB37 |
| FK_CONGTAC_CHINHANH | CONGTAC | MaCN | CHINHANH | MaCN | NO ACTION | NO ACTION | RB37 |

**Nguyên tắc:** "Không xóa nếu có dữ liệu tham chiếu" – implement bằng NO ACTION (mặc định SQL Server).

---

### 2.3 Unique Constraint (5 + 1 partitioned)

| Constraint Name | Table | Columns | Type | Partitioned? | RB Mapping |
|-----------------|-------|---------|------|--------------|------------|
| UK_HOIVIEN_SoDT | HOIVIEN | SoDT | Cột đơn | Không | RB02 |
| UK_HOIVIEN_CCCD | HOIVIEN | CCCD | Cột đơn | Không | RB02 |
| UK_HOIVIEN_MaThe | HOIVIEN | MaThe | Cột đơn | Không | RB02 |
| UK_NHANVIEN_SoDT | NHANVIEN | SoDT | Cột đơn | Không | RB36 |
| UK_QUANLYCN_MaCN | QUANLYCN | MaCN | Cột đơn | Không | - |
| **IX_CHECKIN_UQ_MaHV_TGVao** | CHECKIN | (MaHV, TGVao) | Cặp | **Có (aligned)** | RB33 |

**Lưu ý:** Unique trên CHECKIN (MaHV, TGVao) chứa cột partition TGVao → có thể là partitioned aligned. Tên thực tế là `IX_CHECKIN_UQ_MaHV_TGVao` (không dùng `UK_CHECKIN_HV_TGVao`).

---

### 2.4 Check Constraint (46)

| Constraint Name | Table | Column(s) | Rule | RB Mapping | Loại thực thi |
|-----------------|-------|-----------|------|------------|---------------|
| CK_HOIVIEN_GioiTinh | HOIVIEN | GioiTinh | ∈ {Nam, Nữ, Khác} | - | Declarative |
| CK_HOIVIEN_HangTV | HOIVIEN | HangTV | ∈ {Silver, Gold, Platinum} | RB03 | Declarative |
| CK_HOIVIEN_TrangThai | HOIVIEN | TrangThai | ∈ {Đang hoạt động, Ngưng hoạt động} | - | Declarative |
| CK_HOIVIEN_NgaySinh | HOIVIEN | NgaySinh | < NgayDangKy | - | Declarative |
| CK_HOIVIEN_HoTen_NotEmpty | HOIVIEN | HoTen | ≠ '' AND TRIM ≠ '' | RB01 | Declarative |
| CK_HOIVIEN_SoDT_Format | HOIVIEN | SoDT | LIKE '[0-9]{10}' | RB01, RB02 | Declarative |
| CK_HOIVIEN_CCCD_Format | HOIVIEN | CCCD | LIKE '[0-9]{12}' | RB02 | Declarative |
| CK_HOIVIEN_MaThe_NotEmpty | HOIVIEN | MaThe | ≠ '' AND TRIM ≠ '' | RB01, RB02 | Declarative |
| CK_HOIVIEN_Email_Format | HOIVIEN | Email | NULL OR (≠ '' AND TRIM ≠ '' AND LIKE '%@%') | - | Declarative |
| CK_DANGKYGOI_TrangThai | DANGKYGOI | TrangThai | ∈ {Chưa kích hoạt, Đang hoạt động, Hết hạn} | - | Declarative |
| CK_DANGKYGOI_Ngay | DANGKYGOI | NgayBD, NgayHetHan | NgayHetHan > NgayBD | RB23 | Declarative |
| CK_DANGKYGOI_SoBuoiConLai | DANGKYGOI | SoBuoiConLai | IS NULL OR ≥ 0 | RB23 | Declarative |
| CK_DANGKYGOI_GiaBan | DANGKYGOI | GiaBan | ≥ 0 | - | Declarative |
| CK_LICHHENPT_TrangThai | LICHHENPT | TrangThai | ∈ {Đã đặt, Đã hoàn thành, Hủy} | RB25 | Declarative |
| CK_LICHHENPT_DiemDanhGia | LICHHENPT | DiemDanhGia | IS NULL OR (1–5) | RB31 | Declarative |
| CK_LICHHENPT_DiemDanhGia_KhiHoanThanh | LICHHENPT | TrangThai, DiemDanhGia | TrangThai = 'Đã hoàn thành' OR DiemDanhGia IS NULL | RB31 | Declarative |
| CK_HOADON_HinhThucTT | HOADON | HinhThucTT | IS NULL OR ∈ {Tiền mặt, VNPay, Thẻ} | RB18 | Declarative |
| CK_HOADON_TrangThai | HOADON | TrangThai | ∈ {Chờ thanh toán, Đã thanh toán, Đã hủy} | RB19 | Declarative |
| CK_HOADON_DaTruKho | HOADON | DaTruKho | ∈ {0, 1} | RB15 | Declarative |
| CK_HOADON_GiamGia | HOADON | GiamGia | ≥ 0 | RB21 | Declarative |
| CK_HOADON_TongTien | HOADON | TongTien | ≥ 0 | RB21 | Declarative |
| CK_HOADON_HinhThucTT_KhiThanhToan | HOADON | TrangThai, HinhThucTT | TrangThai <> 'Đã thanh toán' OR HinhThucTT IS NOT NULL | RB18 | Declarative |
| CK_CHECKIN_TGRa | CHECKIN | TGVao, TGRa | TGRa IS NULL OR TGRa ≥ TGVao | RB34 | Declarative |
| CK_CTBH_XOR | CHITIETBANHANG | MaSP, MaGoi | (MaSP IS NOT NULL AND MaGoi IS NULL) OR (MaSP IS NULL AND MaGoi IS NOT NULL) | RB22 | Declarative |
| CK_CTBH_SoLuong | CHITIETBANHANG | SoLuong | > 0 | RB22 | Declarative |
| CK_CTBH_DonGia | CHITIETBANHANG | DonGia | ≥ 0 | RB22 | Declarative |
| CK_SANPHAM_GiaBan | SANPHAM | GiaBan | ≥ 0 | RB11 | Declarative |
| CK_SANPHAM_TrangThaiKD | SANPHAM | TrangThaiKD | ∈ {Đang kinh doanh, Ngừng kinh doanh} | RB12 | Declarative |
| CK_TONKHO_SoLuongTon | TONKHO | SoLuongTon | ≥ 0 | RB13 | Declarative |
| CK_TONKHO_Nguong | TONKHO | NguongTonToiThieu | ≥ 0 | RB16 | Declarative |
| CK_CHINHANH_Gio | CHINHANH | GioMo, GioDong | GioDong > GioMo | RB07 | Declarative |
| CK_CHINHANH_TrangThai | CHINHANH | TrangThai | ∈ {Đang hoạt động, Tạm ngưng, Ngừng hoạt động} | - | Declarative |
| CK_CHINHANH_TenCN_NotEmpty | CHINHANH | TenCN | ≠ '' AND TRIM ≠ '' | RB07 | Declarative |
| CK_CHINHANH_DiaChi_NotEmpty | CHINHANH | DiaChi | ≠ '' AND TRIM ≠ '' | RB07 | Declarative |
| CK_CHINHANH_SoDT_Format | CHINHANH | SoDT | LIKE '[0-9]{10}' | RB07 | Declarative |
| CK_CHINHANH_TIENICH_TienIch | CHINHANH_TIENICH | TienIch | ∈ {Gym, Yoga, GroupX, PT, Spa/Sauna, Cửa hàng bán lẻ} | - | Declarative |
| CK_CHINHANH_TIENICH_TrangThai | CHINHANH_TIENICH | TrangThai | ∈ {Đang cung cấp, Ngừng cung cấp} | RB08 | Declarative |
| CK_GOIDICHVU_LoaiGoi | GOIDICHVU | LoaiGoi | ∈ {Gym, Yoga, GroupX, PT 1-1, Spa/Sauna} | RB09 | Declarative |
| CK_GOIDICHVU_ThoiHan | GOIDICHVU | ThoiHan | > 0 | RB09 | Declarative |
| CK_GOIDICHVU_GiaTien | GOIDICHVU | GiaTien | ≥ 0 | RB09 | Declarative |
| CK_GOIDICHVU_TrangThaiKD | GOIDICHVU | TrangThaiKD | ∈ {Đang kinh doanh, Ngừng kinh doanh} | RB12 | Declarative |
| CK_GOIPT_SoBuoiPT | GOIPT | SoBuoiPT | > 0 | RB10 | Declarative |
| CK_NHANVIEN_Luong | NHANVIEN | LuongCoBan | ≥ 0 | RB36 | Declarative |
| CK_HLV_TyLeHoaHong | HLV | TyLeHoaHong | 0 – 100 | RB36 | Declarative |
| CK_CONGTAC_NgayKT | CONGTAC | NgayBD, NgayKT | NgayKT IS NULL OR NgayKT ≥ NgayBD | RB37 | Declarative |
| CK_CONGTAC_LoaiPhanCong | CONGTAC | LoaiPhanCong | ∈ {Chính, Kiêm nhiệm} | RB38 | Declarative |

---

### 2.5 Default Constraint (12 – inline trong CREATE TABLE)

| Table | Column | Default Value | RB Mapping |
|-------|--------|---------------|------------|
| HOIVIEN | NgayDangKy | GETDATE() | - |
| HOIVIEN | TrangThai | N'Đang hoạt động' | - |
| HOIVIEN | DiemLoyalty | 0 | RB04, RB05 |
| HOIVIEN | ChiTieuNam | 0 | RB04, RB06 |
| DANGKYGOI | TrangThai | N'Chưa kích hoạt' | RB23 |
| CHECKIN | TGRa | NULL | RB34 |
| LICHHENPT | TrangThai | N'Đã đặt' | RB25 |
| HOADON | GiamGia | 0 | RB21 |
| HOADON | TrangThai | N'Chờ thanh toán' | RB19 |
| HOADON | DaTruKho | 0 | RB15 |
| SANPHAM | TrangThaiKD | N'Đang kinh doanh' | RB12 |
| GOIDICHVU | TrangThaiKD | N'Đang kinh doanh' | RB12 |
| TONKHO | DaCanhBaoTonThap | 0 | RB16 |

---

## 3. RB01–RB38 TRACEABILITY MATRIX

| RB | Mô tả nghiệp vụ | Bảng chính | Loại ràng buộc triển khai | Constraint Name / Object | Trạng thái |
|----|-----------------|------------|---------------------------|--------------------------|------------|
| RB01 | Mã HV duy nhất; họ tên, SĐT không trống | HOIVIEN | PK + CHECK | PK_HOIVIEN, CK_HOIVIEN_HoTen_NotEmpty, CK_HOIVIEN_SoDT_Format | COMPLETE |
| RB02 | SĐT/CCCD/MaThe không trùng; không cập nhật thành giá trị HV khác | HOIVIEN | UK + CHECK | UK_HOIVIEN_SoDT, UK_HOIVIEN_CCCD, UK_HOIVIEN_MaThe, CK_HOIVIEN_SoDT_Format, CK_HOIVIEN_CCCD_Format, CK_HOIVIEN_MaThe_NotEmpty | COMPLETE |
| RB03 | HangTV chỉ Silver/Gold/Platinum | HOIVIEN | CHECK | CK_HOIVIEN_HangTV | COMPLETE |
| RB04 | DiemLoyalty, ChiTieuNam, HangTV nhất quán với HOADON | HOIVIEN, HOADON | Trigger / SP | trg_HOADON_ThanhToan (pending), sp_ThanhToanHoaDon | PARTIAL (SP done, Trigger pending) |
| RB05 | 1 điểm / 100.000đ; không cộng trùng | HOIVIEN, HOADON | SP | sp_ThanhToanHoaDon (idempotent) | COMPLETE |
| RB06 | Cộng dồn ChiTieuNam; xét lại HangTV theo kỳ 12 tháng | HOIVIEN, HOADON | SP | sp_ThanhToanHoaDon (không đổi HangTV – thiếu ngưỡng) | PARTIAL |
| RB07 | MaCN duy nhất; tên/địa chỉ/SĐT không trống; giờ mở < đóng | CHINHANH | PK + CHECK | PK_CHINHANH, CK_CHINHANH_TenCN_NotEmpty, CK_CHINHANH_DiaChi_NotEmpty, CK_CHINHANH_SoDT_Format, CK_CHINHANH_Gio | COMPLETE |
| RB08 | Tiện ích gắn đúng CN; không trùng (MaCN, TienIch); ngừng cung cấp không xóa | CHINHANH_TIENICH | PK + CHECK | PK_CHINHANH_TIENICH, CK_CHINHANH_TIENICH_TienIch, CK_CHINHANH_TIENICH_TrangThai | COMPLETE |
| RB09 | MaGoi duy nhất; giá ≥ 0; loại/thời hạn hợp lệ | GOIDICHVU | PK + CHECK | PK_GOIDICHVU, CK_GOIDICHVU_LoaiGoi, CK_GOIDICHVU_ThoiHan, CK_GOIDICHVU_GiaTien | COMPLETE |
| RB10 | Gói PT 1-1 bắt buộc có dòng GOIPT (SoBuoiPT > 0); gói khác không có | GOIDICHVU, GOIPT | Trigger | trg_GOIDICHVU_GoiPT (pending) | PENDING TEAM APPROVAL |
| RB11 | MaSP duy nhất; tên/loại không trống; giá ≥ 0 | SANPHAM | PK + CHECK | PK_SANPHAM, CK_SANPHAM_GiaBan | COMPLETE |
| RB12 | Ngừng kinh doanh thay vì xóa; chỉ chọn hàng đang KD khi lập chi tiết | GOIDICHVU, SANPHAM, CHITIETBANHANG | Trigger / CHECK | trg_CHITIETBANHANG_TruKho (pending), CK_GOIDICHVU_TrangThaiKD, CK_SANPHAM_TrangThaiKD | PARTIAL |
| RB13 | SoLuongTon không âm | TONKHO | CHECK | CK_TONKHO_SoLuongTon | COMPLETE |
| RB14 | Số lượng yêu cầu không vượt tồn khả dụng tại CN giao dịch | TONKHO, CHITIETBANHANG, HOADON | SP / Trigger | sp_LapHoaDon (early check), sp_ThanhToanHoaDon (final check) | COMPLETE |
| RB15 | Trừ kho đúng 1 lần khi HD Đã thanh toán & DaTruKho=0 | TONKHO, HOADON, CHITIETBANHANG | SP | sp_ThanhToanHoaDon (DaTruKho flag) | COMPLETE |
| RB16 | Ngưỡng tồn ≥ 0; cảnh báo khi tồn ≤ ngưỡng & chưa cảnh báo; reset khi tồn tăng | TONKHO | CHECK + Trigger | CK_TONKHO_Nguong, Trigger cảnh báo (pending) | PARTIAL |
| RB17 | MaHD duy nhất; HD gắn HV, NV, CN tồn tại | HOADON | PK + FK | PK_HOADON, FK_HOADON_HOIVIEN/NV/CN | COMPLETE |
| RB18 | HinhThucTT ∈ {Tiền mặt, VNPay, Thẻ}; chỉ xác nhận khi nhận tiền; không TT trùng | HOADON | CHECK + SP | CK_HOADON_HinhThucTT, CK_HOADON_HinhThucTT_KhiThanhToan, sp_ThanhToanHoaDon | COMPLETE |
| RB19 | HD mới = Chờ thanh toán; chỉ Chờ → Đã TT / Đã hủy; không ngược | HOADON | DEFAULT + CHECK | DEFAULT TrangThai, CK_HOADON_TrangThai, sp_ThanhToanHoaDon | COMPLETE |
| RB20 | HD Đã TT không sửa/xóa; DonGia giữ giá tại thời điểm bán | HOADON, CHITIETBANHANG | Trigger | trg_HOADON_DaTruKho / trg_HOADON_ThanhToan (pending) | PENDING |
| RB21 | TongTien = Σ(SoLuong × DonGia) - GiamGia; GiamGia ≥ 0 & ≤ tổng | HOADON, CHITIETBANHANG | CHECK + SP | CK_HOADON_GiamGia, CK_HOADON_TongTien, sp_LapHoaDon (verify) | COMPLETE |
| RB22 | Mỗi dòng đúng 1 MaSP/MaGoi; SoLuong > 0; DonGia ≥ 0 (lịch sử) | CHITIETBANHANG | CHECK + XOR | CK_CTBH_XOR, CK_CTBH_SoLuong, CK_CTBH_DonGia | COMPLETE |
| RB23 | Chỉ kích hoạt khi HD Đã TT; NgayHetHan > NgayBD; SoBuoiConLai = SoBuoiPT (PT) | DANGKYGOI, HOADON, GOIPT | SP | sp_ThanhToanHoaDon (kích hoạt), CK_DANGKYGOI_Ngay | COMPLETE |
| RB24 | Gói mới cùng loại nối tiếp sau ngày hết hạn gói cũ | DANGKYGOI, GOIDICHVU | Trigger / SP | Trigger (pending) | PENDING |
| RB25 | TrangThai ∈ {Đã đặt, Đã hoàn thành, Hủy} | LICHHENPT | CHECK + DEFAULT | CK_LICHHENPT_TrangThai, DEFAULT TrangThai | COMPLETE |
| RB26 | Điều kiện đặt lịch: DKG PT 1-1, hoạt động, trong hạn, SoBuoiConLai > 0; PT/CN/hợp lệ | LICHHENPT, DANGKYGOI, GOIDICHVU, HLV, CHINHANH | SP | sp_DatLichPT | COMPLETE |
| RB27 | PT phải có CONGTAC ở đúng CN tại ngày tập | LICHHENPT, HLV, CONGTAC | SP | sp_DatLichPT (kiểm tra CONGTAC) | COMPLETE |
| RB28 | Không 2 lịch PT chồng lấn (kể cả đồng thời) | LICHHENPT | SP + Trigger | sp_DatLichPT (applock), trg_LICHHENPT_KhongTrungLich | COMPLETE |
| RB29 | Chỉ sửa/hủy lịch ở trạng thái Đã đặt; hủy = update TrangThai | LICHHENPT | Trigger / SP | trg_LICHHENPT_NgănTrungLich (pending), sp_HuyLichPT (pending) | PENDING |
| RB30 | Chỉ chuyển Đã đặt → Đã hoàn thành; SoBuoiConLai giảm 1, không âm | LICHHENPT, DANGKYGOI | SP | sp_XacNhanHoanTap (pending) | PENDING |
| RB31 | Chỉ buổi Đã hoàn thành mới có điểm; điểm 1–5 | LICHHENPT | CHECK | CK_LICHHENPT_DiemDanhGia, CK_LICHHENPT_DiemDanhGia_KhiHoanThanh | COMPLETE |
| RB32 | Check-in chỉ khi có DKG hoạt động, trong hạn, CN cung cấp dịch vụ; <50ms | CHECKIN, DANGKYGOI, CHINHANH_TIENICH | Function + SP + Index | fn_KiemTraQuyenCheckIn, sp_CheckIn, IX_CHECKIN_* | COMPLETE |
| RB33 | Chỉ ghi check-in sau xác thực thành công; lưu HV, CN, TGVao, CuaKiemSoat; HV/CN phải tồn tại | CHECKIN, HOIVIEN, CHINHANH | SP + FK | sp_CheckIn, FK_CHECKIN_HOIVIEN/CN | COMPLETE |
| RB34 | Check-out cập nhật TGRa của lượt tương ứng; TGRa ≥ TGVao | CHECKIN | CHECK + SP | CK_CHECKIN_TGRa, sp_CheckOut | COMPLETE |
| RB35 | Log CHECKIN bất biến: không xóa, không sửa MaHV, MaCN, TGVao, CuaKiemSoat | CHECKIN | Trigger | trg_CHECKIN_KhongSuaLog (pending) | PENDING |
| RB36 | MaNV duy nhất; thông tin bắt buộc hợp lệ; chức vụ thuộc danh mục; lương ≥ 0; TyLeHoaHong 0–100 | NHANVIEN, HLV, QUANLYCN, CONGTAC | PK + CHECK | PK_NHANVIEN, UK_NHANVIEN_SoDT, CK_NHANVIEN_Luong, CK_HLV_TyLeHoaHong | COMPLETE |
| RB37 | NV & CN của CONGTAC phải tồn tại; NgayKT = NULL hoặc ≥ NgayBD; không ghi đè/xóa lịch sử | CONGTAC, NHANVIEN, CHINHANH | PK + CHECK + FK | PK_CONGTAC, CK_CONGTAC_NgayKT, FK_CONGTAC_NV/CN | COMPLETE |
| RB38 | Các phân công Chính của cùng NV không chồng [NgayBD, NgayKT]; Kiêm nhiệm được phép trùng | CONGTAC | Trigger | Trigger (pending) | PENDING |

**Tóm tắt trạng thái:**
- **COMPLETE:** 28 RB
- **PARTIAL:** 5 RB (RB04, RB06, RB12, RB16, RB20)
- **PENDING:** 5 RB (RB10, RB24, RB29, RB30, RB35, RB38) – cần Trigger/SP chưa có
- **PENDING TEAM APPROVAL:** 1 RB (RB10 – bảng GOIPT trigger)

---

## 4. RÀNG BUỘC CẦN TRIGGER HOẶC STORED PROCEDURE (KHÔNG DÙNG CHECK CONSTRAINT)

Theo thiết kế vật lý §7.6, các ràng buộc đa bảng sau **KHÔNG** dùng CHECK CONSTRAINT:

| RB | Ràng buộc | Lý do không dùng CHECK | Đề xuất triển khai | Trạng thái |
|----|-----------|------------------------|-------------------|------------|
| RB04 | Nhất quán dữ liệu tổng hợp (DiemLoyalty, ChiTieuNam, HangTV) với HOADON | Cần truy vấn bảng HOADON khác | Trigger hoặc SP | sp_ThanhToanHoaDon (COMPLETE), Trigger pending |
| RB05 | Cộng điểm Loyalty khi HD chuyển sang Đã TT, không cộng trùng | Cần kiểm tra trạng thái HD trước đó | Trigger hoặc SP | sp_ThanhToanHoaDon (COMPLETE) |
| RB06 | Cộng dồn ChiTieuNam và xét lại HangTV | Cần tổng hợp từ nhiều HD | Trigger hoặc SP | sp_ThanhToanHoaDon (PARTIAL – HangTV chưa đổi) |
| RB10 | Gói PT 1-1 phải có dòng GOIPT, gói khác không có | Cần kiểm tra liên quan GOIDICHVU-GOIPT | Trigger | trg_GOIDICHVU_GoiPT (PENDING) |
| RB12 | Chỉ chọn gói/SP Đang kinh doanh khi lập chi tiết | Cần kiểm tra TrangThaiKD trong GOIDICHVU/SANPHAM | Trigger hoặc SP | sp_LapHoaDon (COMPLETE early check) |
| RB14 | Số lượng yêu cầu không vượt tồn khả dụng tại CN | Cần truy vấn TONKHO khác | Trigger hoặc SP | sp_LapHoaDon (early), sp_ThanhToanHoaDon (final) |
| RB15 | Trừ kho đúng 1 lần khi HD Đã TT | Cần kiểm tra DaTruKho và TrangThai | Trigger hoặc SP | sp_ThanhToanHoaDon (COMPLETE) |
| RB23 | Kích hoạt gói chỉ khi HD Đã TT | Cần kiểm tra trạng thái HOADON | Trigger hoặc SP | sp_ThanhToanHoaDon (COMPLETE) |
| RB24 | Gói mới cùng loại nối tiếp bắt đầu sau ngày hết hạn gói trước | Cần truy vấn DANGKYGOI khác | Trigger | Trigger (PENDING) |
| RB26 | Điều kiện đặt lịch PT (DKG hoạt động/hết hạn/SoBuoiConLai > 0) | Cần truy vấn DANGKYGOI, GOIDICHVU, CHINHANH | Trigger hoặc SP | sp_DatLichPT (COMPLETE) |
| RB27 | PT phải có CONGTAC ở đúng CN tại ngày tập | Cần truy vấn CONGTAC khác | Trigger hoặc SP | sp_DatLichPT (COMPLETE) |
| RB28 | Một PT không có 2 lịch chồng lấn | Cần truy vấn LICHHENPT khác | Trigger hoặc SP | sp_DatLichPT (applock) + trg_LICHHENPT_KhongTrungLich (COMPLETE) |
| RB29 | Chỉ lịch Đã đặt mới được đổi/hủy | Cần kiểm tra trạng thái hiện tại | Trigger hoặc SP | Trigger/SP (PENDING) |
| RB30 | Giảm SoBuoiConLai đúng 1 khi hoàn thành | Cần cập nhật DANGKYGOI | Trigger hoặc SP | SP (PENDING) |
| RB32 | Check-in chỉ khi có DKG hoạt động & CN cung cấp dịch vụ | Cần truy vấn DANGKYGOI, CHINHANH_TIENICH | Trigger hoặc SP | fn_KiemTraQuyenCheckIn + sp_CheckIn (COMPLETE) |
| RB33 | HV và CN phải tồn tại khi check-in | Cần kiểm tra FK tồn tại | Trigger hoặc SP | sp_CheckIn (COMPLETE) |
| RB35 | Log CHECKIN không được xóa/sửa MaHV, MaCN, TGVao, CuaKiemSoat | Cần ngăn chặn xóa/sửa cột nhất định | Trigger | trg_CHECKIN_KhongSuaLog (PENDING) |
| RB38 | Các dòng Chính không chồng lấn [NgayBD, NgayKT] | Cần truy vấn CONGTAC khác | Trigger | Trigger (PENDING) |

---

## 5. QUY TẮC TRIỂN KHAI RÀNG BUỘC

1. **Declarative First:** Ưu tiên PK, FK, UNIQUE, CHECK, DEFAULT declarative trong CREATE TABLE / ALTER TABLE.
2. **Không CHECK Constraint đa bảng:** SQL Server không cho phép truy vấn bảng khác trong CHECK Constraint. Tất cả ràng buộc đa bảng dùng Trigger hoặc Stored Procedure.
3. **Trigger cho bảo vệ dữ liệu:** Dùng Trigger cho ràng buộc toàn vẹn đa bảng, audit log, bảo vệ log gốc (RB35), phản ứng tự động khi trạng thái thay đổi.
4. **Stored Procedure cho nghiệp vụ phức tạp:** Dùng SP cho nghiệp vụ nhiều bước, cần transaction, xử lý lỗi phức tạp (RB04, RB05, RB06, RB15, RB23, RB26, RB28).
5. **Function cho tính toán/tra cứu:** Dùng inline TVF cho tính toán đơn giản, tra cứu giá trị không thay đổi dữ liệu (fn_KiemTraQuyenCheckIn, fn_LayChiNhanhTheoThoiDiem).
6. **Idempotency:** Các SP thay đổi trạng thái (thanh toán, kích hoạt) phải idempotent – gọi lại không làm thay đổi dữ liệu.
7. **Transaction Control:** SP dùng `SET XACT_ABORT OFF` để kiểm soát `THROW` không làm doomed transaction; khôi phục `ON` trước COMMIT. CATCH phân biệt `XACT_STATE()` (1/-1/0).

---

## 6. LỊCH SỬ THAY ĐỔI

| Phiên bản | Ngày | Người tạo | Mô tả |
|-----------|------|-----------|-------|
| 1.0 | 2026-12-17 | AI Agent | Tạo từ Physical Design Specification, Logical Design, source SQL hiện có, và audit report |

---

**KẾT THÚC TÀI LIỆU – Physical Constraint Design**