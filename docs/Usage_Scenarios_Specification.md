# Usage Scenarios Specification — FitLife Hub

> Dự án: FitLife Hub – Advanced Database Project  
> Môn học: CSC12002 – Cơ sở dữ liệu nâng cao  
> Mã số đồ án: 2627.ADB.01  
> DBMS: Microsoft SQL Server 2022 Developer  
> Trạng thái: **FINALIZED** – Sẵn sàng cho giai đoạn code SQL triển khai  

---

## 1. KHÁI NIỆM QUAN TRỌNG

**Q1–Q10** = 10 **QUY TRÌNH NGHIỆP VỤ** chính thức (khác với 10 kịch bản sử dụng/usage scenarios):

| Mã | Quy trình nghiệp vụ |
|----|---------------------|
| Q1 | Quản lý chi nhánh |
| Q2 | Quản lý nhân sự |
| Q3 | Quản lý hội viên |
| Q4 | Quản lý danh mục |
| Q5 | Đăng ký gói, mua sản phẩm, lập hóa đơn |
| Q6 | Thanh toán, kích hoạt gói, tích điểm Loyalty |
| Q7 | Đặt lịch PT |
| Q8 | Check-in / Check-out |
| Q9 | Quản lý kho |
| Q10 | Thống kê và báo cáo |

**10 Kịch bản sử dụng (Usage Scenarios)** = Danh sách riêng, **KHÔNG** đánh số Q1–Q10, là các workflow cụ thể để kiểm thử và benchmark.

---

## 2. DANH SÁCH 10 KỊCH BẢN SỬ DỤNG

| Scenario ID | Tên kịch bản | Quy trình liên quan (Q) | Actor | Mô tả ngắn |
|-------------|--------------|------------------------|-------|------------|
| UC-01 | Tra cứu thông tin hội viên | Q3 | Lễ tân, HV | Tìm HV theo MaHV/SoDT/CCCD/MaThe; xem gói, lịch sử, hạng |
| UC-02 | Tra cứu danh mục gói & sản phẩm | Q4 | NV bán hàng, HV | Xem gói/SP đang KD theo loại; giá, thời hạn, trạng thái |
| UC-03 | Lập hóa đơn nhiều chi tiết | Q5 | NV bán hàng | Chọn HV, thêm SP/Goi, áp dụng giảm giá, tạo HD Chờ TT |
| UC-04 | Thanh toán, trừ kho, kích hoạt gói, Loyalty | Q6 | NV bán hàng, HV | Xác nhận TT, trừ tồn kho 1 lần, tạo DKG, cộng điểm, cập nhật hạng |
| UC-05 | Đặt lịch PT, chống overlap | Q7 | HV, PT, Lễ tân | Chọn DKG PT 1-1, PT, CN, giờ; kiểm tra trùng lịch (concurrency) |
| UC-06 | Check-in / Check-out | Q8 | HV, Thiết bị cổng | Quét thẻ/QR → xác thực quyền → ghi TGVao; ra → ghi TGRa |
| UC-07 | Lịch sử check-in theo HV/CN/thời gian | Q8, Q10 | Quản lý CN | Tra cứu log ra/vào; thống kê theo giờ/ngày; tỷ lệ lấp đầy |
| UC-08 | Tra cứu tồn kho & cảnh báo | Q9 | Quản lý kho, NV bán hàng | Xem tồn theo CN/SP; cảnh báo tồn thấp; nhập/xuất kho |
| UC-09 | Báo cáo doanh thu theo CN/tháng | Q10 | Quản lý CN, Ban giám đốc | Doanh thu ngày/tháng/quý/năm; so sánh CN; top SP/Goi |
| UC-10 | Hiệu suất PT, hoa hồng, lịch sử công tác | Q10 | Ban giám đốc, Quản lý CN | Số buổi dạy, điểm đánh giá, hoa hồng theo CN thực tế tại thời điểm dạy |

---

## 3. CHI TIẾT TỪNG KỊCH BẢN

### UC-01: Tra cứu thông tin hội viên

