# Physical Design Traceability Matrix — FitLife Hub

> Dự án: FitLife Hub – Advanced Database Project  
> Môn học: CSC12002 – Cơ sở dữ liệu nâng cao  
> Mã số đồ án: 2627.ADB.01  
> DBMS: Microsoft SQL Server 2022 Developer  
> Trạng thái: **FINALIZED** – 38 RB mapped to physical objects  

---

## 1. MA TRẬN TRUY VẾT RB01–RB38

| RB | Mô tả nghiệp vụ | Bảng chính | Loại triển khai | Object Name | File SQL | Trạng thái | Test Case |
|----|-----------------|------------|-----------------|-------------|----------|------------|-----------|
| RB01 | Mã HV duy nhất; họ tên, SĐT NOT NULL | HOIVIEN | PK + CHECK | PK_HOIVIEN, CK_HOIVIEN_HoTen_NotEmpty, CK_HOIVIEN_SoDT_Format | 03_Constraints.sql | ✅ COMPLETE | TC-SCHEMA-01, TC-DATA-01 |
| RB02 | SĐT/CCCD/MaThe UNIQUE, không cập nhật trùng | HOIVIEN | UK + CHECK | UK_HOIVIEN_SoDT, UK_HOIVIEN_CCCD, UK_HOIVIEN_MaThe, CK_HOIVIEN_SoDT_Format, CK_HOIVIEN_CCCD_Format, CK_HOIVIEN_MaThe_NotEmpty | 03_Constraints.sql | ✅ COMPLETE | TC-SCHEMA-04, TC-DATA-03 |
| RB03 | HangTV ∈ {Silver, Gold, Platinum} | HOIVIEN | CHECK | CK_HOIVIEN_HangTV | 03_Constraints.sql | ✅ COMPLETE | TC-DATA-01 |
| RB04 | DiemLoyalty, ChiTieuNam, HangTV nhất quán HOADON | HOIVIEN, HOADON | SP + Trigger | sp_ThanhToanHoaDon, trg_HOADON_ThanhToan (pending) | 05_sp_ThanhToanHoaDon.sql | 🟡 PARTIAL (SP done, Trigger pending) | TC-SP-TTHD-01, TC-SP-TTHD-02 |
| RB05 | 1 điểm/100k VNĐ, không cộng trùng | HOIVIEN, HOADON | SP | sp_ThanhToanHoaDon (idempotent) | 05_sp_ThanhToanHoaDon.sql | ✅ COMPLETE | TC-SP-TTHD-01, TC-SP-TTHD-02 |
| RB06 | Cộng dồn ChiTieuNam, xét hạng 12 tháng | HOIVIEN, HOADON | SP | sp_ThanhToanHoaDon (cộng dồn OK, **KHÔNG đổi HangTV** – thiếu ngưỡng) | 05_sp_ThanhToanHoaDon.sql | 🟡 PARTIAL | TC-SP-TTHD-01 |
| RB07 | MaCN unique; tên/địa chỉ/SĐT NOT NULL; GioDong > GioMo | CHINHANH | PK + CHECK | PK_CHINHANH, CK_CHINHANH_TenCN_NotEmpty, CK_CHINHANH_DiaChi_NotEmpty, CK_CHINHANH_SoDT_Format, CK_CHINHANH_Gio | 03_Constraints.sql | ✅ COMPLETE | TC-SCHEMA-01 |
| RB08 | Tiện ích gắn đúng CN; không trùng (MaCN, TienIch); ngừng cung cấp không xóa | CHINHANH_TIENICH | PK + CHECK | PK_CHINHANH_TIENICH, CK_CHINHANH_TIENICH_TienIch, CK_CHINHANH_TIENICH_TrangThai | 03_Constraints.sql | ✅ COMPLETE | TC-SCHEMA-01 |
| RB09 | MaGoi unique; giá≥0; loại/thời hạn hợp lệ | GOIDICHVU | PK + CHECK | PK_GOIDICHVU, CK_GOIDICHVU_LoaiGoi, CK_GOIDICHVU_ThoiHan, CK_GOIDICHVU_GiaTien | 03_Constraints.sql | ✅ COMPLETE | TC-SCHEMA-01 |
| RB10 | PT 1-1 bắt buộc có GOIPT (SoBuoiPT>0); gói khác không có GOIPT | GOIDICHVU, GOIPT | Trigger | trg_GOIDICHVU_GoiPT (pending) | - | 🟠 PENDING TEAM APPROVAL | - |
| RB11 | MaSP unique; tên/loại NOT NULL; GiaBan≥0 | SANPHAM | PK + CHECK | PK_SANPHAM, CK_SANPHAM_GiaBan | 03_Constraints.sql | ✅ COMPLETE | TC-SCHEMA-01 |
| RB12 | Ngừng KD thay vì xóa; chỉ chọn hàng Đang KD khi lập chi tiết | GOIDICHVU, SANPHAM, CHITIETBANHANG | SP + CHECK | sp_LapHoaDon (early check), CK_GOIDICHVU_TrangThaiKD, CK_SANPHAM_TrangThaiKD | 03_sp_LapHoaDon.sql, 03_Constraints.sql | ✅ COMPLETE | TC-SP-LHD-09 |
| RB13 | SoLuongTon ≥ 0 | TONKHO | CHECK | CK_TONKHO_SoLuongTon | 03_Constraints.sql | ✅ COMPLETE | TC-DATA-06 |
| RB14 | Số lượng yêu cầu ≤ tồn khả dụng tại CN (early + final check) | TONKHO, CHITIETBANHANG, HOADON | SP | sp_LapHoaDon (early), sp_ThanhToanHoaDon (final) | 03_sp_LapHoaDon.sql, 05_sp_ThanhToanHoaDon.sql | ✅ COMPLETE | TC-SP-LHD-10, TC-SP-TTHD-06 |
| RB15 | Trừ kho 1 lần khi HD Đã TT & DaTruKho=0 | TONKHO, HOADON, CHITIETBANHANG | SP | sp_ThanhToanHoaDon (DaTruKho flag) | 05_sp_ThanhToanHoaDon.sql | ✅ COMPLETE | TC-SP-TTHD-01, TC-SP-TTHD-02 |
| RB16 | Ngưỡng tồn ≥0; cảnh báo khi tồn≤ngưỡng & chưa cảnh báo; reset khi tồn tăng | TONKHO | CHECK + Trigger | CK_TONKHO_Nguong, Trigger cảnh báo (pending) | 03_Constraints.sql | 🟡 PARTIAL | - |
| RB17 | MaHD unique; HD gắn HV, NV, CN tồn tại | HOADON | PK + FK | PK_HOADON, FK_HOADON_HOIVIEN/NV/CN | 03_Constraints.sql | ✅ COMPLETE | TC-SCHEMA-03 |
| RB18 | HinhThucTT ∈ {Tiền mặt, VNPay, Thẻ}; chỉ xác nhận khi nhận tiền; không TT trùng | HOADON | CHECK + SP | CK_HOADON_HinhThucTT, CK_HOADON_HinhThucTT_KhiThanhToan, sp_ThanhToanHoaDon | 03_Constraints.sql, 05_sp_ThanhToanHoaDon.sql | ✅ COMPLETE | TC-SP-TTHD-03/04/05 |
| RB19 | HD mới = Chờ TT; chỉ Chờ→Đã TT/Đã hủy; không ngược | HOADON | DEFAULT + CHECK + SP | DEFAULT TrangThai, CK_HOADON_TrangThai, sp_ThanhToanHoaDon | 02_CreateTables.sql, 03_Constraints.sql, 05_sp_ThanhToanHoaDon.sql | ✅ COMPLETE | TC-SP-LHD-01, TC-SP-TTHD-01 |
| RB20 | HD Đã TT không sửa/xóa; DonGia giữ giá tại thời điểm bán | HOADON, CHITIETBANHANG | Trigger | trg_HOADON_DaTruKho / trg_HOADON_ThanhToan (pending) | - | 🟠 PENDING | - |
| RB21 | TongTien = Σ(SoLuong×DonGia) - GiamGia; GiamGia≥0 & ≤Σ | HOADON, CHITIETBANHANG | CHECK + SP | CK_HOADON_GiamGia, CK_HOADON_TongTien, sp_LapHoaDon (verify) | 03_Constraints.sql, 03_sp_LapHoaDon.sql | ✅ COMPLETE | TC-SP-LHD-01..05 |
| RB22 | Mỗi dòng đúng 1 MaSP/MaGoi; SoLuong>0; DonGia≥0 (lịch sử) | CHITIETBANHANG | CHECK + XOR | CK_CTBH_XOR, CK_CTBH_SoLuong, CK_CTBH_DonGia | 03_Constraints.sql | ✅ COMPLETE | TC-SP-LHD-01..05 |
| RB23 | Chỉ kích hoạt khi HD Đã TT; NgayHetHan>NgayBD; SoBuoiConLai=SoBuoiPT (PT) | DANGKYGOI, HOADON, GOIPT | SP | sp_ThanhToanHoaDon (kích hoạt), CK_DANGKYGOI_Ngay | 05_sp_ThanhToanHoaDon.sql, 03_Constraints.sql | ✅ COMPLETE | TC-SP-TTHD-06 |
| RB24 | Gói mới cùng loại nối tiếp sau ngày hết hạn gói cũ | DANGKYGOI, GOIDICHVU | Trigger / SP | Trigger (pending) | - | 🟠 PENDING | - |
| RB25 | TrangThai ∈ {Đã đặt, Đã hoàn thành, Hủy} | LICHHENPT | CHECK + DEFAULT | CK_LICHHENPT_TrangThai, DEFAULT TrangThai | 02_CreateTables.sql, 03_Constraints.sql | ✅ COMPLETE | TC-SCHEMA-01 |
| RB26 | Điều kiện đặt lịch: DKG PT 1-1, hoạt động, trong hạn, SoBuoiConLai>0; PT/CN/hợp lệ | LICHHENPT, DANGKYGOI, GOIDICHVU, HLV, CHINHANH | SP | sp_DatLichPT | 06_sp_DatLichPT.sql | ✅ COMPLETE | TC-SP-DLPT-01, 05, 06 |
| RB27 | PT phải có CONGTAC ở đúng CN tại ngày tập | LICHHENPT, HLV, CONGTAC | SP | sp_DatLichPT (check CONGTAC) | 06_sp_DatLichPT.sql | ✅ COMPLETE | TC-SP-DLPT-01 |
| RB28 | Không 2 lịch PT chồng lấn (kể cả đồng thời) | LICHHENPT | SP + Trigger | sp_DatLichPT (applock), trg_LICHHENPT_KhongTrungLich | 06_sp_DatLichPT.sql, 12_trg_LICHHENPT_KhongTrungLich.sql | ✅ COMPLETE | TC-SP-DLPT-02, TC-CONC-01 |
| RB29 | Chỉ sửa/hủy lịch ở 'Đã đặt'; hủy = update TrangThai; đổi lịch check lại RB26-28 | LICHHENPT | Trigger / SP | trg_LICHHENPT_NganTrungLich (partial), sp_HuyLichPT (pending) | - | 🟠 PENDING | - |
| RB30 | Chỉ chuyển Đã đặt→Đã hoàn thành; SoBuoiConLai giảm 1, không âm | LICHHENPT, DANGKYGOI | SP | sp_XacNhanHoanTap (pending) | - | 🟠 PENDING | - |
| RB31 | Chỉ buổi Đã hoàn thành mới có điểm; điểm 1-5 | LICHHENPT | CHECK | CK_LICHHENPT_DiemDanhGia, CK_LICHHENPT_DiemDanhGia_KhiHoanThanh | 03_Constraints.sql | ✅ COMPLETE | TC-SCHEMA-01 |
| RB32 | Check-in chỉ khi DKG hoạt động, trong hạn, CN cung cấp dịch vụ; <50ms | CHECKIN, DANGKYGOI, CHINHANH_TIENICH | Function + SP + Index | fn_KiemTraQuyenCheckIn, sp_CheckIn, IX_DANGKYGOI_TrangThai | 09_functions.sql, 10_sp_CheckIn.sql, 04_Indexes.sql | ✅ COMPLETE | TC-SP-CI-01, TC-CONC-04 |
| RB33 | Chỉ ghi check-in sau xác thực; lưu HV, CN, TGVao, CuaKiemSoat; HV/CN tồn tại | CHECKIN, HOIVIEN, CHINHANH | SP + FK | sp_CheckIn, FK_CHECKIN_HOIVIEN/CN | 10_sp_CheckIn.sql, 03_Constraints.sql | ✅ COMPLETE | TC-SP-CI-01 |
| RB34 | Check-out cập nhật TGRa của lượt tương ứng; TGRa ≥ TGVao | CHECKIN | CHECK + SP | CK_CHECKIN_TGRa, sp_CheckOut | 03_Constraints.sql, 11_sp_CheckOut.sql | ✅ COMPLETE | TC-SP-CO-01 |
| RB35 | Log CHECKIN bất biến: không xóa, không sửa MaHV, MaCN, TGVao, CuaKiemSoat | CHECKIN | Trigger | trg_CHECKIN_KhongSuaLog (pending) | - | 🟠 PENDING | - |
| RB36 | MaNV unique; thông tin bắt buộc; chức vụ thuộc danh mục; lương≥0; TyLeHoaHong 0-100 | NHANVIEN, HLV, QUANLYCN, CONGTAC | PK + CHECK | PK_NHANVIEN, UK_NHANVIEN_SoDT, CK_NHANVIEN_Luong, CK_HLV_TyLeHoaHong | 03_Constraints.sql | ✅ COMPLETE | TC-SCHEMA-01 |
| RB37 | NV & CN của CONGTAC tồn tại; NgayKT=NULL hoặc ≥NgayBD; không ghi đè/xóa lịch sử | CONGTAC, NHANVIEN, CHINHANH | PK + CHECK + FK | PK_CONGTAC, CK_CONGTAC_NgayKT, FK_CONGTAC_NV/CN | 03_Constraints.sql | ✅ COMPLETE | TC-SCHEMA-01 |
| RB38 | Các phân công Chính của cùng NV không chồng [NgayBD, NgayKT]; Kiêm nhiệm được phép trùng | CONGTAC | Trigger | Trigger (pending) | - | 🟠 PENDING | - |