| Thuộc tính | Chi tiết |
|------------|----------|
| **Business Process** | Q3 – Quản lý hội viên |
| **Actor** | Lễ tân, Hội viên (self-service) |
| **Preconditions** | HV đã tồn tại trong hệ thống |
| **Input** | MaHV / SoDT / CCCD / MaThe (một trong bốn) |
| **Main Flow** | 1. Actor nhập định danh → 2. Hệ thống lookup HV (UK index seek) → 3. Trả về hồ sơ + gói hoạt động (`vw_HoVien_GoiHieuLich`) + lịch sử HD/Check-in/Lịch PT |
| **Alternative Flow** | Không tìm thấy → Thông báo "Không tồn tại hội viên" |
| **Tables Involved** | HOIVIEN, DANGKYGOI, HOADON, CHECKIN, LICHHENPT |
| **SP/Function/View** | `vw_HoVien_GoiHieuLich`, `fn_KiemTraQuyenCheckIn` (cho check-in) |
| **Index Supporting** | `PK_HOIVIEN`, `UK_HOIVIEN_SoDT`, `UK_HOIVIEN_CCCD`, `UK_HOIVIEN_MaThe`, `IX_HOIVIEN_HangTV` |
| **RB Constraints** | RB01 (MaHV unique, HoTen/SoDT NOT NULL), RB02 (SoDT/CCCD/MaThe UNIQUE), RB03 (HangTV domain) |
| **Expected Output** | 1 row HV + 0..n gói hoạt động + lịch sử liên quan |
| **Data Changes** | READ ONLY |
| **Validation Points** | Index seek < 5ms; trả đúng HV; gói chỉ hiển thị 'Đang hoạt động' |
| **Functional Test Cases** | TC-UC01-01: Lookup by MaHV; TC-UC01-02: Lookup by SoDT; TC-UC01-03: Lookup by CCCD; TC-UC01-04: Lookup by MaThe; TC-UC01-05: Not found |
| **Performance Metrics** | Elapsed time < 50ms; Logical reads ≤ 10; Index seek (no scan) |

---

### UC-02: Tra cứu danh mục gói & sản phẩm

| Thuộc tính | Chi tiết |
|------------|----------|
| **Business Process** | Q4 – Quản lý danh mục |
| **Actor** | NV bán hàng, Hội viên (app/web) |
| **Preconditions** | Danh mục đã được thiết lập |
| **Input** | LoaiGoi / LoaiSP / TrangThaiKD (filter tùy chọn) |
| **Main Flow** | 1. Actor chọn filter (loại, trạng thái) → 2. Hệ thống query GOIDICHVU/SANPHAM với filtered index → 3. Trả về danh sách có phân trang |
| **Alternative Flow** | Không filter → trả tất cả đang KD (filtered index seek) |
| **Tables Involved** | GOIDICHVU, GOIPT, SANPHAM |
| **SP/Function/View** | - (Direct SELECT) |
| **Index Supporting** | `IX_GOIDICHVU_TrangThai` (filtered), `IX_GOIDICHVU_Loai`, `IX_SANPHAM_Loai`, `PK_GOIPT` |
| **RB Constraints** | RB09 (MaGoi unique, giá≥0, loại/thời hạn hợp lệ), RB10 (PT 1-1 có GOIPT), RB11 (SP unique, giá≥0), RB12 (TrangThaiKD domain) |
| **Expected Output** | Danh sách gói/SP có phân trang, chỉ hiển thị 'Đang kinh doanh' mặc định |
| **Data Changes** | READ ONLY |
| **Validation Points** | Filtered index seek; không trả hàng 'Ngừng kinh doanh' trừ khi filter explicit |
| **Functional Test Cases** | TC-UC02-01: Tất cả gói đang KD; TC-UC02-02: Gói theo loại Gym; TC-UC02-03: SP theo loại Whey; TC-UC02-04: Có filter Ngừng KD |
| **Performance Metrics** | Elapsed < 20ms; Logical reads ≤ 5; Filtered index seek |

---

### UC-03: Lập hóa đơn nhiều chi tiết

| Thuộc tính | Chi tiết |
|------------|----------|
| **Business Process** | Q5 – Đăng ký gói, mua sản phẩm, lập hóa đơn |
| **Actor** | NV bán hàng, Hội viên |
| **Preconditions** | HV tồn tại; SP/Goi đang KD; Tồn kho đủ (early check) |
| **Input** | `@MaHV`, `@MaNV`, `@MaCN`, `@ChiTiet` (TVP: MaSP/MaGoi, SoLuong), `@GiamGia` |
| **Main Flow** | 1. NV tra cứu HV (SoDT/CCCD) → 2. Chọn SP/Goi, số lượng → 3. Hệ thống validate XOR, tồn tại, trạng thái KD, early stock check → 4. Tính TongTien = Σ(SoLuong×DonGia) - GiamGia → 5. Sinh MaHD từ Seq_MaHD → 6. INSERT HOADON (Chờ TT) + CHITIETBANHANG → 7. Trả MaHD, TongTien |
| **Alternative Flow** | Validation fail → THROW error code 51001–51014; rollback |
| **Tables Involved** | HOADON, CHITIETBANHANG, SANPHAM, GOIDICHVU, TONKHO, HOIVIEN, NHANVIEN, CHINHANH |
| **SP/Function/View** | `sp_LapHoaDon` (TVP `TTp_ChiTietHoaDon`) |
| **Index Supporting** | `IX_HOADON_HV`, `IX_CTBH_HD` (covering), `PK_SANPHAM`, `PK_GOIDICHVU`, `IX_TONKHO_MaCN` |
| **RB Constraints** | RB12 (chỉ hàng Đang KD), RB14 (early stock check), RB17 (khóa HD), RB19 (Chờ TT), RB20 (giá lịch sử), RB21 (TongTien calc), RB22 (XOR + SoLuong>0 + DonGia≥0) |
| **Expected Output** | Result set: MaHD, TongTien, SoDong |
| **Data Changes** | INSERT HOADON (1 row), CHITIETBANHANG (n rows) |
| **Validation Points** | MaHD format HD+8 digits; TongTien = Σ - GiamGia; CHITIETBANHANG đúng n dòng; Tồn kho KHÔNG thay đổi (chờ TT); Loyalty KHÔNG thay đổi |
| **Functional Test Cases** | 15 cases trong Test_sp_LapHoaDon.sql (1 SP, 2 SP, 1 Goi, mix, GiamGia, invalid HV/NV/CN, XOR fail, stock fail, TVP empty, MaHD format, transaction savepoint/doomed) |
| **Performance Metrics** | Elapsed < 200ms; Logical reads ≤ 50; Single transaction commit |

---

### UC-04: Thanh toán, trừ kho, kích hoạt gói, Loyalty