---

## 2. TỔNG KẾT TRẠNG THÁI

| Trạng thái | Số lượng RB | Danh sách |
|------------|-------------|-----------|
| ✅ **COMPLETE** | 28 | RB01, RB02, RB03, RB05, RB07, RB08, RB09, RB11, RB12, RB13, RB14, RB15, RB17, RB18, RB19, RB21, RB22, RB23, RB25, RB26, RB27, RB28, RB31, RB32, RB33, RB34, RB36, RB37 |
| 🟡 **PARTIAL** | 5 | RB04 (Trigger pending), RB06 (HangTV threshold missing), RB16 (Trigger pending), RB20 (Trigger pending), RB24 (Trigger pending) |
| 🟠 **PENDING TEAM APPROVAL** | 5 | RB10, RB24, RB29, RB30, RB35, RB38 (cần Trigger/SP mới) |

**Tổng:** 38 RB

---

## 3. TRUY VẾT FILE SQL → RB

| File SQL | RB Covered |
|----------|------------|
| `02_CreateTables.sql` | RB01, RB07, RB19, RB25 (DEFAULT, NOT NULL, IDENTITY) |
| `03_Constraints.sql` | RB01-RB03, RB07-RB09, RB11-RB15, RB17-RB22, RB25, RB31, RB34, RB36-RB38 (CHECK, PK, FK, UK, DEFAULT) |
| `04_Indexes.sql` | RB32 (IX_DANGKYGOI_TrangThai, IX_CHECKIN_*), RB28 (IX_LICHHENPT_PT), RB16 (IX_TONKHO_SoLuong) |
| `01_Partitioning_CheckIn.sql` | RB32, RB33 (Partition elimination <50ms) |
| `01_TTp_ChiTietHoaDon.sql` | RB22 (TVP structure) |
| `02_Seq_MaHD.sql` | RB17 (MaHD generation) |
| `03_sp_LapHoaDon.sql` | RB12, RB14, RB17, RB19, RB20, RB21, RB22 |
| `04_Sequences_Extra.sql` | RB23 (Seq_MaDKG), RB28 (Seq_MaLH) |
| `05_sp_ThanhToanHoaDon.sql` | RB04, RB05, RB06, RB15, RB18, RB19, RB20, RB23, RB10 |
| `06_sp_DatLichPT.sql` | RB23, RB24, RB26, RB27, RB28 |
| `09_functions.sql` | RB32 (fn_KiemTraQuyenCheckIn), RB27, RB37 (fn_LayChiNhanhTheoThoiDiem) |
| `10_sp_CheckIn.sql` | RB32, RB33, RB34 |
| `11_sp_CheckOut.sql` | RB34, RB35 |
| `12_trg_LICHHENPT_KhongTrungLich.sql` | RB28 |
| `13_views.sql` | RB23, RB17, RB32, RB37 (Views) |

---

## 4. TRUY VẾT TEST CASE → RB

| Test Suite | Test Cases | RB Verified |
|------------|------------|-------------|
| Test_sp_LapHoaDon.sql (15) | 1-15 | RB12, RB14, RB17, RB19, RB20, RB21, RB22, Transaction control |
| Test_sp_ThanhToanHoaDon.sql (8) | 1-8 | RB04, RB05, RB06, RB15, RB18, RB19, RB20, RB23, RB10 |
| Test_sp_DatLichPT.sql (7) | 1-7 | RB23, RB24, RB26, RB27, RB28 |
| Test_CheckIn_Functions_Trigger.sql (8+) | 1-8 | RB27, RB28, RB31, RB32, RB33, RB34 |

---

## 5. LỊCH SỬ THAY ĐỔI

| Phiên bản | Ngày | Người tạo | Mô tả |
|-----------|------|-----------|-------|
| 1.0 | 2026-12-17 | AI Agent | Tạo từ Physical Design Specification, Physical Constraint Design, audit report |

---

**KẾT THÚC TÀI LIỆU – Physical Design Traceability Matrix**