| Thuộc tính | Chi tiết |
|------------|----------|
| **Business Process** | Q6 – Thanh toán, kích hoạt gói, tích điểm Loyalty |
| **Actor** | NV bán hàng, Hội viên, Cổng TT VNPay |
| **Preconditions** | HD ở trạng thái 'Chờ thanh toán'; có chi tiết; tồn kho đủ |
| **Input** | `@MaHD`, `@HinhThucTT` (Tiền mặt/VNPay/Thẻ), `@SoTienNhan` (optional) |
| **Main Flow** | 1. Validate HD tồn tại, trạng thái 'Chờ TT', hình thức TT hợp lệ, tiền nhận khớp → 2. Kiểm tra tồn kho cuối cùng (re-check) → 3. Trừ TONKHO theo SP (cộng dồn nếu nhiều dòng) – chỉ khi DaTruKho=0 → 4. Cập nhật HD: TrangThai='Đã thanh toán', HinhThucTT, DaTruKho=1 → 5. Tạo DANGKYGOI cho mỗi MaGoi (NgayBD=hôm nay, NgayHetHan=+ThoiHan, SoBuoiConLai=SoBuoiPT nếu PT 1-1) → 6. Cập nhật HOIVIEN: DiemLoyalty += FLOOR(TongTien/100000), ChiTieuNam += TongTien (**KHÔNG đổi HangTV**) → 7. Trả kết quả |
| **Alternative Flow** | HD đã TT → idempotent return; HD không 'Chờ TT' → 52002; Hình thức TT sai → 52003; Tiền không khớp → 52004; DaTruKho=1 mà chưa TT → 52005; Tồn không đủ → 52006; Cập nhật fail → 52007 |
| **Tables Involved** | HOADON, CHITIETBANHANG, TONKHO, DANGKYGOI, HOIVIEN, GOIDICHVU, GOIPT |
| **SP/Function/View** | `sp_ThanhToanHoaDon` |
| **Index Supporting** | `IX_HOADON_TrangThai` (filtered), `IX_CTBH_HD` (covering), `IX_TONKHO_MaCN`, `PK_TONKHO`, `IX_DANGKYGOI_HV` |
| **RB Constraints** | RB15 (trừ kho 1 lần qua DaTruKho), RB18 (hình thức TT), RB19 (Chờ→Đã TT), RB05 (1 điểm/100k, không trùng), RB06 (cộng dồn ChiTieuNam, **KHÔNG đổi HangTV**), RB20 (giá lịch sử), RB23 (kích hoạt gói), RB10 (PT 1-1 có SoBuoiConLai) |
| **Expected Output** | Result set: MaHD, TrangThai, TongTien, SoDiem, SoGoi, SoStock |
| **Data Changes** | UPDATE HOADON (TrangThai, HinhThucTT, DaTruKho), UPDATE TONKHO (SoLuongTon), INSERT DANGKYGOI (n rows), UPDATE HOIVIEN (DiemLoyalty, ChiTieuNam) |
| **Validation Points** | Idempotent: gọi lại cùng HD không trừ kho/kích hoạt/cộng điểm 2 lần; Tồn kho không âm; SoDiem = FLOOR(TongTien/100000); ChiTieuNam tăng đúng TongTien |
| **Functional Test Cases** | 8 cases trong Test_sp_ThanhToanHoaDon.sql (TT hợp lệ, idempotent, hình thức TT, tiền không khớp, DaTruKho inconsistency, tồn không đủ, PT 1-1 kích hoạt, no-outer transaction) |
| **Performance Metrics** | Elapsed < 300ms; Logical reads ≤ 100; Deadlock risk thấp (ROWLOCK, short tran) |

---

### UC-05: Đặt lịch PT, chống overlap

| Thuộc tính | Chi tiết |
|------------|----------|
| **Business Process** | Q7 – Đặt lịch PT |
| **Actor** | Hội viên, PT, Lễ tân |
| **Preconditions** | HV có DKG PT 1-1 hoạt động, trong hạn, SoBuoiConLai > 0; PT tồn tại; CN hoạt động |
| **Input** | `@MaDKG`, `@MaPT`, `@MaCN`, `@NgayGioTap`, `@ThoiLuongPhut = 60` |
| **Main Flow** | 1. `sp_getapplock @Resource='PT_'+@MaPT, Exclusive, Transaction, 5000ms` → 2. Validate DKG (PT 1-1, hoạt động, trong hạn, SoBuoiConLai>0) → 3. Validate PT tồn tại, CN tồn tại, giờ trong GioMo-GioDong → 4. Check overlap: `EXISTS LICHHENPT WHERE MaPT=@MaPT AND TrangThai='Đã đặt' AND NgayGioTap < @EndTap AND @NgayGioTap < DATEADD(MINUTE, @ThoiLuongPhut, NgayGioTap)` → 5. INSERT LICHHENPT (MaLH từ Seq_MaLH, TrangThai='Đã đặt') → 6. Release applock (COMMIT) |
| **Alternative Flow** | Lock timeout → 53009; DKG invalid → 53002; Không PT 1-1 → 53003; Hết buổi → 53004; PT/CN không tồn tại → 53005/53006; Ngoài giờ CN → 53007; Overlap → 53008; Concurrency: Session B wait lock → check overlap thấy A → THROW 53008 |
| **Tables Involved** | LICHHENPT, DANGKYGOI, GOIDICHVU, HLV, CHINHANH, CONGTAC |
| **SP/Function/View** | `sp_DatLichPT`, `trg_LICHHENPT_KhongTrungLich` (guard DML trực tiếp) |
| **Index Supporting** | `IX_LICHHENPT_PT` (filtered, MaPT, NgayGioTap), `IX_LICHHENPT_DKG`, `IX_LICHHENPT_CN`, `IX_CONGTAC_NV_Ngay` |
| **RB Constraints** | RB23 (DKG PT 1-1, hoạt động, trong hạn), RB24 (nối tiếp), RB26 (điều kiện đặt), RB27 (PT có CONGTAC tại CN), RB28 (ngăn chồng lấn – applock + trigger) |
| **Giả định** | `@ThoiLuongPhut` mặc định 60 – **cần nhóm xác nhận** |
| **Expected Output** | Result set: MaLH, MaDKG, MaPT, MaCN, NgayGioTap, TrangThai |
| **Data Changes** | INSERT LICHHENPT (1 row) |
| **Validation Points** | Applock serialize đồng thời; Overlap check trong critical section; Trigger guard DML bypass; MaLH format LH+8 digits |
| **Functional Test Cases** | 7 cases Test_sp_DatLichPT.sql (hợp lệ, overlap, PT khác cùng giờ OK, ngoài giờ, hết hạn, không PT 1-1, no-outer) + Concurrency 2-session (chưa chạy) |
| **Performance Metrics** | Lock wait < 5s; Elapsed < 100ms (khi không wait); No deadlock |

---

### UC-06: Check-in / Check-out

| Thuộc tính | Chi tiết |
|------------|----------|
| **Business Process** | Q8 – Check-in / Check-out |
| **Actor** | Hội viên, Thiết bị cổng (QR/RFID), Hệ thống tự động |
| **Preconditions** | HV có DKG hoạt động, trong hạn, CN cung cấp dịch vụ của gói đó |
| **Input (Check-in)** | `@MaHV`, `@MaCN`, `@TGVao`, `@CuaKiemSoat` |
| **Main Flow (Check-in)** | 1. `fn_KiemTraQuyenCheckIn(@MaHV, @TGVao)` → HasRight=1 + MaDKG/MaGoi → 2. Check trùng: `NOT EXISTS CHECKIN WHERE MaHV=@MaHV AND TGRa IS NULL` → 3. INSERT CHECKIN (MaCheckIn IDENTITY, TGVao, TGRa=NULL) → 4. Trả MaCheckIn, HasRight, MaDKG, MaGoi |
| **Input (Check-out)** | `@MaCheckIn`, `@TGRa` |
| **Main Flow (Check-out)** | 1. Validate MaCheckIn tồn tại, TGRa IS NULL, TGRa ≥ TGVao → 2. UPDATE CHECKIN SET TGRa=@TGRa WHERE MaCheckIn=@MaCheckIn |
| **Alternative Flow** | Không có quyền → 54001; Đang có lượt chưa ra → 54002; MaCheckIn không tồn tại → 55001; Đã check-out → 55002; TGRa < TGVao → 55003 |
| **Tables Involved** | CHECKIN, HOIVIEN, DANGKYGOI, GOIDICHVU, CHINHANH, CHINHANH_TIENICH |
| **SP/Function/View** | `sp_CheckIn`, `sp_CheckOut`, `fn_KiemTraQuyenCheckIn`, `vw_Checkin_Stats` |
| **Index Supporting** | `UK_HOIVIEN_MaThe`, `UK_HOIVIEN_SoDT`, `CI_CHECKIN_TGVao` (partitioned), `IX_CHECKIN_CNVao`, `IX_CHECKIN_ChuaRa` (filtered), `IX_DANGKYGOI_TrangThai` (filtered) |
| **RB Constraints** | RB32 (điều kiện check-in, <50ms), RB33 (ghi nhận hợp lệ), RB34 (TGRa ≥ TGVao), RB35 (log bất biến) |
| **Expected Output** | Check-in: MaCheckIn, HasRight, MaDKG, MaGoi, LyDo; Check-out: success/fail |
| **Data Changes** | INSERT CHECKIN (1 row) / UPDATE CHECKIN (TGRa) |
| **Validation Points** | Tra cứu quyền < 50ms (index seek + inline TVF); Partition elimination cho query lịch sử; Trigger `trg_CHECKIN_KhongSuaLog` chặn sửa MaHV/MaCN/TGVao/CuaKiemSoat |
| **Functional Test Cases** | Test_CheckIn_Functions_Trigger.sql (8 cases: hợp lệ, không quyền, trùng, check-out, nested savepoint, no-outer, trigger guard) |
| **Performance Metrics** | Check-in < 50ms (target); Logical reads ≤ 20; Partition elimination active |

---

### UC-07: Lịch sử check-in theo HV/CN/thời gian

| Thuộc tính | Chi tiết |
|------------|----------|
| **Business Process** | Q8, Q10 |
| **Actor** | Quản lý CN, Ban giám đốc |
| **Preconditions** | Dữ liệu CHECKIN đã có (partitioned) |
| **Input** | `@MaHV` / `@MaCN`, `@TuNgay`, `@DenNgay` |
| **Main Flow** | 1. Query CHECKIN với filter TGVao range → 2. Partition elimination tự động (PF_CheckIn_ByMonth) → 3. Trả về log có phân trang + thống kê (số lượt, giờ cao điểm, tỷ lệ lấp đầy) |
| **Tables Involved** | CHECKIN, HOIVIEN, CHINHANH |
| **SP/Function/View** | `vw_Checkin_Stats`, Direct SELECT |
| **Index Supporting** | `CI_CHECKIN_TGVao` (partitioned clustered), `IX_CHECKIN_HV`, `IX_CHECKIN_CNVao`, `IX_CHECKIN_UQ_MaHV_TGVao` (partitioned unique) |
| **RB Constraints** | RB34 (TGRa ≥ TGVao), RB35 (log bất biến) |
| **Expected Output** | Danh sách log check-in + thống kê theo giờ/ngày/CN |
| **Data Changes** | READ ONLY |
| **Validation Points** | Partition elimination: chỉ scan partition tháng trong range; Execution plan zeigen "Partitioned: True" |
| **Functional Test Cases** | TC-UC07-01: Lịch sử 1 HV; TC-UC07-02: Thống kê CN tháng; TC-UC07-03: Tỷ lệ lấp đầy theo giờ (cần PHONGTAP) |
| **Performance Metrics** | 300k rows: Partition elimination scan 1 partition vs full scan 14 partitions; Elapsed < 200ms |

---

### UC-08: Tra cứu tồn kho & cảnh báo

| Thuộc tính | Chi tiết |
|------------|----------|
| **Business Process** | Q9 – Quản lý kho |
| **Actor** | Quản lý kho, NV bán hàng, Quản lý CN |
| **Preconditions** | TONKHO đã có dữ liệu |
| **Input** | `@MaCN`, `@MaSP` (optional), `@ChiNhapXuat` (optional) |
| **Main Flow** | 1. Query TONKHO JOIN SANPHAM → 2. Filter: `SoLuongTon <= NguongTonToiThieu AND DaCanhBaoTonThap = 0` → 3. Trả về danh sách SP cần nhập + cảnh báo |
| **Alternative Flow** | Nhập kho: UPDATE TONKHO SET SoLuongTon += @Qty, DaCanhBaoTonThap = CASE WHEN SoLuongTon > Nguong THEN 0 ELSE DaCanhBaoTonThap END |
| **Tables Involved** | TONKHO, SANPHAM, CHINHANH (LICHSU_KHO nếu có) |
| **SP/Function/View** | Direct SELECT/UPDATE; `fn_KiemTraTonKho` (pending) |
| **Index Supporting** | `PK_TONKHO` (MaCN, MaSP), `IX_TONKHO_MaCN`, `IX_TONKHO_SoLuong` (**index thường, cần benchmark**) |
| **RB Constraints** | RB13 (SoLuongTon ≥ 0), RB14 (kiểm tra tồn trước xuất), RB15 (trừ kho 1 lần), RB16 (ngưỡng & cảnh báo) |
| **Expected Output** | Danh sách tồn kho theo CN/SP; Danh sách cảnh báo tồn thấp |
| **Data Changes** | UPDATE TONKHO (nhập/xuất/điều chỉnh) |
| **Validation Points** | Tồn kho không âm; Cảnh báo chỉ gửi 1 lần (DaCanhBaoTonThap flag); Index `IX_TONKHO_SoLuong` cần benchmark predicate 2 cột |
| **Functional Test Cases** | TC-UC08-01: Xem tồn CN001; TC-UC08-02: Cảnh báo tồn thấp; TC-UC08-03: Nhập kho reset cảnh báo; TC-UC08-04: Xuất kho kiểm tra tồn (RB14) |
| **Performance Metrics** | Elapsed < 50ms; Logical reads ≤ 10 |

---

### UC-09: Báo cáo doanh thu theo CN/tháng

| Thuộc tính | Chi tiết |
|------------|----------|
| **Business Process** | Q10 – Thống kê và báo cáo |
| **Actor** | Quản lý CN, Ban giám đốc |
| **Preconditions** | HOADON đã có dữ liệu 'Đã thanh toán' |
| **Input** | `@TuNgay`, `@DenNgay`, `@MaCN` (optional), `@GroupBy` (Ngày/Tháng/Quý/Năm) |
| **Main Flow** | 1. Query HOADON + CHITIETBANHANG + CHINHANH → 2. Filter TrangThai='Đã thanh toán' + NgayLap range → 3. GROUP BY MaCN, YEAR(NgayLap), MONTH(NgayLap) → 4. SUM(TongTien) AS DoanhThu → 5. Trả về có phân trang/sắp xếp |
| **Tables Involved** | HOADON, CHITIETBANHANG, CHINHANH |
| **SP/Function/View** | `vw_HoaDon_ThanhToan`, Direct SELECT/GROUP BY |
| **Index Supporting** | `IX_HOADON_NgayLap`, `IX_HOADON_TrangThai` (filtered), `IX_CTBH_HD` (covering), `PK_CHINHANH` |
| **RB Constraints** | RB19 (TrangThai), RB21 (TongTien), RB18 (HinhThucTT) |
| **Expected Output** | Doanh thu theo CN/tháng; So sánh CN; Top SP/Goi |
| **Data Changes** | READ ONLY |
| **Validation Points** | Chỉ tính HD 'Đã thanh toán'; Partition elimination nếu HOADON partitioned (pending); Filtered index seek trên TrangThai |
| **Functional Test Cases** | TC-UC09-01: Doanh thu tháng 12/2026 toàn hệ thống; TC-UC09-02: So sánh CN; TC-UC09-03: Top 10 SP bán chạy; TC-UC09-04: Doanh thu quý |
| **Performance Metrics** | 70k HD: Filtered index seek + covering index scan; Elapsed < 500ms |

---

### UC-10: Hiệu suất PT, hoa hồng, lịch sử công tác

| Thuộc tính | Chi tiết |
|------------|----------|
| **Business Process** | Q10 – Thống kê và báo cáo |
| **Actor** | Ban giám đốc, Quản lý CN |
| **Preconditions** | LICHHENPT, CONGTAC, HLV đã có dữ liệu |
| **Input** | `@MaPT` / `@MaCN`, `@TuNgay`, `@DenNgay` |
| **Main Flow** | 1. Query LICHHENPT JOIN HLV JOIN CONGTAC → 2. `fn_LayChiNhanhTheoThoiDiem(MaPT, NgayGioTap)` xác định CN thực tế tại thời điểm dạy → 3. Filter TrangThai='Đã hoàn thành' → 4. GROUP BY MaPT, MaCN (từ CONGTAC) → 5. COUNT(*) AS SoBuoi, AVG(DiemDanhGia), SUM(SoBuoi * TyLeHoaHong/100 * GiaTien) AS HoaHong |
| **Tables Involved** | LICHHENPT, HLV, CONGTAC, NHANVIEN, CHINHANH, GOIDICHVU, GOIPT |
| **SP/Function/View** | `fn_LayChiNhanhTheoThoiDiem`, `vw_LichSuCongTac`, Direct SELECT |
| **Index Supporting** | `IX_LICHHENPT_PT` (filtered), `IX_CONGTAC_NV_Ngay`, `IX_CONGTAC_CN_Ngay`, `PK_HLV`, `IX_HLV_ChuyenMon` |
| **RB Constraints** | RB27 (PT có CONGTAC tại CN), RB28 (ngăn overlap), RB30 (hoàn thành giảm buổi), RB31 (đánh giá 1-5), RB37 (CONGTAC hợp lệ), RB38 (không chồng lấn phân công Chính) |
| **Expected Output** | Hiệu suất PT: số buổi, điểm TB, hoa hồng theo CN thực tế; Lịch sử công tác |
| **Data Changes** | READ ONLY |
| **Validation Points** | Hoa hồng tính theo CN tại thời điểm dạy (CONGTAC), không theo NV.MaCN hiện tại; Trigger `trg_LICHHENPT_KhongTrungLich` ngăn overlap |
| **Functional Test Cases** | TC-UC10-01: Hiệu suất PT CN001 tháng 12; TC-UC10-02: Hoa hồng PT chuyển CN giữa tháng; TC-UC10-03: Lịch sử công tác NV; TC-UC10-04: Đánh giá TB PT |
| **Performance Metrics** | Elapsed < 1s; Inline TVF `fn_LayChiNhanhTheoThoiDiem` seek trên `IX_CONGTAC_NV_Ngay` |

---

## 4. MAPPING KỊCH BẢN → FILE SQL TRIỂN KHAI

| Scenario | File SQL cần tạo trong `sql/06_Query_Scenarios/` | Loại |
|----------|--------------------------------------------------|------|
| UC-01 | `Scenario_01_TraCuuHoiVien.sql` | SELECT + View |
| UC-02 | `Scenario_02_TraCuuDanhMuc.sql` | SELECT |
| UC-03 | `Scenario_03_LapHoaDon.sql` | EXEC sp_LapHoaDon |
| UC-04 | `Scenario_04_ThanhToan_Kho_Loyalty.sql` | EXEC sp_ThanhToanHoaDon |
| UC-05 | `Scenario_05_DatLichPT_ChongOverlap.sql` | EXEC sp_DatLichPT |
| UC-06 | `Scenario_06_CheckIn_CheckOut.sql` | EXEC sp_CheckIn / sp_CheckOut |
| UC-07 | `Scenario_07_LichSuCheckIn.sql` | SELECT + View |
| UC-08 | `Scenario_08_TonKho_CanhBao.sql` | SELECT + UPDATE |
| UC-09 | `Scenario_09_DoanhThu_TheoCN_Thang.sql` | SELECT + GROUP BY |
| UC-10 | `Scenario_10_HieuSuatPT_HoaHong_CongTac.sql` | SELECT + Function + GROUP BY |

Mỗi file bao gồm: Setup fixture (nếu cần), Main query/EXEC, Cleanup, Comment hướng dẫn chạy.

---

## 5. LỊCH SỬ THAY ĐỔI

| Phiên bản | Ngày | Người tạo | Mô tả |
|-----------|------|-----------|-------|
| 1.0 | 2026-12-17 | AI Agent | Tạo từ Physical Design Specification, Master Prompt, audit report |

---

**KẾT THÚC TÀI LIỆU – Usage Scenarios Specification**