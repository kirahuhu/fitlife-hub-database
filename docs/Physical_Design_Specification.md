# Tài liệu đặc tả thiết kế cơ sở dữ liệu mức vật lý (Physical Design Specification)

> Dự án: FitLife Hub – Advanced Database Project
> Môn học: CSC12002 – Cơ sở dữ liệu nâng cao
> Mã số đồ án: 2627.ADB.01
> Phòng ban: Nhóm 02

---

## 1. Giới thiệu và mục tiêu

Tài liệu này là đặc tả kỹ thuật chính thức cho giai đoạn **Thiết kế cơ sở dữ liệu mức vật lý** của dự án FitLife Hub. Nó là căn cứ để viết script SQL Server (tạo bảng, khóa, chỉ mục, phân vùng, Stored Procedure, Function, Trigger) ở giai đoạn tiếp theo.

**Mục tiêu chính:** Xác định đầy đủ cấu trúc vật lý của Database trước khi lập trình, bao gồm:
- Kiểu dữ liệu, độ dài, độ chính xác cho từng cột.
- Khóa chính, khóa ngoại, khóa ứng viên, ràng buộc CHECK, DEFAULT, NOT NULL.
- Chiến lược phân vùng (Partition) và chỉ mục (Index) cho các bảng lớn.
- Thiết kế riêng cho bảng CHECKIN theo Phương án A đã thống nhất.
- Thiết kế Stored Procedure, Function, Trigger.
- Cơ chế xử lý giao dịch đồng thời (concurrency).
- Thiết kế dữ liệu tổng hợp phục vụ báo cáo.
- Kế hoạch sinh dữ liệu kiểm thử và đánh giá hiệu năng.

**Quy tắc cốt lõi:**
- Thiết kế vật lý phải xuất phát từ thiết kế mức logic (`ThietKeMucLogic.md`) và yêu cầu nghiệp vụ (`ThietKeMucQuanNiem.md`, `DeCuong_DoAn.md`).
- Không tự thay đổi thiết kế logic.
- Không tự thêm hoặc xóa quan hệ chính thức mà chưa có quyết định của nhóm.
- Không viết SQL trong tài liệu này.
- Không kết nối hoặc thay đổi Database.

---

## 2. Phạm vi và nguyên tắc thiết kế

### 2.1 Phạm vi thiết kế

Thiết kế vật lý bao gồm đầy đủ 16 quan hệ hiện tại trong thiết kế mức logic:

| STT | Bảng | Mảng nghiệp vụ |
|-----|------|----------------|
| 1 | HOIVIEN | Hội viên |
| 2 | DANGKYGOI | Hội viên |
| 3 | CHECKIN | Hội viên |
| 4 | LICHHENPT | Hội viên |
| 5 | HOADON | Bán hàng |
| 6 | CHITIETBANHANG | Bán hàng |
| 7 | SANPHAM | Bán hàng |
| 8 | TONKHO | Bán hàng |
| 9 | CHINHANH | Chi nhánh và danh mục |
| 10 | CHINHANH_TIENICH | Chi nhánh và danh mục |
| 11 | GOIDICHVU | Chi nhánh và danh mục |
| 12 | GOIPT | Chi nhánh và danh mục |
| 13 | NHANVIEN | Nhân sự |
| 14 | HLV | Nhân sự |
| 15 | QUANLYCN | Nhân sự |
| 16 | CONGTAC | Nhân sự |

Ngoài ra, tài liệu đánh giá 4 bảng bổ sung phát hiện từ báo cáo phân tích (`docs/Project_Analysis.md`): PHONGTAP, LOYALTY_HISTORY, LICHSU_KHO, LUONG_HISTORY.

### 2.2 Nguyên tắc thiết kế vật lý

| Nguyên tắc | Mô tả |
|------------|-------|
| Không thay đổi thiết kế logic | Không xóa bảng, đổi tên bảng, thay đổi khóa chính hoặc thay đổi quan hệ nghiệp vụ đã thống nhất. |
| Kiểu dữ liệu khớp nhau | Kiểu dữ liệu của FK phải khớp chính xác với PK được tham chiếu. |
| Không tự suy đoán | Nếu thiết kế logic chưa cung cấp đủ thông tin (độ dài, kiểu dữ liệu, ngưỡng nghiệp vụ), ghi rõ là CHƯA ĐỦ THÔNG TIN và cần nhóm xác nhận. |
| Không viết SQL | Tài liệu này chỉ phân tích và thiết kế, không chứa script SQL thực thi. |
| Phân loại quyết định | Mỗi quyết định được phân loại: ĐÃ THỐNG NHẤT / ĐỀ XUẤT / CHỜ NHÓM XÁC NHẬN / CHƯA ĐỦ THÔNG TIN. |

---

## 3. Nền tảng SQL Server và giả định kỹ thuật

| Mục | Giả định / Thông tin |
|-----|---------------------|
| Hệ quản trị | Microsoft SQL Server |
| Ngôn ngữ truy vấn | T-SQL |
| Kiểu mã hóa | Unicode (NVARCHAR cho dữ liệu đa ngôn ngữ) |
| Lưu trữ tiền tệ | DECIMAL không phần lẻ (VNĐ) |
| Mã định danh | CHAR(10) cho mã định danh lớn (MaHV, MaGoi, MaSP, MaHD, MaDKG, MaLH, MaNV); CHAR(5) cho MaCN; BIGINT tự tăng cho MaCheckIn, MaCTBH |
| Ngày giờ | DATETIME2 cho ngày giờ có độ chính xác cao; DATE cho chỉ ngày; TIME cho giờ hoạt động |
| Phân vùng | Được áp dụng cho bảng CHECKIN và các bảng có dữ liệu tăng trưởng lớn |
| Chỉ mục | Clustered Index, Nonclustered Index (unique và nonunique), Filtered Index |
| Stored Procedure | Được dùng cho các nghiệp vụ phức tạp có nhiều bước |
| Function | Được dùng cho tính toán đơn giản, tra cứu giá trị |
| Trigger | Được dùng cho ràng buộc toàn vẹn đa bảng, audit log, dữ liệu tổng hợp |

---

## 4. Danh sách 16 bảng cơ sở

Dưới đây là tổng quan 16 bảng theo 4 mảng nghiệp vụ. Chi tiết từng bảng được trình bày ở Phần 6.

### Mảng hội viên
- HOIVIEN
- DANGKYGOI
- CHECKIN
- LICHHENPT

### Mảng bán hàng
- HOADON
- CHITIETBANHANG
- SANPHAM
- TONKHO

### Mảng chi nhánh và danh mục
- CHINHANH
- CHINHANH_TIENICH
- GOIDICHVU
- GOIPT

### Mảng nhân sự
- NHANVIEN
- HLV
- QUANLYCN
- CONGTAC

---

## 5. Các bảng bổ sung và trạng thái phê duyệt

Báo cáo phân tích (`docs/Project_Analysis.md`) đã phát hiện 4 khoảng trống giữa yêu cầu mức quan niệm và thiết kế mức logic. Dưới đây là đánh giá chi tiết cho từng bảng bổ sung.

### 5.1 PHONGTAP – Thông tin phòng/khu tập và sức chứa

**Yêu cầu nghiệp vụ nguồn:** Quy trình 10 (Thống kê và Báo cáo Quản trị) yêu cầu tính tỷ lệ lấp đầy phòng tập dựa trên số lượt sử dụng và sức chứa của từng khu vực/phòng tập (theo `ThietKeMucQuanNiem.md`, trang 14).

**Vấn đề của thiết kế logic hiện tại:** Không có bảng nào lưu thông tin phòng/khu tập và sức chứa. Bảng CHECKIN chỉ lưu lượt vào cửa của hội viên, không liên kết với phòng cụ thể. Do đó, không thể tính tỷ lệ lấp đầy phòng tập theo yêu cầu báo cáo.

**Bảng mới có thực sự cần thiết không?** Đề xuất (CHỜ NHÓM XÁC NHẬN).

**Các thuộc tính dự kiến:**
- MaPhong: CHAR(10), PK
- MaCN: CHAR(5), FK → CHINHANH
- TenPhong: NVARCHAR(100), NOT NULL
- LoaiPhong: NVARCHAR(30) ∈ {Phòng tập, Studio Yoga, Studio GroupX, Spa, Sauna, Cửa hàng}, NOT NULL
- SucChua: INT > 0, NOT NULL
- TrangThai: NVARCHAR(20) ∈ {Đang hoạt động, Tạm ngưng}, NOT NULL

**Primary Key:** MaPhong
**Foreign Key:** MaCN → CHINHANH

**Tác động đến 16 bảng hiện có:** Không trực tiếp, trừ khi nhóm quyết định liên kết CHECKIN với PHONGTAP (thêm cột MaPhong vào CHECKIN hoặc bảng trung gian mới).

**Tác động đến truy vấn và hiệu năng:** Hỗ trợ truy vấn tỷ lệ lấp đầy phòng tập theo khung giờ và chi nhánh, phục vụ báo cáo quản trị.

**Đề xuất:** Giữ (CHỜ NHÓM XÁC NHẬN).

**Lưu ý riêng về PHONGTAP và CHECKIN:** Không mặc định thêm MaPhong trực tiếp vào CHECKIN. CHECKIN hiện ghi nhận lượt vào cửa của hội viên, không nhất thiết thể hiện hội viên sử dụng phòng nào. Cần phân tích xem nghiệp vụ tính tỷ lệ lấp đầy cần bảng ghi nhận việc sử dụng từng phòng/khu vực riêng hay không.

**Trạng thái:** CHỜ NHÓM XÁC NHẬN.

### 5.2 LOYALTY_HISTORY – Lịch sử biến động điểm hội viên

**Yêu cầu nghiệp vụ nguồn:** Quy trình 6 (Thanh toán Hóa đơn, Kích hoạt Gói dịch vụ và Tích điểm Loyalty) nêu "mọi biến động điểm phải có lịch sử" (theo `ThietKeMucQuanNiem.md`, trang 18).

**Vấn đề của thiết kế logic hiện tại:** Bảng HOIVIEN chỉ lưu DiemLoyalty (số dư hiện tại). Không có bảng lưu lịch sử tăng/giảm điểm. Khi cần tra cứu lịch sử biến động điểm, không có dữ liệu để truy vết.

**Bảng mới có thực sự cần thiết không?** Có (Bắt buộc theo quy trình 6).

**Các thuộc tính dự kiến:**
- MaLichSu: BIGINT tự tăng, PK
- MaHV: CHAR(10), FK → HOIVIEN
- NgayThayDoi: DATETIME2, NOT NULL
- SoDiem: INT, NOT NULL (dương là cộng, âm là trừ)
- LyDo: NVARCHAR(200), NOT NULL
- MaHDThamChieu: CHAR(10), FK → HOADON, cho phép NULL

**Primary Key:** MaLichSu
**Foreign Key:** MaHV → HOIVIEN, MaHDThamChiếu → HOADON

**Tác động đến 16 bảng hiện có:** Thêm FK từ LOYALTY_HISTORY đến HOIVIEN và HOADON.

**Tác động đến truy vấn và hiệu năng:** Hỗ trợ tra cứu lịch sử biến động điểm của một hội viên, phục vụ đối soát và báo cáo.

**Đề xuất:** Bổ sung (Bắt buộc).

**Trạng thái:** BẮT BUỘC (theo yêu cầu quy trình 6).

### 5.3 LICHSU_KHO – Lịch sử nhập kho, xuất kho, điều chuyển và kiểm kê

**Yêu cầu nghiệp vụ nguồn:** Quy trình 9 (Quản lý Kho và Tồn kho Sản phẩm Bán lẻ) yêu cầu ghi nhận nhập kho, xuất kho, điều chuyển, kiểm kê với "người thực hiện và thời điểm" (theo `ThietKeMucQuanNiem.md`, trang 13-14).

**Vấn đề của thiết kế logic hiện tại:** Bảng TONKHO chỉ lưu số lượng tồn hiện tại (SoLuongTon) và ngưỡng cảnh báo. Không có bảng lịch sử nhập/xuất/điều chuyển/kiểm kê. Khi cần đối chiếu tồn kho thực tế với hệ thống, không có dữ liệu lịch sử.

**Bảng mới có thực sự cần thiết không?** Có (Bắt buộc theo quy trình 9).

**Các thuộc tính dự kiến:**
- MaLichSu: BIGINT tự tăng, PK
- MaCN: CHAR(5), FK → CHINHANH
- MaSP: CHAR(10), FK → SANPHAM
- LoaiGiaoDich: NVARCHAR(20) ∈ {Nhập kho, Xuất kho, Điều chuyển, Kiểm kê}, NOT NULL
- SoLuong: INT, NOT NULL
- NgayGiaoDich: DATETIME2, NOT NULL
- NguoiThucHien: CHAR(10), FK → NHANVIEN
- LyDo: NVARCHAR(200), cho phép NULL

**Primary Key:** MaLichSu
**Foreign Key:** MaCN → CHINHANH, MaSP → SANPHAM, NguoiThucHien → NHANVIEN

**Tác động đến 16 bảng hiện có:** Thêm FK từ LICHSU_KHO đến CHINHANH, SANPHAM, NHANVIEN.

**Tác động đến truy vấn và hiệu năng:** Hỗ trợ tra cứu lịch sử biến động tồn kho theo sản phẩm, chi nhánh, thời gian. Cần chỉ mục trên (MaCN, MaSP, NgayGiaoDich) để tối ưu truy vấn báo cáo tồn kho.

**Đề xuất:** Bổ sung (Bắt buộc).

**Trạng thái:** BẮT BUỘC (theo yêu cầu quy trình 9).

### 5.4 LUONG_HISTORY – Lịch sử thay đổi lương nhân viên

**Yêu cầu nghiệp vụ nguồn:** Quy trình 2 (Quản lý Nhân sự và Điều chuyển Công tác) nêu "hệ thống có thể lưu lịch sử thay đổi lương để phục vụ đối chiếu" (theo `ThietKeMucQuanNiem.md`, trang 7).

**Vấn đề của thiết kế logic hiện tại:** Bảng NHANVIEN chỉ lưu LuongCoBan (mức hiện tại). Không có bảng lịch sử thay đổi lương. Khi cần tính hoa hồng theo từng kỳ, không thể biết lương của nhân viên tại một thời điểm trong quá khứ.

**Bảng mới có thực sự cần thiết không?** Đề xuất (CHỜ NHÓM XÁC NHẬN).

**Các thuộc tính dự kiến:**
- MaLichSu: BIGINT tự tăng, PK
- MaNV: CHAR(10), FK → NHANVIEN
- LuongCu: DECIMAL(12,0) ≥ 0, NOT NULL
- LuongMoi: DECIMAL(12,0) ≥ 0, NOT NULL
- NgayApDung: DATE, NOT NULL
- LyDo: NVARCHAR(200), cho phép NULL

**Primary Key:** MaLichSu
**Foreign Key:** MaNV → NHANVIEN

**Tác động đến 16 bảng hiện có:** Thêm FK từ LUONG_HISTORY đến NHANVIEN.

**Tác động đến truy vấn và hiệu năng:** Hỗ trợ tra cứu lịch sử lương của nhân viên, phục vụ tính hoa hồng và đối chiếu.

**Đề xuất:** Giữ (CHỜ NHÓM XÁC NHẬN).

**Trạng thái:** CHỜ NHÓM XÁC NHẬN (phần mở rộng).

---

## 6. Thiết kế kiểu dữ liệu chi tiết từng bảng

Dưới đây là bảng mô tả vật lý cho tất cả các cột của 16 bảng. Kiểu dữ liệu theo thiết kế mức logic (`ThietKeMucLogic.md`).

### 6.1 HOIVIEN

| Column Name | SQL Server Data Type | Length / Precision | NULL / NOT NULL | Default Value | Key | Constraint | Description | Source |
|-------------|---------------------|-------------------|-----------------|---------------|-----|------------|-------------|--------|
| MaHV | CHAR(10) | 10 | NOT NULL | | PK | | Mã hội viên | Thiết kế logic |
| HoTen | NVARCHAR(100) | 100 | NOT NULL | | | | Họ tên hội viên | Thiết kế logic |
| SoDT | VARCHAR(10) | 10 | NOT NULL | | UK | 10 chữ số | Số điện thoại | Thiết kế logic |
| Email | VARCHAR(100) | 100 | NULL | | | Có ký tự @ | Email liên hệ | Thiết kế logic |
| CCCD | CHAR(12) | 12 | NOT NULL | | UK | 12 chữ số | Số căn cước công dân | Thiết kế logic |
| GioiTinh | NVARCHAR(5) | 5 | NULL | | | CHECK {Nam, Nữ, Khác} | Giới tính | Thiết kế logic |
| NgaySinh | DATE | | NOT NULL | | | < NgayDangKy | Ngày sinh | Thiết kế logic |
| NgayDangKy | DATE | | NOT NULL | Ngày hiện tại | | | Ngày đăng ký hồ sơ | Thiết kế logic |
| TrangThai | NVARCHAR(20) | 20 | NOT NULL | | | CHECK {Đang hoạt động, Ngưng hoạt động} | Trạng thái hồ sơ | Thiết kế logic |
| MaThe | VARCHAR(20) | 20 | NOT NULL | | UK | | Mã thẻ thành viên check-in | Thiết kế logic |
| HangTV | VARCHAR(10) | 10 | NOT NULL | | | CHECK {Silver, Gold, Platinum} | Hạng thành viên | Thiết kế logic, RB03 |
| DiemLoyalty | INT | | NOT NULL | 0 | | ≥ 0 | Số dư điểm tích lũy | Thiết kế logic, RB05 |
| ChiTieuNam | DECIMAL(15,0) | (15,0) | NOT NULL | 0 | | ≥ 0 | Tổng chi tiêu kỳ 12 tháng | Thiết kế logic, RB04, RB06 |

**Khóa chính:** MaHV
**Khóa ứng viên:** MaHV, SoDT, CCCD, MaThe
**Khóa ngoại:** Không
**Ghi chú:** HOIVIEN giữ ở 2NF theo thiết kế logic (phi chuẩn hóa có chủ định), HangTV được lưu dư thừa và kiểm soát bởi RB03, RB04, RB06.

### 6.2 DANGKYGOI

| Column Name | SQL Server Data Type | Length / Precision | NULL / NOT NULL | Default Value | Key | Constraint | Description | Source |
|-------------|---------------------|-------------------|-----------------|---------------|-----|------------|-------------|--------|
| MaDKG | CHAR(10) | 10 | NOT NULL | | PK | | Mã đăng ký gói | Thiết kế logic |
| MaHV | CHAR(10) | 10 | NOT NULL | | FK | → HOIVIEN | Hội viên đăng ký | Thiết kế logic |
| MaGoi | CHAR(10) | 10 | NOT NULL | | FK | → GOIDICHVU | Gói dịch vụ được mua | Thiết kế logic |
| MaHD | CHAR(10) | 10 | NOT NULL | | FK | → HOADON | Hóa đơn thanh toán gói | Thiết kế logic |
| NgayBD | DATE | | NOT NULL | | | | Ngày bắt đầu hiệu lực | Thiết kế logic |
| NgayHetHan | DATE | | NOT NULL | | | > NgayBD | Ngày hết hạn | Thiết kế logic, RB23 |
| SoBuoiConLai | INT | | NULL | | | ≥ 0 | Số buổi PT còn lại | Thiết kế logic, RB23 |
| GiaBan | DECIMAL(12,0) | (12,0) | NOT NULL | | | ≥ 0 | Giá bán tại thời điểm đăng ký | Thiết kế logic |
| TrangThai | NVARCHAR(20) | 20 | NOT NULL | | | CHECK {Chưa kích hoạt, Đang hoạt động, Hết hạn} | Trạng thái sử dụng gói | Thiết kế logic |

**Khóa chính:** MaDKG
**Khóa ứng viên:** MaDKG
**Khóa ngoại:** MaHV → HOIVIEN, MaGoi → GOIDICHVU, MaHD → HOADON
**Ghi chú:** SoBuoiConLai chỉ có giá trị với gói PT 1-1; gói khác để NULL. GiaBan lưu giá tại thời điểm đăng ký để bảo toàn giá trị lịch sử.

### 6.3 CHECKIN

| Column Name | SQL Server Data Type | Length / Precision | NULL / NOT NULL | Default Value | Key | Constraint | Description | Source |
|-------------|---------------------|-------------------|-----------------|---------------|-----|------------|-------------|--------|
| MaCheckIn | BIGINT | | NOT NULL | Tự tăng | PK | | Mã lượt check-in | Thiết kế logic |
| MaHV | CHAR(10) | 10 | NOT NULL | | FK | → HOIVIEN | Hội viên ra/vào | Thiết kế logic |
| MaCN | CHAR(5) | 5 | NOT NULL | | FK | → CHINHANH | Chi nhánh phát sinh lượt vào | Thiết kế logic |
| TGVao | DATETIME2 | | NOT NULL | | | | Thời điểm vào | Thiết kế logic |
| TGRa | DATETIME2 | | NULL | | | ≥ TGVao | Thời điểm ra | Thiết kế logic, RB34 |
| CuaKiemSoat | VARCHAR(10) | 10 | NOT NULL | | | | Cửa kiểm soát ghi nhận lượt vào | Thiết kế logic |

**Khóa chính:** MaCheckIn (đơn)
**Khóa ứng viên:** MaCheckIn, (MaHV, TGVao)
**Khóa ngoại:** MaHV → HOIVIEN, MaCN → CHINHANH
**Thiết kế vật lý chi tiết:** Xem Phần 10 (Phương án A).

### 6.4 LICHHENPT

| Column Name | SQL Server Data Type | Length / Precision | NULL / NOT NULL | Default Value | Key | Constraint | Description | Source |
|-------------|---------------------|-------------------|-----------------|---------------|-----|------------|-------------|--------|
| MaLH | CHAR(10) | 10 | NOT NULL | | PK | | Mã lịch hẹn | Thiết kế logic |
| MaDKG | CHAR(10) | 10 | NOT NULL | | FK | → DANGKYGOI | Đăng ký gói PT dùng cho buổi tập | Thiết kế logic |
| MaPT | CHAR(10) | 10 | NOT NULL | | FK | → HLV(MaNV) | Huấn luyện viên phụ trách | Thiết kế logic |
| MaCN | CHAR(5) | 5 | NOT NULL | | FK | → CHINHANH | Chi nhánh diễn ra buổi tập | Thiết kế logic |
| NgayGioTap | DATETIME2 | | NOT NULL | | | | Ngày giờ bắt đầu buổi tập | Thiết kế logic |
| TrangThai | NVARCHAR(20) | 20 | NOT NULL | Đã đặt | | CHECK {Đã đặt, Đã hoàn thành, Hủy} | Trạng thái lịch hẹn | Thiết kế logic, RB25 |
| DiemDanhGia | TINYINT | | NULL | | | 1 đến 5 | Điểm đánh giá buổi tập | Thiết kế logic, RB31 |

**Khóa chính:** MaLH
**Khóa ứng viên:** MaLH
**Khóa ngoại:** MaDKG → DANGKYGOI, MaPT → HLV(MaNV), MaCN → CHINHANH
**Ghi chú:** DiemDanhGia NULL cho đến khi buổi tập hoàn thành.

### 6.5 HOADON

| Column Name | SQL Server Data Type | Length / Precision | NULL / NOT NULL | Default Value | Key | Constraint | Description | Source |
|-------------|---------------------|-------------------|-----------------|---------------|-----|------------|-------------|--------|
| MaHD | CHAR(10) | 10 | NOT NULL | | PK | | Mã hóa đơn | Thiết kế logic |
| MaHV | CHAR(10) | 10 | NOT NULL | | FK | → HOIVIEN | Hội viên mua hàng | Thiết kế logic |
| MaNV | CHAR(10) | 10 | NOT NULL | | FK | → NHANVIEN | Nhân viên lập hóa đơn | Thiết kế logic |
| MaCN | CHAR(5) | 5 | NOT NULL | | FK | → CHINHANH | Chi nhánh phát sinh giao dịch | Thiết kế logic |
| NgayLap | DATETIME2 | | NOT NULL | | | | Thời điểm lập hóa đơn | Thiết kế logic |
| GiamGia | DECIMAL(12,0) | (12,0) | NOT NULL | 0 | | ≥ 0 | Số tiền được giảm | Thiết kế logic, RB21 |
| HinhThucTT | NVARCHAR(20) | 20 | NULL | | | CHECK {Tiền mặt, VNPay, Thẻ} | Hình thức thanh toán | Thiết kế logic, RB18 |
| TongTien | DECIMAL(15,0) | (15,0) | NOT NULL | | | ≥ 0 | Số tiền phải trả sau giảm giá | Thiết kế logic, RB21 |
| TrangThai | NVARCHAR(20) | 20 | NOT NULL | Chờ thanh toán | | CHECK {Chờ thanh toán, Đã thanh toán, Đã hủy} | Trạng thái hóa đơn | Thiết kế logic, RB19 |
| DaTruKho | BIT | | NOT NULL | 0 | | ∈ {0, 1} | Đánh dấu đã trừ tồn kho | Thiết kế logic, RB15 |

**Khóa chính:** MaHD
**Khóa ứng viên:** MaHD
**Khóa ngoại:** MaHV → HOIVIEN, MaNV → NHANVIEN, MaCN → CHINHANH
**Ghi chú:** HinhThucTT NULL khi chưa thanh toán, bắt buộc khi Đã thanh toán.

### 6.6 CHITIETBANHANG

| Column Name | SQL Server Data Type | Length / Precision | NULL / NOT NULL | Default Value | Key | Constraint | Description | Source |
|-------------|---------------------|-------------------|-----------------|---------------|-----|------------|-------------|--------|
| MaCTBH | BIGINT | | NOT NULL | Tự tăng | PK | | Mã dòng chi tiết bán hàng | Thiết kế logic |
| MaHD | CHAR(10) | 10 | NOT NULL | | FK | → HOADON | Hóa đơn chứa dòng chi tiết | Thiết kế logic |
| MaSP | CHAR(10) | 10 | NULL | | FK | → SANPHAM | Sản phẩm bán lẻ | Thiết kế logic, RB22 |
| MaGoi | CHAR(10) | 10 | NULL | | FK | → GOIDICHVU | Gói dịch vụ được bán | Thiết kế logic, RB22 |
| SoLuong | INT | | NOT NULL | | | > 0 | Số lượng | Thiết kế logic, RB22 |
| DonGia | DECIMAL(12,0) | (12,0) | NOT NULL | | | ≥ 0 | Đơn giá tại thời điểm bán | Thiết kế logic, RB20, RB22 |

**Khóa chính:** MaCTBH
**Khóa ứng viên:** MaCTBH
**Khóa ngoại:** MaHD → HOADON, MaSP → SANPHAM, MaGoi → GOIDICHVU
**Ghi chú:** Mỗi dòng có đúng một trong MaSP, MaGoi khác NULL (ràng buộc XOR, RB22). DonGia lưu giá tại thời điểm bán, không cập nhật lại khi giá danh mục thay đổi.

### 6.7 SANPHAM

| Column Name | SQL Server Data Type | Length / Precision | NULL / NOT NULL | Default Value | Key | Constraint | Description | Source |
|-------------|---------------------|-------------------|-----------------|---------------|-----|------------|-------------|--------|
| MaSP | CHAR(10) | 10 | NOT NULL | | PK | | Mã sản phẩm | Thiết kế logic |
| TenSP | NVARCHAR(100) | 100 | NOT NULL | | | | Tên sản phẩm | Thiết kế logic |
| LoaiSP | NVARCHAR(50) | 50 | NOT NULL | | | | Loại sản phẩm | Thiết kế logic |
| GiaBan | DECIMAL(12,0) | (12,0) | NOT NULL | | | ≥ 0 | Giá bán hiện hành | Thiết kế logic, RB11 |
| TrangThaiKD | NVARCHAR(20) | 20 | NOT NULL | Đang kinh doanh | | CHECK {Đang kinh doanh, Ngừng kinh doanh} | Trạng thái kinh doanh | Thiết kế logic, RB12 |

**Khóa chính:** MaSP
**Khóa ứng viên:** MaSP
**Khóa ngoại:** Không

### 6.8 TONKHO

| Column Name | SQL Server Data Type | Length / Precision | NULL / NOT NULL | Default Value | Key | Constraint | Description | Source |
|-------------|---------------------|-------------------|-----------------|---------------|-----|------------|-------------|--------|
| MaCN | CHAR(5) | 5 | NOT NULL | | PK, FK | → CHINHANH | Chi nhánh giữ hàng | Thiết kế logic |
| MaSP | CHAR(10) | 10 | NOT NULL | | PK, FK | → SANPHAM | Sản phẩm tồn kho | Thiết kế logic |
| SoLuongTon | INT | | NOT NULL | | | ≥ 0 | Số lượng tồn hiện tại | Thiết kế logic, RB13 |
| NguongTonToiThieu | INT | | NOT NULL | | | ≥ 0 | Ngưỡng tồn tối thiểu cảnh báo | Thiết kế logic, RB16 |
| DaCanhBaoTonThap | BIT | | NOT NULL | 0 | | ∈ {0, 1} | Đã gửi cảnh báo tồn thấp | Thiết kế logic, RB16 |

**Khóa chính:** (MaCN, MaSP) – khóa ghép
**Khóa ứng viên:** (MaCN, MaSP)
**Khóa ngoại:** MaCN → CHINHANH, MaSP → SANPHAM

### 6.9 CHINHANH

| Column Name | SQL Server Data Type | Length / Precision | NULL / NOT NULL | Default Value | Key | Constraint | Description | Source |
|-------------|---------------------|-------------------|-----------------|---------------|-----|------------|-------------|--------|
| MaCN | CHAR(5) | 5 | NOT NULL | | PK | | Mã chi nhánh | Thiết kế logic |
| TenCN | NVARCHAR(100) | 100 | NOT NULL | | | | Tên chi nhánh | Thiết kế logic |
| DiaChi | NVARCHAR(200) | 200 | NOT NULL | | | | Địa chỉ chi nhánh | Thiết kế logic |
| SoDT | VARCHAR(10) | 10 | NOT NULL | | | 10 chữ số | Số điện thoại chi nhánh | Thiết kế logic |
| GioMo | TIME | | NOT NULL | | | | Giờ mở cửa | Thiết kế logic |
| GioDong | TIME | | NOT NULL | | | > GioMo | Giờ đóng cửa | Thiết kế logic, RB07 |
| TrangThai | NVARCHAR(20) | 20 | NOT NULL | | | CHECK {Đang hoạt động, Tạm ngưng, Ngừng hoạt động} | Trạng thái hoạt động | Thiết kế logic |

**Khóa chính:** MaCN
**Khóa ứng viên:** MaCN
**Khóa ngoại:** Không

### 6.10 CHINHANH_TIENICH

| Column Name | SQL Server Data Type | Length / Precision | NULL / NOT NULL | Default Value | Key | Constraint | Description | Source |
|-------------|---------------------|-------------------|-----------------|---------------|-----|------------|-------------|--------|
| MaCN | CHAR(5) | 5 | NOT NULL | | PK, FK | → CHINHANH | Chi nhánh cung cấp tiện ích | Thiết kế logic |
| TienIch | NVARCHAR(30) | 30 | NOT NULL | | PK | | CHECK {Gym, Yoga, GroupX, PT, Spa/Sauna, Cửa hàng bán lẻ} | Tên tiện ích | Thiết kế logic |
| TrangThai | NVARCHAR(20) | 20 | NOT NULL | | | CHECK {Đang cung cấp, Ngừng cung cấp} | Trạng thái cung cấp | Thiết kế logic, RB08 |

**Khóa chính:** (MaCN, TienIch) – khóa ghép
**Khóa ứng viên:** (MaCN, TienIch)
**Khóa ngoại:** MaCN → CHINHANH
**Ghi chú:** Được tách từ thuộc tính đa trị TienIch của CHINHANH để đạt 1NF.

### 6.11 GOIDICHVU

| Column Name | SQL Server Data Type | Length / Precision | NULL / NOT NULL | Default Value | Key | Constraint | Description | Source |
|-------------|---------------------|-------------------|-----------------|---------------|-----|------------|-------------|--------|
| MaGoi | CHAR(10) | 10 | NOT NULL | | PK | | Mã gói dịch vụ | Thiết kế logic |
| TenGoi | NVARCHAR(100) | 100 | NOT NULL | | | | Tên gói | Thiết kế logic |
| LoaiGoi | NVARCHAR(20) | 20 | NOT NULL | | | CHECK {Gym, Yoga, GroupX, PT 1-1, Spa/Sauna} | Loại gói | Thiết kế logic, RB09 |
| ThoiHan | INT | | NOT NULL | | | > 0 | Thời hạn sử dụng (ngày) | Thiết kế logic, RB09 |
| GiaTien | DECIMAL(12,0) | (12,0) | NOT NULL | | | ≥ 0 | Giá niêm yết hiện hành | Thiết kế logic, RB09 |
| TrangThaiKD | NVARCHAR(20) | 20 | NOT NULL | Đang kinh doanh | | CHECK {Đang kinh doanh, Ngừng kinh doanh} | Trạng thái kinh doanh | Thiết kế logic, RB12 |

**Khóa chính:** MaGoi
**Khóa ứng viên:** MaGoi
**Khóa ngoại:** Không

### 6.12 GOIPT

| Column Name | SQL Server Data Type | Length / Precision | NULL / NOT NULL | Default Value | Key | Constraint | Description | Source |
|-------------|---------------------|-------------------|-----------------|---------------|-----|------------|-------------|--------|
| MaGoi | CHAR(10) | 10 | NOT NULL | | PK, FK | → GOIDICHVU | Mã gói PT 1-1 | Thiết kế logic |
| SoBuoiPT | INT | | NOT NULL | | | > 0 | Số buổi PT của gói | Thiết kế logic, RB10 |

**Khóa chính:** MaGoi
**Khóa ứng viên:** MaGoi
**Khóa ngoại:** MaGoi → GOIDICHVU
**Ghi chú:** Chỉ gói có LoaiGoi = PT 1-1 mới có dòng trong GOIPT (RB10). GOIPT là quan hệ chuyên biệt hóa của GOIDICHVU.

### 6.13 NHANVIEN

| Column Name | SQL Server Data Type | Length / Precision | NULL / NOT NULL | Default Value | Key | Constraint | Description | Source |
|-------------|---------------------|-------------------|-----------------|---------------|-----|------------|-------------|--------|
| MaNV | CHAR(10) | 10 | NOT NULL | | PK | | Mã nhân viên | Thiết kế logic |
| HoTen | NVARCHAR(100) | 100 | NOT NULL | | | | Họ tên nhân viên | Thiết kế logic |
| SoDT | VARCHAR(10) | 10 | NOT NULL | | UK | 10 chữ số | Số điện thoại | Thiết kế logic |
| ChucVu | NVARCHAR(30) | 30 | NOT NULL | | | Thuộc danh mục chức vụ | Chức vụ | Thiết kế logic, RB36 |
| LuongCoBan | DECIMAL(12,0) | (12,0) | NOT NULL | | | ≥ 0 | Lương cơ bản | Thiết kế logic, RB36 |

**Khóa chính:** MaNV
**Khóa ứng viên:** MaNV, SoDT
**Khóa ngoại:** Không

### 6.14 HLV

| Column Name | SQL Server Data Type | Length / Precision | NULL / NOT NULL | Default Value | Key | Constraint | Description | Source |
|-------------|---------------------|-------------------|-----------------|---------------|-----|------------|-------------|--------|
| MaNV | CHAR(10) | 10 | NOT NULL | | PK, FK | → NHANVIEN | Mã nhân viên là huấn luyện viên | Thiết kế logic |
| ChuyenMon | NVARCHAR(100) | 100 | NOT NULL | | | | Chuyên môn huấn luyện | Thiết kế logic |
| TyLeHoaHong | DECIMAL(5,2) | (5,2) | NOT NULL | | | 0 đến 100 | Tỷ lệ hoa hồng (%) | Thiết kế logic |

**Khóa chính:** MaNV
**Khóa ứng viên:** MaNV
**Khóa ngoại:** MaNV → NHANVIEN
**Ghi chú:** HLV là quan hệ chuyên biệt hóa từ NHANVIEN.

### 6.15 QUANLYCN

| Column Name | SQL Server Data Type | Length / Precision | NULL / NOT NULL | Default Value | Key | Constraint | Description | Source |
|-------------|---------------------|-------------------|-----------------|---------------|-----|------------|-------------|--------|
| MaNV | CHAR(10) | 10 | NOT NULL | | PK, FK | → NHANVIEN | Mã nhân viên quản lý | Thiết kế logic |
| MaCN | CHAR(5) | 5 | NOT NULL | | UK, FK | → CHINHANH | Chi nhánh được giao quản lý | Thiết kế logic |

**Khóa chính:** MaNV
**Khóa ứng viên:** MaNV, MaCN
**Khóa ngoại:** MaNV → NHANVIEN, MaCN → CHINHANH
**Ghi chú:** QUANLYCN biểu diễn quan hệ một-một giữa nhân viên quản lý và chi nhánh (MaCN là UNIQUE).

### 6.16 CONGTAC

| Column Name | SQL Server Data Type | Length / Precision | NULL / NOT NULL | Default Value | Key | Constraint | Description | Source |
|-------------|---------------------|-------------------|-----------------|---------------|-----|------------|-------------|--------|
| MaNV | CHAR(10) | 10 | NOT NULL | | PK, FK | → NHANVIEN | Nhân viên được phân công | Thiết kế logic |
| MaCN | CHAR(5) | 5 | NOT NULL | | PK, FK | → CHINHANH | Chi nhánh công tác | Thiết kế logic |
| NgayBD | DATE | | NOT NULL | | PK | | Ngày bắt đầu công tác | Thiết kế logic |
| NgayKT | DATE | | NULL | | | ≥ NgayBD | Ngày kết thúc công tác | Thiết kế logic, RB37 |
| LoaiPhanCong | NVARCHAR(20) | 20 | NOT NULL | | | CHECK {Chính, Kiêm nhiệm} | Loại phân công | Thiết kế logic, RB38 |

**Khóa chính:** (MaNV, MaCN, NgayBD) – khóa ghép 3 cột
**Khóa ứng viên:** (MaNV, MaCN, NgayBD)
**Khóa ngoại:** MaNV → NHANVIEN, MaCN → CHINHANH
**Ghi chú:** NgayKT = NULL khi đang công tác. Khóa ghép giúp phân biệt các lần công tác khác nhau của cùng một nhân viên tại cùng một chi nhánh.

---

## 7. Thiết kế PK, FK, UNIQUE, CHECK, DEFAULT

### 7.1 Bảng tổng hợp khóa chính

| Bảng | Khóa chính | Loại khóa | Cột phân vùng (nếu có) |
|------|-----------|-----------|----------------------|
| HOIVIEN | MaHV | Đơn | Không |
| DANGKYGOI | MaDKG | Đơn | Không |
| CHECKIN | MaCheckIn | Đơn | Không (PK là unique nonclustered nonpartitioned) |
| LICHHENPT | MaLH | Đơn | Không |
| HOADON | MaHD | Đơn | Không |
| CHITIETBANHANG | MaCTBH | Đơn | Không |
| SANPHAM | MaSP | Đơn | Không |
| TONKHO | (MaCN, MaSP) | Ghép | Không |
| CHINHANH | MaCN | Đơn | Không |
| CHINHANH_TIENICH | (MaCN, TienIch) | Ghép | Không |
| GOIDICHVU | MaGoi | Đơn | Không |
| GOIPT | MaGoi | Đơn | Không |
| NHANVIEN | MaNV | Đơn | Không |
| HLV | MaNV | Đơn | Không |
| QUANLYCN | MaNV | Đơn | Không |
| CONGTAC | (MaNV, MaCN, NgayBD) | Ghép | Không |

### 7.2 Bảng tổng hợp khóa ngoại

| Bảng | Cột FK | Tham chiếu bảng | Tham chiếu cột | Hành động xóa | Hành động sửa |
|------|--------|----------------|----------------|---------------|---------------|
| DANGKYGOI | MaHV | HOIVIEN | MaHV | Không xóa nếu có đăng ký | Không sửa |
| DANGKYGOI | MaGoi | GOIDICHVU | MaGoi | Không xóa nếu có đăng ký | Không sửa |
| DANGKYGOI | MaHD | HOADON | MaHD | Không xóa nếu có đăng ký | Không sửa |
| CHECKIN | MaHV | HOIVIEN | MaHV | Không xóa nếu có check-in | Không sửa |
| CHECKIN | MaCN | CHINHANH | MaCN | Không xóa nếu có check-in | Không sửa |
| LICHHENPT | MaDKG | DANGKYGOI | MaDKG | Không xóa nếu có lịch hẹn | Không sửa |
| LICHHENPT | MaPT | HLV | MaNV | Không xóa nếu có lịch hẹn | Không sửa |
| LICHHENPT | MaCN | CHINHANH | MaCN | Không xóa nếu có lịch hẹn | Không sửa |
| HOADON | MaHV | HOIVIEN | MaHV | Không xóa nếu có hóa đơn | Không sửa |
| HOADON | MaNV | NHANVIEN | MaNV | Không xóa nếu có hóa đơn | Không sửa |
| HOADON | MaCN | CHINHANH | MaCN | Không xóa nếu có hóa đơn | Không sửa |
| CHITIETBANHANG | MaHD | HOADON | MaHD | Không xóa nếu có chi tiết | Không sửa |
| CHITIETBANHANG | MaSP | SANPHAM | MaSP | Không xóa nếu có chi tiết | Không sửa |
| CHITIETBANHANG | MaGoi | GOIDICHVU | MaGoi | Không xóa nếu có chi tiết | Không sửa |
| TONKHO | MaCN | CHINHANH | MaCN | Không xóa nếu có tồn kho | Không sửa |
| TONKHO | MaSP | SANPHAM | MaSP | Không xóa nếu có tồn kho | Không sửa |
| CHINHANH_TIENICH | MaCN | CHINHANH | MaCN | Không xóa nếu có tiện ích | Không sửa |
| GOIPT | MaGoi | GOIDICHVU | MaGoi | Không xóa nếu có gói PT | Không sửa |
| HLV | MaNV | NHANVIEN | MaNV | Không xóa nếu có HLV | Không sửa |
| QUANLYCN | MaNV | NHANVIEN | MaNV | Không xóa nếu quản lý CN | Không sửa |
| QUANLYCN | MaCN | CHINHANH | MaCN | Không xóa nếu có quản lý | Không sửa |
| CONGTAC | MaNV | NHANVIEN | MaNV | Không xóa nếu có công tác | Không sửa |
| CONGTAC | MaCN | CHINHANH | MaCN | Không xóa nếu có công tác | Không sửa |

### 7.3 Bảng tổng hợp UNIQUE constraint

| Bảng | Cột UNIQUE | Loại | Ghi chú |
|------|-----------|------|---------|
| HOIVIEN | SoDT | Cột đơn | Số điện thoại duy nhất |
| HOIVIEN | CCCD | Cột đơn | CCCD duy nhất |
| HOIVIEN | MaThe | Cột đơn | Mã thẻ duy nhất |
| CHECKIN | (MaHV, TGVao) | Cặp | Khóa ứng viên, partitioned và aligned theo TGVao |
| NHANVIEN | SoDT | Cột đơn | Số điện thoại duy nhất |
| QUANLYCN | MaCN | Cột đơn | Đảm bảo quan hệ 1-1 với MaNV |

### 7.4 Bảng tổng hợp CHECK constraint

| Bảng | Cột | Điều kiện CHECK | Ràng buộc liên quan |
|------|-----|-----------------|---------------------|
| HOIVIEN | GioiTinh | ∈ {Nam, Nữ, Khác} | Thiết kế logic |
| HOIVIEN | HangTV | ∈ {Silver, Gold, Platinum} | RB03 |
| HOIVIEN | TrangThai | ∈ {Đang hoạt động, Ngưng hoạt động} | Thiết kế logic |
| DANGKYGOI | TrangThai | ∈ {Chưa kích hoạt, Đang hoạt động, Hết hạn} | Thiết kế logic |
| LICHHENPT | TrangThai | ∈ {Đã đặt, Đã hoàn thành, Hủy} | RB25 |
| LICHHENPT | DiemDanhGia | 1 đến 5 | RB31 |
| HOADON | HinhThucTT | ∈ {Tiền mặt, VNPay, Thẻ} | RB18 |
| HOADON | TrangThai | ∈ {Chờ thanh toán, Đã thanh toán, Đã hủy} | RB19 |
| HOADON | DaTruKho | ∈ {0, 1} | RB15 |
| CHITIETBANHANG | (MaSP, MaGoi) | XOR: đúng một khác NULL | RB22 |
| SANPHAM | TrangThaiKD | ∈ {Đang kinh doanh, Ngừng kinh doanh} | RB12 |
| CHINHANH | TrangThai | ∈ {Đang hoạt động, Tạm ngưng, Ngừng hoạt động} | Thiết kế logic |
| CHINHANH_TIENICH | TienIch | ∈ {Gym, Yoga, GroupX, PT, Spa/Sauna, Cửa hàng bán lẻ} | Thiết kế logic |
| CHINHANH_TIENICH | TrangThai | ∈ {Đang cung cấp, Ngừng cung cấp} | RB08 |
| GOIDICHVU | LoaiGoi | ∈ {Gym, Yoga, GroupX, PT 1-1, Spa/Sauna} | RB09 |
| GOIDICHVU | TrangThaiKD | ∈ {Đang kinh doanh, Ngừng kinh doanh} | RB12 |
| NHANVIEN | ChucVu | Thuộc danh mục chức vụ | RB36 |
| HLV | TyLeHoaHong | 0 đến 100 | RB36 |
| CONGTAC | LoaiPhanCong | ∈ {Chính, Kiêm nhiệm} | RB38 |

### 7.5 Bảng tổng hợp DEFAULT constraint

| Bảng | Cột | Giá trị mặc định |
|------|-----|-----------------|
| HOIVIEN | NgayDangKy | Ngày hiện tại |
| HOIVIEN | DiemLoyalty | 0 |
| HOIVIEN | ChiTieuNam | 0 |
| HOIVIEN | TrangThai | Đang hoạt động |
| DANGKYGOI | TrangThai | Chưa kích hoạt |
| CHECKIN | TGRa | NULL |
| LICHHENPT | TrangThai | Đã đặt |
| HOADON | GiamGia | 0 |
| HOADON | TrangThai | Chờ thanh toán |
| HOADON | DaTruKho | 0 |
| SANPHAM | TrangThaiKD | Đang kinh doanh |
| GOIDICHVU | TrangThaiKD | Đang kinh doanh |
| TONKHO | DaCanhBaoTonThap | 0 |

### 7.6 Ràng buộc cần Trigger hoặc Stored Procedure (không thể dùng CHECK Constraint)

| Ràng buộc | Nội dung | Lý do không dùng CHECK Constraint | Đề xuất triển khai |
|-----------|----------|-----------------------------------|-------------------|
| RB04 | Nhất quán dữ liệu tổng hợp (DiemLoyalty, ChiTieuNam, HangTV) với HOADON | Cần truy vấn bảng HOADON khác | Trigger hoặc Stored Procedure |
| RB05 | Cộng điểm Loyalty khi hóa đơn chuyển sang Đã thanh toán, không cộng trùng | Cần kiểm tra trạng thái hóa đơn trước đó | Trigger hoặc Stored Procedure |
| RB06 | Cộng dồn ChiTieuNam và xét lại HangTV | Cần tổng hợp từ nhiều hóa đơn | Trigger hoặc Stored Procedure |
| RB10 | Gói PT 1-1 phải có dòng trong GOIPT, gói không phải PT không có dòng | Cần kiểm tra liên quan giữa GOIDICHVU và GOIPT | Trigger |
| RB12 | Chỉ chọn gói/sản phẩm Đang kinh doanh khi lập chi tiết | Cần kiểm tra TrangThaiKD trong GOIDICHVU/SANPHAM | Trigger hoặc Stored Procedure |
| RB14 | Số lượng yêu cầu không vượt tồn khả dụng tại chi nhánh | Cần truy vấn TONKHO khác | Trigger hoặc Stored Procedure |
| RB15 | Trừ kho đúng một lần khi hóa đơn Đã thanh toán | Cần kiểm tra DaTruKho và TrangThai | Trigger hoặc Stored Procedure |
| RB23 | Kích hoạt gói chỉ khi hóa đơn Đã thanh toán | Cần kiểm tra trạng thái HOADON | Trigger hoặc Stored Procedure |
| RB24 | Gói mới cùng loại nối tiếp bắt đầu sau ngày hết hạn gói trước | Cần truy vấn DANGKYGOI khác | Trigger hoặc Stored Procedure |
| RB26 | Điều kiện đặt lịch PT (gói còn hiệu lực, ngày tập trong hạn, SoBuoiConLai > 0) | Cần truy vấn DANGKYGOI, GOIDICHVU, CHINHANH | Trigger hoặc Stored Procedure |
| RB27 | PT phải có dòng CONGTAC ở đúng chi nhánh tại ngày tập | Cần truy vấn CONGTAC khác | Trigger hoặc Stored Procedure |
| RB28 | Một PT không có hai lịch hẹn chồng lấn | Cần truy vấn LICHHENPT khác | Trigger hoặc Stored Procedure |
| RB29 | Chỉ lịch Đã đặt mới được đổi/hủy | Cần kiểm tra trạng thái hiện tại | Trigger hoặc Stored Procedure |
| RB30 | Giảm SoBuoiConLai đúng 1 khi hoàn thành | Cần cập nhật DANGKYGOI | Trigger hoặc Stored Procedure |
| RB32 | Check-in chỉ khi có đăng ký Đang hoạt động và chi nhánh cung cấp dịch vụ | Cần truy vấn DANGKYGOI, CHINHANH_TIENICH | Trigger hoặc Stored Procedure |
| RB33 | Hội viên và chi nhánh phải tồn tại khi check-in | Cần kiểm tra FK tồn tại | Trigger hoặc Stored Procedure |
| RB34 | TGRa ≥ TGVao | Có thể dùng CHECK constraint | CHECK constraint |
| RB35 | Log gốc CHECKIN không được xóa, không sửa MaHV, MaCN, TGVao, CuaKiemSoat | C需要防止 xóa và sửa các cột nhất định | Trigger |
| RB36 | TyLeHoaHong từ 0 đến 100, chức vụ thuộc danh mục | Có thể dùng CHECK constraint | CHECK constraint |
| RB37 | NgayKT = NULL hoặc ≥ NgayBD | Có thể dùng CHECK constraint | CHECK constraint |
| RB38 | Các dòng LoaiPhanCong = Chính không chồng lấn [NgayBD, NgayKT] | Cần truy vấn CONGTAC khác | Trigger hoặc Stored Procedure |

**Quy tắc:** Không dùng CHECK CONSTRAINT để kiểm tra trực tiếp dữ liệu từ bảng khác. Tất cả ràng buộc đa bảng phải dùng Trigger hoặc Stored Procedure.

---

## 8. Thiết kế Clustered Index và Nonclustered Index

(Tổng hợp chi tiết được trình bày ở Phần 9 và 10. Phần này chỉ nêu nguyên tắc chung.)

Nguyên tắc chọn chỉ mục:
- Không tạo chỉ mục trùng lặp.
- Không tạo chỉ mục chỉ vì một cột xuất hiện trong FK.
- Đánh giá thứ tự các cột trong Composite Index (cột có độ phân tán cao đặt trước).
- Cân nhắc Covering Index cho các truy vấn báo cáo thường xuyên.
- Ưu tiên Filtered Index khi phù hợp (ví dụ: chỉ mục trên CHECKIN chỉ cho các lượt check-in chưa check-out).
- Phân tích chi phí INSERT, UPDATE, DELETE cho mỗi chỉ mục.
- Phải liên kết mỗi chỉ mục với một truy vấn nghiệp vụ cụ thể.

---

## 9. Thiết kế Partition

### 9.1 Nguyên tắc phân vùng

Phân vùng chỉ được áp dụng cho các bảng có dữ liệu tăng trưởng lớn và cần quản lý dữ liệu cũ theo thời gian. Không phân vùng tất cả các bảng một cách máy móc.

| Tiêu chí đánh giá | Mô tả |
|------------------|-------|
| Kích thước dữ liệu | Bảng có hơn 70.000 dòng và tăng liên tục theo thời gian |
| Truy vấn theo thời gian | Nhiều truy vấn lọc theo cột ngày giờ (ví dụ: CHECKIN theo TGVao) |
| Cần quản lý dữ liệu cũ | Muốn archive hoặc phân phối dữ liệu cũ thành các phân vùng riêng |
| Tác động đến hiệu năng | Truy vấn trên toàn bảng đang chậm do dữ liệu lớn |

### 9.2 Phân tích từng bảng cho Partition

| Bảng | Dữ liệu tăng trưởng lớn? | Có cột thời gian? | Cần phân vùng? | Lý do |
|------|------------------------|------------------|---------------|-------|
| CHECKIN | Có (>300.000 dòng/tháng) | Có (TGVao) | **Có** | Vấn đề hiệu năng số 1 và 3 trong đề cương |
| HOADON | Có (tăng theo ngày) | Có (NgayLap) | Đề xuất | Dữ liệu giao dịch hàng ngày, báo cáo doanh thu theo tháng |
| CHITIETBANHANG | Có (liên kết HOADON) | Không trực tiếp | Không | Truy vấn qua MaHD, không lọc theo thời gian trực tiếp |
| DANGKYGOI | Trung bình | Có (NgayBD, NgayHetHan) | Đề xuất | Dữ liệu lịch sử đăng ký gói |
| LICHHENPT | Trung bình | Có (NgayGioTap) | Đề xuất | Dữ liệu lịch hẹn PT theo thời gian |
| LOYALTY_HISTORY (nếu có) | Có | Có (NgayThayDoi) | Đề xuất | Lịch sử biến động điểm, tăng theo thời gian |
| LICHSU_KHO (nếu có) | Có | Có (NgayGiaoDich) | Đề xuất | Lịch sử kho, tăng theo thời gian |
| Các bảng khác | Không hoặc thấp | Không hoặc ít | Không | Dữ liệu danh mục, tham chiếu, ít thay đổi |

### 9.3 Thiết kế Partition cho bảng CHECKIN (đã chốt)

**Cột phân vùng:** TGVao (DATETIME2)
**Granularity:** Theo tháng (mỗi partition chứa dữ liệu của một tháng)
**Partition Function:** Hàm phân đoạn rng theo TGVao, chia thành các tháng liên tiếp
**Partition Scheme:** Bản đồ các partition đến các filegroup

**Phân tích lựa chọn granularity:**
- Phân vùng theo tháng: phù hợp với dữ liệu >300.000 dòng/tháng, mỗi partition quản lý được một khoảng thời gian hợp lý, dễ dàng mở rộng partition mới hàng tháng.
- Phân vùng theo quý: ít partition hơn nhưng mỗi partition lớn hơn, có thể giảm hiệu quả partition elimination cho truy vấn ngắn hạn.
- Phân vùng theo năm: quá ít partition, không tối  효과 cho việc quản lý dữ liệu tháng.

**Tác dụng Partition Elimination:**
- Khi truy vấn có điều kiện WHERE trên TGVao (ví dụ: lấy check-in trong tháng 10/2026), SQL Server chỉ quét các partition chứa dữ liệu của tháng đó, không quét toàn bộ bảng.
- Hỗ trợ truy vấn báo cáo theo tháng, quý, năm hiệu quả hơn.

**Khả năng Partition Elimination:**
- Truy vấn lọc theo TGVao có giá trị cố định hoặc phạm vi → có thể loại bỏ các partition không chứa dữ liệu trong phạm vi đó.
- Truy vấn không lọc theo TGVao (ví dụ: tìm theo MaCheckIn) → không thể loại bỏ partition, phải quét tất cả.

**Ảnh hưởng đến các Unique Index:**
- Mọi unique index trên bảng CHECKIN phải chứa cột phân vùng TGVao trong danh sách cột khóa (trừ nonunique index và nonpartitioned index).
- PK MaCheckIn được triển khai dưới dạng Unique Nonclustered Index **không chứa TGVao**, do đó phải là **nonpartitioned index** (nằm ngoài scheme phân vùng).
- Candidate Key (MaHV, TGVao) chứa TGVao, do đó có thể là **unique nonclustered index partitioned và aligned** với bảng.
- Clustered Index là non-unique, partitioned theo TGVao, không bắt buộc chứa TGVao nhưng nên chứa để tối ưu lưu trữ.

**Cách mở rộng partition trong tương lai:**
- Thêm partition mới cho tháng tới theo lịch định kỳ (ví dụ: đầu tháng thêm partition cho tháng sau).
- Sử dụng split-range để thêm giá trị phân vùng mới.
- Không triển khai Partition Switching trong phạm vi hiện tại (đề cương không bắt buộc).

**Trạng thái:** ĐÃ THỐNG NHẤT (Phương án A cho CHECKIN).

### 9.4 Thiết kế Partition cho các bảng khác

#### 9.4.1 HOADON

**Lý do phân vùng:** Dữ liệu giao dịch hàng ngày, báo cáo doanh thu theo tháng cần truy vấn nhanh.
**Cột phân vùng:** NgayLap (DATETIME2)
**Granularity:** Theo tháng
**Partition Elimination:** Hỗ trợ truy vấn doanh thu theo tháng, quý, năm.
**Ảnh hưởng đến Unique Index:** PK MaHD không chứa NgayLap, nếu làm unique index partitioned thì phải chứa NgayLap. Có thể để PK là nonpartitioned unique nonclustered index.
**Trạng thái:** ĐỀ XUẤT (CHỜ NHÓM XÁC NHẬN).

#### 9.4.2 DANGKYGOI

**Lý do phân vùng:** Dữ liệu lịch sử đăng ký gói tăng theo thời gian, cần tra cứu gói còn hiệu lực theo ngày.
**Cột phân vùng:** NgayBD (DATE) hoặc NgayHetHan (DATE)
**Granularity:** Theo tháng
**Partition Elimination:** Hỗ trợ truy vấn đăng ký trong khoảng thời gian, gói hết hạn theo tháng.
**Trạng thái:** ĐỀ XUẤT (CHỜ NHÓM XÁC NHẬN).

#### 9.4.3 LICHHENPT

**Lý do phân vùng:** Dữ liệu lịch hẹn PT theo thời gian, cần tra cứu lịch trống theo ngày giờ.
**Cột phân vùng:** NgayGioTap (DATETIME2)
**Granularity:** Theo tháng
**Partition Elimination:** Hỗ trợ tra cứu lịch hẹn trong khoảng thời gian.
**Trạng thái:** ĐỀ XUẤT (CHỜ NHÓM XÁC NHẬN).

#### 9.4.4 Các bảng lịch sử (nếu được phê duyệt)

| Bảng | Cột phân vùng | Granularity | Trạng thái |
|------|--------------|-------------|------------|
| LOYALTY_HISTORY | NgayThayDoi | Tháng | CHỜ NHÓM XÁC NHẬN |
| LICHSU_KHO | NgayGiaoDich | Tháng | CHỜ NHÓM XÁC NHẬN |
| LUONG_HISTORY | NgayApDung | Tháng | CHỜ NHÓM XÁC NHẬN |

---

## 10. Thiết kế riêng CHECKIN theo Phương án A

Đây là quyết định đã được chốt. CHECKIN là bảng lớn (>300.000 dòng/tháng), được phân vùng theo TGVao.

### 10.1 Primary Key Index (MaCheckIn)

| Thuộc tính | Nội dung |
|------------|----------|
| Cột khóa | MaCheckIn |
| Loại chỉ mục | Unique Nonclustered Index |
| Partition | Không (nonpartitioned) |
| Căn chỉnh (Alignment) | Nonaligned (không chứa cột phân vùng TGVao) |
| Mục đích | Đảm bảo tính duy nhất của MaCheckIn, hỗ trợ tra cứu theo mã check-in |
| Ghi chú | Không tạo thêm Unique Index nào khác trùng lặp trên MaCheckIn. Vì PK không chứa TGVao, nó không thể là partitioned index trên bảng partitioned theo TGVao. |

### 10.2 Clustered Index (lưu dữ liệu theo TGVao)

| Thuộc tính | Nội dung |
|------------|----------|
| Cột khóa | TGVao (chỉ TGVao; không thêm MaCheckIn) |
| Loại chỉ mục | Clustered Index, Non-unique |
| Partition | Có (theo TGVao) |
| Căn chỉnh (Alignment) | Aligned (cùng scheme phân vùng với bảng) |
| Mục đích | Lưu trữ dữ liệu vật lý theo thời gian, hỗ trợ truy vấn lọc theo TGVao |
| Cơ chế SQL Server | Clustered index non-unique khai báo trên TGVao. SQL Server tự thêm uniquifier nội bộ (4 byte) để đảm bảo mỗi dòng unique trong mỗi partition. Khóa khai báo chỉ gồm TGVao, KHÔNG gồm MaCheckIn. |

### 10.3 Candidate Key Index (MaHV, TGVao)

| Thuộc tính | Nội dung |
|------------|----------|
| Cột khóa | MaHV, TGVao |
| Loại chỉ mục | Unique Nonclustered Index |
| Partition | Có (theo TGVao) |
| Căn chỉnh (Alignment) | Aligned (chứa cột phân vùng TGVao, cùng scheme với bảng) |
| Mục đích | Đảm bảo tính duy nhất của cặp (MaHV, TGVao) – khóa ứng viên trong thiết kế logic |
| Ghi chú | MaHV và TGVao phải NOT NULL. Chỉ mục này hỗ trợ tra cứu lượt check-in của một hội viên tại một thời điểm. |

### 10.4 Ba thành phần chỉ mục – không nhầm lẫn

| Thành phần | Mục đích | Partition? | Chứa TGVao? | Unique? |
|------------|----------|------------|-------------|---------|
| PK Index (MaCheckIn) | Định danh dòng, tra cứu theo mã | Không | Không | Có |
| Clustered Index (TGVao) | Lưu dữ liệu theo thời gian | Có | Có | Không |
| Candidate Key Index (MaHV, TGVao) | Đảm bảo duy nhất cặp (MaHV, TGVao) | Có | Có | Có |

### 10.5 Tác động của index không căn chỉnh đến Partition Switching

Unique Nonclustered Index trên MaCheckIn là **nonaligned** (không chứa cột phân vùng TGVao, không cùng scheme phân vùng với bảng). Do đó:
- Không thể thực hiện Partition Switching trực tiếp trên bảng CHECKIN vì chỉ mục PK không căn chỉnh.
- Khi split/merge partition, chỉ mục nonaligned phải được rebuild lại, gây tốn chi phí khi dữ liệu lớn.
- Nếu sau này nhóm quyết định sử dụng Partition Switching để archive dữ liệu cũ, sẽ cần chuyển sang Phương án B (PK ghép) hoặc rebuild lại chỉ mục PK trước khi switch.

Trong phạm vi hiện tại, đề cương không bắt buộc phải sử dụng Partition Switching, do đó giới hạn này không phải là rào cản.

**Trạng thái:** ĐÃ THỐNG NHẤT (Phương án A).

### 10.6 Bảo trì partition hàng tháng (file riêng, ngoài luồng 1-7)

- Logic bảo trì được tách ra file riêng `sql/03_Indexes_Partitions/Maintenance_Partition_CheckIn.sql`, **không** gộp vào `00_CreateDatabase.sql` hay luồng triển khai 1-7.
- Giữ `PF_CheckIn_ByMonth` RANGE RIGHT (13 boundary `2026-01-01..2027-01-01` -> 14 partition; partition cuối là `[2027-01-01, ∞)`).
- Phân biệt: partition **lịch sử** (< tháng hiện tại), partition **hiện tại** (tháng đang chạy), partition **tương lai** (`>= 2027-01-01`, chứa dữ liệu 2027+).
- Thời điểm (phân biệt **ngày boundary** và **ngày thực thi SPLIT**): boundary cần bổ sung lần đầu = `2027-02-01` (tạo partition `[2027-01-01, 2027-02-01)` rỗng cho 01/2027). NGÀY THỰC HIỆN SPLIT đề xuất: **trước 2027-01-01** (lý tưởng 31/12/2026); **không chờ 2027-02-01** (khi đó partition đã có dữ liệu 01/2027). Sau đó hàng tháng: trước tháng M bắt đầu thêm boundary `(M+1)-01` (= max hiện tại + 1 tháng), ví dụ trước 2027-02-01 thêm 2027-03-01, trước 2027-03-01 thêm 2027-04-01, ...
- Quy trình an toàn: kiểm tra boundary (`sys.partition_range_values`) — đã có thì `THROW`, không split trùng; kiểm tra filegroup `[PRIMARY]` tồn tại + ONLINE, database ONLINE, data files ONLINE; liệt kê các partition scheme/index dùng chung PF (SPLIT ảnh hưởng tất cả). Trước **MỖI** SPLIT chạy `ALTER PARTITION SCHEME PS_CheckIn_ByMonth NEXT USED [PRIMARY]` (sau SPLIT, NEXT USED không tự được chọn cho lần sau). SPLIT là thủ công, mặc định OFF (`@do_split = 0`), chỉ chạy khi operator xác nhận trong khung bảo trì có backup. **Không** tự động `MERGE`/`DROP` Partition Function/Scheme; không tự chạy maintenance.
- Rủi ro SPLIT partition đã có dữ liệu: tốn I/O/log, có thể gây blocking/lock và lâu (partition lớn); cần khung bảo trì + backup + theo dõi log/blocking; không SPLIT khi chưa kiểm tra boundary/filegroup/scheme.
- Đặc biệt xem xét dữ liệu từ `01/2027` trở đi vì nó đang nằm chung partition `[2027-01-01, ∞)`; cần split `2027-02-01` **trước 2027-01-01** để giữ partition rỗng cho tháng 01/2027 và granularity theo tháng.

---

## 11. Thiết kế Index theo tần suất nghiệp vụ

Dựa trên bảng tần suất chức năng trong `ThietKeMucQuanNiem.md` (trang 15–22), dưới đây là thiết kế chỉ mục cho các truy vấn có tần suất cao và các truy vấn quan trọng.

### 11.1 Bảng tổng hợp chỉ mục đề xuất

| Index Name | Table | Type | Unique | Key Columns | Included Columns | Filter | Partition | Alignment | Workload | Frequency | Reason | Trade-off |
|------------|-------|------|--------|-------------|------------------|--------|-----------|-----------|----------|-----------|--------|-----------|
| PK_CHECKIN | CHECKIN | Nonclustered | Có | MaCheckIn | | | Không | Nonaligned | Tra cứu theo mã check-in | Cao | PK, duy nhất MaCheckIn | Chi phí ghi trên INSERT |
| CI_CHECKIN_TGVao | CHECKIN | Clustered | Không | TGVao | | | Có | Aligned | Truy vấn check-in theo thời gian | Cao | Lưu dữ liệu theo TGVao, partition elimination | Chi phí ghi khi dữ liệu lớn |
| IX_CHECKIN_UQ_MaHV_TGVao | CHECKIN | Nonclustered | Có | MaHV, TGVao | | | Có | Aligned | Tra cứu lượt check-in của HV, đảm bảo duy nhất cặp | Trung bình | Khóa ứng viên (MaHV, TGVao) | Chi phí duy trì trên INSERT/UPDATE |
| IX_CHECKIN_HV | CHECKIN | Nonclustered | Không | MaHV | MaCN, TGVao, TGRa | | Không | Nonaligned | Tra cứu lịch sử check-in của một hội viên | Trung bình | Covering query lịch sử HV | Lưu trữ bổ sung cho INCLUDE |
| IX_CHECKIN_CNVao | CHECKIN | Nonclustered | Không | MaCN, TGVao | MaHV, TGRa, CuaKiemSoat | | Không | Nonaligned | Tra cứu lượt check-in theo chi nhánh và thời gian | Cao | Báo cáo lượt ra vào theo CN | Chi phí ghi trên INSERT |
| IX_CHECKIN_ChuaRa | CHECKIN | Nonclustered | Không | MaCN, TGVao | MaHV, CuaKiemSoat | TGRa IS NULL | Không | Nonaligned | Tra cứu hội viên đang trong phòng (chưa check-out) | Cao | Filtered index, chỉ chứa dữ liệu hiện hành | Chỉ hiệu quả khi tỷ lệ chưa ra thấp |
| PK_HOIVIEN | HOIVIEN | Clustered | Có | MaHV | | | Không | Nonaligned | Tra cứu hội viên theo mã | Cao | PK | |
| UK_HOIVIEN_SoDT | HOIVIEN | Nonclustered | Có | SoDT | MaHV, HoTen, HangTV | | Không | Nonaligned | Tra cứu hội viên theo SĐT | Cao | Check-in xác thực qua SĐT/MaThe | |
| UK_HOIVIEN_CCCD | HOIVIEN | Nonclustered | Có | CCCD | MaHV | | Không | Nonaligned | Tra cứu hội viên theo CCCD | Trung bình | Đăng ký, xác thực | |
| UK_HOIVIEN_MaThe | HOIVIEN | Nonclustered | Có | MaThe | MaHV | | Không | Nonaligned | Tra cứu hội viên theo mã thẻ | Cao | Check-in quét thẻ/RFID | |
| IX_HOIVIEN_HangTV | HOIVIEN | Nonclustered | Không | HangTV | MaHV, DiemLoyalty, ChiTieuNam | | Không | Nonaligned | Xét hạng, tra cứu theo hạng | Trung bình | RB04, RB06 | Chi phí cập nhật khi ChiTieuNam thay đổi |
| PK_HOADON | HOADON | Clustered | Có | MaHD | | | Không | Nonaligned | Tra cứu hóa đơn theo mã | Cao | PK | |
| IX_HOADON_HV | HOADON | Nonclustered | Không | MaHV | NgayLap, TongTien, TrangThai | | Không | Nonaligned | Tra cứu hóa đơn của một hội viên | Trung bình | Lịch sử mua hàng | |
| IX_HOADON_NgayLap | HOADON | Nonclustered | Không | NgayLap | MaHD, TongTien, TrangThai, MaCN | | Không | Nonaligned | Báo cáo doanh thu theo thời gian | Trung bình | Quy trình 10 | |
| IX_HOADON_TrangThai | HOADON | Nonclustered | Không | TrangThai | MaHD, NgayLap | TrangThai = 'Đã thanh toán' | Không | Nonaligned | Lọc hóa đơn đã thanh toán | Trung bình | RB05, RB23 | Filtered index, chỉ chứa dữ liệu đã TT |
| PK_CHITIETBANHANG | CHITIETBANHANG | Clustered | Có | MaCTBH | | | Không | Nonaligned | Tra cứu chi tiết theo mã | Trung bình | PK | |
| IX_CTBH_HD | CHITIETBANHANG | Nonclustered | Không | MaHD | MaSP, MaGoi, SoLuong, DonGia | | Không | Nonaligned | Tra cứu chi tiết của hóa đơn | Cao | RB21 tính TongTien | Covering index cho tính tổng tiền |
| IX_CTBH_SP | CHITIETBANHANG | Nonclustered | Không | MaSP | MaHD, SoLuong, DonGia | | Không | Nonaligned | Báo cáo sản phẩm bán chạy | Trung bình | Quy trình 10 | |
| IX_CTBH_Goi | CHITIETBANHANG | Nonclustered | Không | MaGoi | MaHD, SoLuong, DonGia | | Không | Nonaligned | Báo cáo gói dịch vụ bán chạy | Trung Bình | Quy trình 10 | |
| PK_SANPHAM | SANPHAM | Clustered | Có | MaSP | | | Không | Nonaligned | Tra cứu sản phẩm theo mã | Trung bình | PK | |
| IX_SANPHAM_Loai | SANPHAM | Nonclustered | Không | LoaiSP | TenSP, GiaBan, TrangThaiKD | | Không | Nonaligned | Tra cứu sản phẩm theo loại | Trung bình | Danh mục sản phẩm | |
| PK_TONKHO | TONKHO | Clustered | Có | MaCN, MaSP | | | Không | Nonaligned | Tra cứu tồn theo CN và SP | Trung bình | PK ghép | |
| IX_TONKHO_SoLuong | TONKHO | Nonclustered | Không | SoLuongTon | NguongTonToiThieu | — | Không | Nonaligned | Cảnh báo tồn thấp | Trung bình | RB16 | Index thường; cần benchmark, chưa khẳng định tối ưu |
| IX_TONKHO_MaCN | TONKHO | Nonclustered | Không | MaCN | MaSP, SoLuongTon | | Không | Nonaligned | Tra cứu tồn theo chi nhánh | Trung bình | Quy trình 9 | |
| PK_CHINHANH | CHINHANH | Clustered | Có | MaCN | | | Không | Nonaligned | Tra cứu chi nhánh theo mã | Trung bình | PK | |
| PK_GOIDICHVU | GOIDICHVU | Clustered | Có | MaGoi | | | Không | Nonaligned | Tra cứu gói theo mã | Cao | PK, RB09 | |
| IX_GOIDICHVU_Loai | GOIDICHVU | Nonclustered | Không | LoaiGoi | TenGoi, GiaTien, TrangThaiKD | | Không | Nonaligned | Tra cứu gói theo loại | Trung bình | Danh mục gói | |
| IX_GOIDICHVU_TrangThai | GOIDICHVU | Nonclustered | Không | TrangThaiKD | MaGoi, TenGoi | TrangThaiKD = 'Đang kinh doanh' | Không | Nonaligned | Chỉ lấy gói đang kinh doanh | Cao | RB12 | Filtered index |
| PK_GOIPT | GOIPT | Clustered | Có | MaGoi | | | Không | Nonaligned | Tra cứu gói PT theo mã | Trung bình | PK, RB10 | |
| PK_NHANVIEN | NHANVIEN | Clustered | Có | MaNV | | | Không | Nonaligned | Tra cứu nhân viên theo mã | Trung bình | PK | |
| UK_NHANVIEN_SoDT | NHANVIEN | Nonclustered | Có | SoDT | MaNV, HoTen, ChucVu | | Không | Nonaligned | Tra cứu NV theo SĐT | Trung bình | RB36 | |
| IX_NHANVIEN_ChucVu | NHANVIEN | Nonclustered | Không | ChucVu | MaNV, HoTen, LuongCoBan | | Không | Nonaligned | Tra cứu NV theo chức vụ | Trung Bình | Quản lý nhân sự | |
| PK_HLV | HLV | Clustered | Có | MaNV | | | Không | Nonaligned | Tra cứu HLV theo mã | Trung bình | PK | |
| IX_HLV_ChuyenMon | HLV | Nonclustered | Không | ChuyenMon | MaNV, TyLeHoaHong | | Không | Nonaligned | Tra cứu HLV theo chuyên môn | Thấp | Danh mục HLV | |
| PK_QUANLYCN | QUANLYCN | Clustered | Có | MaNV | | | Không | Nonaligned | Tra cứu quản lý theo mã NV | Trung bình | PK, MaCN UNIQUE | |
| UK_QUANLYCN_MaCN | QUANLYCN | Nonclustered | Có | MaCN | MaNV | | Không | Nonaligned | Tra cứu quản lý theo chi nhánh | Trung bình | Đảm bảo 1-1 | |
| PK_CONGTAC | CONGTAC | Clustered | Có | MaNV, MaCN, NgayBD | | | Không | Nonaligned | Tra cứu công tác theo khóa ghép | Trung bình | PK ghép | |
| IX_CONGTAC_NV_Ngay | CONGTAC | Nonclustered | Không | MaNV, NgayBD | MaCN, NgayKT, LoaiPhanCong | | Không | Nonaligned | Tra cứu lịch sử công tác của NV | Trung bình | RB37, tính lương | |
| IX_CONGTAC_CN_Ngay | CONGTAC | Nonclustered | Không | MaCN, NgayBD | MaNV, NgayKT, LoaiPhanCong | | Không | Nonaligned | Tra cứu công tác theo CN và thời gian | Trung bình | RB37, RB38 | |
| IX_LICHHENPT_DKG | LICHHENPT | Nonclustered | Không | MaDKG | MaPT, MaCN, NgayGioTap, TrangThai | | Không | Nonaligned | Tra cứu lịch hẹn theo đăng ký | Trung bình | RB23, RB26 | |
| IX_LICHHENPT_PT | LICHHENPT | Nonclustered | Không | MaPT, NgayGioTap | MaCN, TrangThai | TrangThai <> 'Hủy' | Không | Nonaligned | Tra cứu lịch PT, ngăn chặn trùng lịch | Cao | RB28 | Filtered index, trừ lịch đã hủy |
| IX_LICHHENPT_CN | LICHHENPT | Nonclustered | Không | MaCN, NgayGioTap | MaPT, TrangThai | | Không | Nonaligned | Tra cứu lịch hẹn theo chi nhánh | Trung bình | Quy trình 7 | |
| IX_DANGKYGOI_HV | DANGKYGOI | Nonclustered | Không | MaHV | MaGoi, NgayBD, NgayHetHan, TrangThai, SoBuoiConLai | | Không | Nonaligned | Tra cứu gói đã đăng ký của HV | Cao | RB23, RB24, RB26 | |
| IX_DANGKYGOI_Goi | DANGKYGOI | Nonclustered | Không | MaGoi, NgayBD, NgayHetHan | MaHV, TrangThai, SoBuoiConLai | | Không | Nonaligned | Tra cứu đăng ký theo gói và thời gian | Trung bình | RB24 | |
| IX_DANGKYGOI_TrangThai | DANGKYGOI | Nonclustered | Không | TrangThai | MaHV, MaGoi | TrangThai = 'Đang hoạt động' | Không | Nonaligned | Chỉ lấy đăng ký đang hoạt động | Cao | RB23, RB32 | Filtered index |

> **Ghi chú thiết kế PK / index (đã chốt):**
> - **15 bảng (ngoài CHECKIN) dùng PK CLUSTERED**, khai báo rõ trong `03_Constraints.sql`: HOIVIEN, DANGKYGOI, LICHHENPT, HOADON, CHITIETBANHANG, SANPHAM, TONKHO, CHINHANH, CHINHANH_TIENICH, GOIDICHVU, GOIPT, NHANVIEN, HLV, QUANLYCN, CONGTAC.
> - **CHECKIN là ngoại lệ**: PK `MaCheckIn` NONCLUSTERED (nonpartitioned); Clustered Index chính là `IX_CHECKIN_TGVao` trên `(TGVao)` (không có MaCheckIn trong khóa).
> - `LICHHENPT`, `DANGKYGOI`, `CHINHANH_TIENICH` không có dòng riêng trong bảng nhưng PK cũng CLUSTERED (như 15 bảng trên).
> - `IX_CHECKIN_UQ_MaHV_TGVao` là tên thực tế của Unique Nonclustered Index `(MaHV, TGVao)` (không dùng tên `UK_CHECKIN_HV_TGVao`).
> - `IX_TONKHO_SoLuong` là **index thường** (không filtered) vì predicate so sánh hai cột `SoLuongTon <= NguongTonToiThieu` không hợp lệ trong filtered index; đây là index **cần benchmark**, chưa khẳng định chắc chắn tối ưu cho truy vấn cảnh báo tồn thấp. Không thêm cột vào TONKHO.

### 11.2 Nhóm chỉ mục theo năm vấn đề hiệu năng

**Vấn đề 1: Check-in giờ cao điểm (>10.000 lượt đồng thời, tra cứu dưới 50ms)**
- UK_HOIVIEN_MaThe, UK_HOIVIEN_SoDT: tra cứu hội viên nhanh khi check-in.
- IX_CHECKIN_CNVao: tra cứu lượt check-in theo chi nhánh và thời gian.
- IX_CHECKIN_ChuaRa: tra cứu hội viên đang trong phòng (filtered index).
- CI_CHECKIN_TGVao: lưu dữ liệu theo TGVao, partition elimination cho truy vấn thời gian.

**Vấn đề 2: Đặt lịch PT và ngăn chặn Overbooking**
- IX_LICHHENPT_PT: tra cứu lịch PT theo PT và thời gian, filtered index trừ lịch đã hủy.
- IX_LICHHENPT_DKG: tra cứu lịch hẹn theo đăng ký gói.

**Vấn đề 3: Bùng nổ dữ liệu Log & báo cáo doanh thu chậm**
- CI_CHECKIN_TGVao: partitioned theo TGVao, partition elimination.
- IX_HOADON_NgayLap: báo cáo doanh thu theo thời gian.
- IX_CTBH_HD: tính tổng tiền hóa đơn nhanh.

**Vấn đề 4: Tính điểm Loyalty, tổng chi tiêu và xét hạng**
- IX_HOIVIEN_HangTV: tra cứu hạng hội viên.
- IX_HOADON_TrangThai: lọc hóa đơn đã thanh toán (filtered index).
- IX_CTBH_HD: tính TongTien từ chi tiết.

**Vấn đề 5: Tra cứu lịch sử công tác để tính lương và hoa hồng PT**
- IX_CONGTAC_NV_Ngay: tra cứu lịch sử công tác của NV theo thời gian.
- IX_CONGTAC_CN_Ngay: tra cứu công tác theo chi nhánh và thời gian.

### 11.3 Nguyên tắc đánh giá chi phí

- Mỗi chỉ mục tăng chi phí INSERT, UPDATE, DELETE trên bảng.
- Chỉ mục partitioned có chi phí duy trì cao hơn khi split/merge partition.
- Filtered Index giảm kích thước chỉ mục và chi phí duy trì, nhưng chỉ hỗ trợ truy vấn phù hợp với điều kiện lọc.
- Covering Index tránh truy vấn lại bảng (key lookup) nhưng tăng kích thước chỉ mục.

---

## 12. Thiết kế Stored Procedure, Function và Trigger

Dưới đây là thiết kế cấp thiết kế (không viết SQL) cho các đối tượng cơ sở dữ liệu yêu cầu bởi đề cương.

### 12.1 Stored Procedure

| Tên dự kiến | Mục đích | Bảng liên quan | Input Parameters | Output / Kết quả | Quy tắc nghiệp vụ | Transaction | Xử lý lỗi | Cơ sở lựa chọn |
|-------------|----------|----------------|------------------|------------------|-------------------|-------------|-----------|----------------|
| sp_LapHoaDon | Tạo hóa đơn mới, thêm chi tiết, tính tổng tiền | HOADON, CHITIETBANHANG, SANPHAM, GOIDICHVU, TONKHO | MaHV, MaNV, MaCN, danh sách chi tiết (MaSP/MaGoi, SoLuong) | MaHD, TongTien | RB17, RB19, RB21, RB22, RB14 | Có (BEGIN TRAN) | Rollback nếu lỗi, kiểm tra tồn kho trước khi tạo | Nhiều bước, cần kiểm tra tồn kho và tính toán |
| sp_ThanhToanHoaDon | Xác nhận thanh toán, cập nhật trạng thái, tích điểm, trừ kho | HOADON, HOIVIEN, DANGKYGOI, TONKHO, CHITIETBANHANG | MaHD, HinhThucTT, SoTienNhan | Trạng thái thành công/thất bại | RB18, RB19, RB05, RB06, RB15, RB20 | Có | Rollback nếu thanh toán thất bại, không tích điểm trùng | Nhiều bảng, cần đảm bảo nguyên tử |
| sp_KichHoatGoi | Kích hoạt gói dịch vụ sau khi thanh toán, thiết lập ngày hết hạn, số buổi PT | DANGKYGOI, HOADON, GOIDICHVU, GOIPT | MaDKG | Trạng thái kích hoạt | RB23, RB10, RB24 | Có | Rollback nếu hóa đơn chưa thanh toán | Kiểm tra nhiều điều kiện trước khi kích hoạt |
| sp_TruKhoMotLan | Trừ tồn kho đúng một lần khi hóa đơn Đã thanh toán | TONKHO, HOADON, CHITIETBANHANG | MaHD | Trạng thái trừ kho thành công/thất bại | RB15, RB13, RB14 | Có | Rollback nếu tồn không đủ hoặc đã trừ rồi | Đảm bảo chỉ trừ một lần |
| sp_CongDiemLoyalty | Cộng điểm Loyalty cho hội viên khi hóa đơn đã thanh toán | HOIVIEN, HOADON, LOYALTY_HISTORY | MaHD | Số điểm được cộng | RB05, RB04 | Có | Rollback nếu đã cộng điểm cho hóa đơn này | Đảm bảo không cộng trùng |
| sp_CapNhatChiTieuNam | Cộng dồn chi tiêu, xét lại hạng hội viên | HOIVIEN, HOADON | MaHV, MaHD | Hạng mới (nếu thay đổi) | RB06, RB04 | Có | Rollback nếu lỗi tính toán | Cập nhật dữ liệu tổng hợp |
| sp_DatLichPT | Đặt lịch hẹn PT, kiểm tra điều kiện và trùng lịch | LICHHENPT, DANGKYGOI, GOIDICHVU, HLV, CHINHANH, CONGTAC | MaDKG, MaPT, MaCN, NgayGioTap | MaLH, trạng thái đặt thành công/thất bại | RB23, RB24, RB26, RB27, RB28 | Có | Rollback nếu trùng lịch hoặc điều kiện không đạt | Ngăn chặn trùng lịch PT |
| sp_HuyLichPT | Hủy lịch hẹn, giải phóng khung giờ | LICHHENPT | MaLH, Lý do | Trạng thái hủy | RB29 | Có | Rollback nếu lịch không ở trạng thái Đã đặt | Chỉ hủy lịch Đã đặt |
| sp_XacNhanHoanTap | Xác nhận hoàn thành buổi tập, giảm số buổi PT, ghi điểm đánh giá | LICHHENPT, DANGKYGOI | MaLH, DiemDanhGia | Trạng thái hoàn thành | RB30, RB31 | Có | Rollback nếu lịch không ở trạng thái Đã đặt | Chỉ giảm SoBuoiConLai đúng 1 |
| sp_CheckIn | Ghi nhận lượt check-in sau khi xác thực | CHECKIN, HOIVIEN, CHINHANH, DANGKYGOI, CHINHANH_TIENICH | MaHV, MaCN, TGVao, CuaKiemSoat | MaCheckIn, kết quả thành công/thất bại | RB32, RB33, RB34 | Có | Rollback nếu xác thực thất bại | Kiểm tra nhiều điều kiện trước khi ghi log |
| sp_CheckOut | Cập nhật thời gian ra cho lượt check-in | CHECKIN | MaCheckIn, TGRa | Trạng thái check-out | RB34, RB35 | Có | Rollback nếu TGRa < TGVao hoặc đã check-out rồi | Chỉ ghi TGRa một lần |
| sp_DieuChuyenNV | Điều chuyển nhân viên giữa các chi nhánh | CONGTAC, NHANVIEN, CHINHANH | MaNV, MaCNCu, MaCNMoi, NgayBDMoi | Trạng thái điều chuyển | RB36, RB37, RB38 | Có | Rollback nếu NV hoặc CN không tồn tại | Ghi NgayKT cho dòng cũ, thêm dòng mới |
| sp_CapNhatDuLieuTongHop | Cập nhật bảng tổng hợp doanh thu, lượt check-in, tồn kho | Bảng tổng hợp (nếu có), HOADON, CHECKIN, TONKHO | Thời điểm bắt đầu, Thời điểm kết thúc | Số dòng đã cập nhật | Dữ liệu tổng hợp nhất quán với gốc | Có | Rollback nếu lỗi cập nhật | Cập nhật theo giao dịch hoặc định kỳ |

### 12.2 Function

| Tên dự kiến | Mục đích | Bảng liên quan | Input Parameters | Output / Kết quả | Quy tắc nghiệp vụ | Xử lý lỗi | Cơ sở lựa chọn |
|-------------|----------|----------------|------------------|------------------|-------------------|-----------|----------------|
| fn_TinhTongTienHoaDon | Tính tổng tiền hóa đơn từ chi tiết (trước khi lưu) | CHITIETBANHANG | MaHD | TongTien (DECIMAL) | RB21 | Trả về NULL nếu không có chi tiết | Tính toán đơn giản, tra cứu giá trị |
| fn_KiemTraTonKho | Kiểm tra số lượng tồn khả dụng của sản phẩm tại chi nhánh | TONKHO | MaCN, MaSP, SoLuongYeuCau | TonDuoc (BIT), SoLuongConLai (INT) | RB13, RB14 | Trả về 0 nếu không tồn tại | Tra cứu giá trị, không thay đổi dữ liệu |
| fn_KiemTraTrangThaiGoi | Kiểm tra trạng thái gói dịch vụ của hội viên tại một thời điểm | DANGKYGOI, GOIDICHVU | MaHV, NgayKiemTra | TrangThaiGoi (NVARCHAR) | RB23, RB24 | Trả về NULL nếu không có gói | Tra cứu đơn giản |
| fn_KiemTraTrungLichPT | Kiểm tra PT có lịch trùng trong khoảng thời gian | LICHHENPT | MaPT, NgayGioBatDau, ThoiLuongBuoi | CoTrungLich (BIT) | RB28 | Trả về 0 nếu không trùng | Tra cứu, không thay đổi dữ liệu |
| fn_TinhDiemLoyalty | Tính điểm Loyalty từ số tiền thanh toán | HOADON | TongTienThucTe | SoDiem (INT) | RB05 | Trả về 0 nếu tiền ≤ 0 | Tính toán đơn giản (⌊Tien/100.000⌋) |
| fn_LayMaCNCongTac | Lấy chi nhánh công tác của nhân viên tại một thời điểm | CONGTAC | MaNV, NgayKiemTra | MaCN (CHAR(5)) | RB27, RB37 | Trả về NULL nếu không tìm thấy | Tra cứu lịch sử công tác |
| fn_KiemTraHopLeCheckIn | Kiểm tra điều kiện check-in của hội viên tại chi nhánh | DANGKYGOI, GOIDICHVU, CHINHANH_TIENICH | MaHV, MaCN, TGVao | HopLe (BIT), LyDoKhongHopLe (NVARCHAR) | RB32 | Trả về 0 nếu không hợp lệ | Tra cứu nhiều điều kiện |

### 12.3 Trigger

| Tên dự kiến | Mục đích | Bảng liên quan | Sự kiện kích hoạt | Quy tắc nghiệp vụ | Xử lý lỗi | Cơ sở lựa chọn |
|-------------|----------|----------------|-------------------|-------------------|-----------|----------------|
| trg_HOADON_ThanhToan | Tự động kích hoạt gói, cộng điểm, cộng dồn chi tiêu khi hóa đơn chuyển sang Đã thanh toán | HOADON, DANGKYGOI, HOIVIEN, LOYALTY_HISTORY | UPDATE trên HOADON (TrangThai) | RB05, RB06, RB23 | Rollback nếu lỗi, ghi log lỗi | Cần phản ứng tự động khi trạng thái thay đổi |
| trg_CHITIETBANHANG_TruKho | Kiểm tra tồn kho trước khi cho phép thêm/sửa chi tiết bán hàng | CHITIETBANHANG, TONKHO | INSERT, UPDATE trên CHITIETBANHANG | RB13, RB14 | Rollback nếu tồn không đủ | Ngăn chặn bán vượt tồn |
| trg_HOADON_DaTruKho | Đảm bảo tồn kho chỉ được trừ một lần khi hóa đơn Đã thanh toán | HOADON, TONKHO, CHITIETBANHANG | UPDATE trên HOADON (TrangThai, DaTruKho) | RB15 | Rollback nếu đã trừ rồi hoặc tồn không đủ | Đảm bảo bất biến trừ kho một lần |
| trg_LICHHENPT_NgănTrungLich | Ngăn chặn đặt lịch PT trùng giờ của cùng một PT | LICHHENPT | INSERT, UPDATE trên LICHHENPT | RB28 | Rollback nếu trùng lịch | Bảo vệ dữ liệu tại cấp CSDL, không phụ thuộc giao diện |
| trg_CHECKIN_BatDau | Kiểm tra điều kiện check-in trước khi ghi nhận | CHECKIN, DANGKYGOI, CHINHANH_TIENICH, HOIVIEN, CHINHANH | INSERT trên CHECKIN | RB32, RB33 | Rollback nếu điều kiện không đạt | Kiểm tra tự động khi ghi log check-in |
| trg_CHECKIN_KhongSuaLog | Bảo vệ dữ liệu log gốc CHECKIN không được sửa | CHECKIN | UPDATE trên CHECKIN | RB35 | Rollback nếu sửa MaHV, MaCN, TGVao, CuaKiemSoat | Dữ liệu log gốc bất biến |
| trg_DANGKYGOI_KiemTraHD | Đảm bảo MaHV trong DANGKYGOI khớp với MaHV trong HOADON tham chiếu | DANGKYGOI, HOADON | INSERT, UPDATE trên DANGKYGOI | Nhất quán dữ liệu | Rollback nếu MaHV không khớp | Ràng buộc đa bảng, không thể dùng CHECK Constraint |
| trg_GOIDICHVU_GoiPT | Đảm bảo gói PT 1-1 có dòng trong GOIPT, gói khác không có | GOIDICHVU, GOIPT | INSERT, UPDATE trên GOIDICHVU (LoaiGoi) | RB10 | Rollback nếu vi phạm | Ràng buộc giữa hai bảng danh mục |

**Quy tắc chọn loại đối tượng:**
- Stored Procedure: dùng cho nghiệp vụ có nhiều bước, cần transaction, xử lý lỗi phức tạp.
- Function: dùng cho tính toán đơn giản, tra cứu giá trị, không thay đổi dữ liệu.
- Trigger: dùng cho ràng buộc toàn vẹn đa bảng, bảo vệ dữ liệu log gốc, phản ứng tự động khi trạng thái thay đổi.

---

## 13. Thiết kế giao dịch và xử lý đồng thời

### 13.1 Check-in

**Tình huống:** Nhiều hội viên xác thực cùng thời điểm (17h–20h, >10.000 lượt/ngày, tăng mạnh vào cao điểm).

**Giải pháp:**
- Sử dụng isolation level **READ COMMITTED** hoặc **READ COMMITTED SNAPSHOT** để tránh khóa đọc chặn ghi.
- Chỉ khóa trên bảng CHECKIN trong thời gian ngắn (chỉ khi INSERT bản ghi mới).
- Sử dụng index UK_HOIVIEN_MaThe, UK_HOIVIEN_SoDT để tra cứu hội viên nhanh dưới 50ms.
- Không giữ transaction mở trong quá trình xác thực tại cổng (quét thẻ/QR).

**Đánh đổi:** READ COMMITTED SNAPSHOT tăng sử dụng tempdb cho version store nhưng giảm chặn đọc/ghi.

### 13.2 Đặt lịch PT

**Tình huống:** Hai hội viên cùng lúc đặt cùng một PT cùng khung giờ. Giao dịch đồng thời có thể bị ghi đè → PT trùng lịch.

**Giải pháp:**
- Sử dụng isolation level **REPEATABLE READ** hoặc **SERIALIZABLE** cho transaction đặt lịch.
- Trước khi INSERT LICHHENPT, kiểm tra xem PT đã có lịch chưa hủy trong khoảng thời gian chồng lấn hay không (dựa trên RB28).
- Sử dụng **UPDLOCK, HOLDLOCK** hoặc **sp_getapplock** để khóa tài nguyên logic (PT + khoảng thời gian) trong khi kiểm tra và INSERT.
- Kiểm tra trùng lịch ở cấp CSDL (Trigger trg_LICHHENPT_NgănTrungLich), không chỉ ở giao diện ứng dụng.

**Đánh đổi:** SERIALIZABLE hoặc UPDLOCK có thể gây chặn và giảm throughput, nhưng là bắt buộc để ngăn chặn tuyệt đối overbooking.

### 13.3 Thanh toán và tồn kho

**Tình huống:** Không thanh toán trùng, không trừ tồn kho hai lần, không để tồn kho âm.

**Giải pháp:**
- Transaction bao gồm: kiểm tra trạng thái hóa đơn (Chờ thanh toán) → cập nhật TrangThai = Đã thanh toán → trừ tồn kho (nếu DaTruKho = 0) → cộng điểm → cộng dồn chi tiêu.
- Sử dụng isolation level **READ COMMITTED** với **ROWLOCK** trên hàng hóa đơn cụ thể.
- Kiểm tra DaTruKho = 0 trước khi trừ kho, sau đó đặt DaTruKho = 1 trong cùng transaction.
- Kiểm tra SoLuongTon ≥ SoLuongYeuCau trước khi trừ, đảm bảo tồn không âm (RB13, RB15).

**Đánh đổi:** Row-level locking giảm chặn so với table-level locking, nhưng transaction dài có thể tăng nguy cơ deadlock.

### 13.4 Loyalty

**Tình huống:** Không cộng điểm trùng, không xử lý trùng một hóa đơn trong các giao dịch đồng thời.

**Giải pháp:**
- Trigger trg_HOADON_ThanhToan hoặc Stored Procedure sp_CongDiemLoyalty kiểm tra xem hóa đơn đã được cộng điểm chưa (qua trạng thái hoặc bảng LOYALTY_HISTORY).
- Sử dụng **UPDLOCK** trên hàng hóa đơn khi kiểm tra trạng thái thanh toán để tránh hai giao dịch đồng thời cùng cộng điểm.
- Mỗi hóa đơn chỉ được cộng điểm một lần (RB05).

**Đánh đổi:** UPDLOCK trên hóa đơn giảm chặn so với khóa bảng, nhưng cần đảm bảo transaction không quá dài.

### 13.5 Tổng quan mức isolation

| Hành động | Mức isolation khuyên dùng | Lý do |
|-----------|------------------------|-------|
| Tra cứu dữ liệu báo cáo | READ COMMITTED SNAPSHOT | Không chặn ghi, phù hợp báo cáo |
| Check-in | READ COMMITTED | Tra cứu nhanh, giao dịch ngắn |
| Đặt lịch PT | REPEATABLE READ hoặc SERIALIZABLE | Ngăn chặn trùng lịch |
| Thanh toán | READ COMMITTED + ROWLOCK | Nguyên tử, giảm chặn |
| Điều chuyển nhân viên | READ COMMITTED | Giao dịch ngắn, ít chặn |

---

## 14. Thiết kế dữ liệu tổng hợp và báo cáo

### 14.1 Yêu cầu báo cáo

| Báo cáo | Mô tả | Tần suất | Nguồn dữ liệu |
|---------|-------|----------|---------------|
| Doanh thu theo chi nhánh | Doanh thu theo ngày/tháng/quý/năm tại từng CN và toàn hệ thống | 5–30 lần/ngày | HOADON, CHITIETBANHANG |
| Sản phẩm/gói bán chạy | Top sản phẩm/gói có doanh thu cao nhất | 1–10 lần/ngày | CHITIETBANHANG, HOADON |
| Tồn kho | Số lượng tồn theo từng SP, từng CN | 1–10 lần/ngày | TONKHO, LICHSU_KHO |
| Hội viên và hạng | Số lượng HV, tỷ lệ Silver/Gold/Platinum, HV sắp hết hạn | 1–5 lần/ngày | HOIVIEN, DANGKYGOI |
| Hiệu suất PT | Số buổi dạy, điểm đánh giá, hoa hồng của từng PT | 1–5 lần/ngày | LICHHENPT, HLV, CONGTAC |
| Check-in và tỷ lệ lấp đầy | Số lượt check-in, tỷ lệ lấp đầy phòng theo khung giờ | 5–30 lần/ngày | CHECKIN, (PHONGTAP nếu có) |

### 14.2 Đánh giá giải pháp dữ liệu tổng hợp

| Giải pháp | Mô tả | Ưu điểm | Nhược điểm | Đề xuất |
|-----------|-------|---------|------------|---------|
| View | Tạo view cho các truy vấn báo cáo phổ biến | Đơn giản, luôn được dữ liệu mới | Chậm trên dữ liệu lớn, không có chỉ mục riêng | Đề xuất cho báo cáo đơn giản |
| Indexed View | View có chỉ mục lưu trữ dữ liệu trước | Truy vấn nhanh, dữ liệu luôn nhất quán | Giới hạn về cú pháp, chi phí duy trì khi dữ liệu gốc thay đổi | Đề xuất cho báo cáo doanh thu, check-in |
| Bảng tổng hợp (Summary Table) | Bảng riêng lưu dữ liệu đã tổng hợp (ví dụ: doanh thu theo tháng/CN) | Truy vấn cực nhanh, không ảnh hưởng đến bảng gốc | Cập nhật không tự động, cần cơ chế đồng bộ | Đề xuất cho báo cáo hàng tháng, hàng năm |
| Trigger cập nhật tổng hợp | Trigger tự động cập nhật bảng tổng hợp khi dữ liệu gốc thay đổi | Dữ liệu tổng hợp luôn mới nhất | Giảm hiệu năng ghi dữ liệu gốc | Đề xuất cho bảng tổng hợp nhỏ, cập nhật theo giao dịch |
| Stored Procedure cập nhật định kỳ | SP chạy theo lịch để cập nhật bảng tổng hợp | Không ảnh hưởng hiệu năng ghi dữ liệu gốc | Dữ liệu tổng hợp có thể cũ một khoảng thời gian | Đề xuất cho báo cáo không cần real-time |

### 14.3 Cơ chế cập nhật dữ liệu tổng hợp

- **Cập nhật theo giao dịch:** Dùng Trigger hoặc Stored Procedure để cập nhật bảng tổng hợp ngay khi HOADON, CHECKIN thay đổi. Đảm bảo dữ liệu tổng hợp luôn nhất quán với dữ liệu gốc.
- **Cập nhật theo lịch định kỳ:** Dùng SQL Agent Job chạy Stored Procedure cập nhật bảng tổng hợp mỗi đêm hoặc mỗi tuần. Phù hợp cho báo cáo không cần real-time.
- **Đối soát khi lỗi:** Cần cơ chế đối soát định kỳ để phát hiện và sửa chữa sai lệch giữa dữ liệu gốc và dữ liệu tổng hợp.

**Quy tắc:** Không được làm mất tính nhất quán giữa dữ liệu gốc và dữ liệu tổng hợp. Nếu sử dụng bảng tổng hợp, phải có cơ chế cập nhật và đối soát.

**Trạng thái:** ĐỀ XUẤT (CHỜ NHÓM XÁC NHẬN).

---

## 15. Thiết kế dữ liệu kiểm thử và đánh giá hiệu năng

### 15.1 Bảng cần sinh dữ liệu lớn

| Bảng | Số dòng dự kiến | Lý do |
|------|----------------|-------|
| CHECKIN | ≥ 300.000 | Bảng lớn nhất, cần kiểm chứng partition và chỉ mục |
| HOADON | ≥ 100.000 | Dữ liệu giao dịch, kiểm chứng tính tổng tiền, báo cáo doanh thu |
| CHITIETBANHANG | ≥ 300.000 | Liên kết với HOADON, kiểm chứng RB21, RB22 |
| DANGKYGOI | ≥ 50.000 | Dữ liệu đăng ký gói, kiểm chứng RB23, RB24 |
| LICHHENPT | ≥ 50.000 | Dữ liệu lịch hẹn, kiểm chứng RB28, RB26 |
| TONKHO | ≥ 10.000 | Tồn theo từng CN-SP, kiểm chứng RB13, RB14 |
| HOIVIEN | ≥ 50.000 | Dữ liệu hội viên, kiểm chứng RB01–RB06 |
| NHANVIEN | ≥ 1.000 | Dữ liệu nhân sự, kiểm chứng RB36–RB38 |
| CONGTAC | ≥ 5.000 | Lịch sử công tác, kiểm chứng RB37, RB38 |
| LOYALTY_HISTORY (nếu có) | ≥ 100.000 | Lịch sử biến động điểm |

**Quy tắc:** Tối thiểu 70.000 dòng/bảng cho một số bảng cần minh hoạ (theo đề cương).

### 15.2 Quan hệ khóa ngoại khi sinh dữ liệu

- Phải sinh dữ liệu theo thứ tự phụ thuộc: CHINHANH → SANPHAM → GOIDICHVU → NHANVIEN → HOIVIEN → HOADON → CHITIETBANHANG → DANGKYGOI → LICHHENPT → CHECKIN → TONKHO.
- Kiểm tra tính toàn vẹn khóa ngoại sau khi sinh dữ liệu.
- Dữ liệu MaCheckIn và MaCTBH là BIGINT tự tăng, không cần sinh thủ công.

### 15.3 Tỷ lệ dữ liệu và tính thực tế

- Dữ liệu Check-in phân bố theo thời gian: tập trung vào 17h–20h (giờ cao điểm).
- Dữ liệu giao dịch và hóa đơn: phân bố theo ngày, có cao điểm vào cuối tuần.
- Dữ liệu lịch sử công tác: chứa các lần điều chuyển của nhân viên giữa các chi nhánh.
- Dữ liệu tồn kho: phân bố theo từng sản phẩm và từng chi nhánh, không gộp.

### 15.4 Kịch bản kiểm thử so sánh

| Kịch bản | Điều kiện | Chỉ số đo lường |
|----------|-----------|-----------------|
| Không có Index | Truy vấn trên bảng chưa có chỉ mục | Thời gian truy vấn, STATISTICS IO, STATISTICS TIME |
| Có Index | Truy vấn trên bảng đã có chỉ mục | Thời gian truy vấn, STATISTICS IO, STATISTICS TIME |
| Không phân vùng | Truy vấn bảng CHECKIN chưa phân vùng | Thời gian truy vấn, số trang đọc |
| Có phân vùng | Truy vấn bảng CHECKIN đã phân vùng theo TGVao | Thời gian truy vấn, partition elimination |
| Truy vấn thông thường | Truy vấn không tối ưu | Thời gian phản hồi |
| Truy vấn có tối ưu | Truy vấn sử dụng chỉ mục, partitioned index | Thời gian phản hồi |
| Trước bảng tổng hợp | Truy vấn tính toán trực tiếp từ bảng gốc | Thời gian truy vấn |
| Sau bảng tổng hợp | Truy vấn từ bảng tổng hợp | Thời gian truy vấn |

### 15.5 Công cụ đánh giá

- **Actual Execution Plan:** Xem kế hoạch thực thi của SQL Server, xác định chỉ mục được sử dụng, bảng quét, tìm kiếm kiếm mục.
- **STATISTICS IO:** Xem số trang đọc (logical reads), số lần quét bảng.
- **STATISTICS TIME:** Xem thời gian CPU và thời gian đã trôi qua.

### 15.6 Phân biệt tần suất và đồng thời

- **10.000 lượt/ngày:** Là tần suất tổng cộng trong một ngày, không phải tất cả xảy ra cùng lúc.
- **10.000 lượt đồng thời:** Là số lượng kết nối/luồng thực hiện check-in cùng một thời điểm (giờ cao điểm 17h–20h).
- **Không coi 10.000 lượt/ngày tương đương 10.000 kết nối đồng thời.**
- Kịch bản kiểm thử cần có hai phần riêng: kiểm thử tần suất cao trong ngày và kiểm thử đồng thời cao trong giờ cao điểm.

**Trạng thái:** CHỜ NHÓM XÁC NHẬN (công cụ sinh dữ liệu, số dòng cụ thể cho từng bảng).

---

## 16. Kế hoạch đánh giá hiệu năng

| Bước | Mô tả | Công cụ | Kết quả mong đợi |
|------|-------|---------|------------------|
| 1 | Sinh dữ liệu kiểm thử (≥70.000 dòng/bảng chính) | Công cụ phát sinh hoặc tự code | Dữ liệu đủ lớn để kiểm chứng |
| 2 | Chạy truy vấn mà không có chỉ mục | STATISTICS IO, TIME, Execution Plan | Thời gian truy vấn cơ sở |
| 3 | Tạo chỉ mục theo thiết kế Phần 9, 10, 11 | SQL Server | Chỉ mục đã được tạo |
| 4 | Chạy lại truy vấn đã có chỉ mục | STATISTICS IO, TIME, Execution Plan | Thời gian truy vấn giảm xuống |
| 5 | Chạy truy vấn trên bảng chưa phân vùng | Execution Plan | Thời gian truy vấn trên toàn bảng |
| 6 | Chạy truy vấn trên bảng đã phân vùng | Execution Plan | Partition elimination, quét ít partition hơn |
| 7 | Chạy báo cáo trước và sau khi có bảng tổng hợp | Thời gian truy vấn | Báo cáo nhanh hơn với bảng tổng hợp |
| 8 | Kiểm thử đồng thời check-in giờ cao điểm | Công cụ mô phỏng đồng thời | Tra cứu quyền dưới 50ms |
| 9 | Chụp hình và ghi chú kết quả | Hình ảnh, ghi chú | Báo cáo so sánh có/không có giải pháp |

---

## 17. Những quyết định đã chốt

| STT | Quyết định | Phân loại | Lý do |
|-----|-----------|-----------|-------|
| 1 | Giữ nguyên 16 bảng từ thiết kế logic, không đổi tên, không đổi PK | ĐÃ THỐNG NHẤT | Thiết kế logic đã được thống nhất |
| 2 | CHECKIN dùng Phương án A: PK MaCheckIn đơn (unique nonclustered nonpartitioned), Clustered Index non-unique partitioned theo TGVao, Unique Nonclustered Index aligned trên (MaHV, TGVao) | ĐÃ THỐNG NHẤT | Giữ nguyên thiết kế logic, không bắt buộc partition switching |
| 3 | Không triển khai Partition Switching trong phạm vi hiện tại | ĐÃ THỐNG NHẤT | Đề cương không bắt buộc |
| 4 | PHONGTAP, LOYALTY_HISTORY, LICHSU_KHO, LUONG_HISTORY là bảng bổ sung, chưa được thêm vào thiết kế chính thức | ĐỀ XUẤT | Cần nhóm xác nhận |
| 5 | LOYALTY_HISTORY và LICHSU_KHO là bắt buộc theo quy trình 6 và 9 | ĐỀ XUẤT | Yêu cầu từ `ThietKeMucQuanNiem.md` |
| 6 | Phân vùng CHECKIN theo TGVao, granularity theo tháng | ĐÃ THỐNG NHẤT | Dữ liệu lớn >300.000 dòng/tháng |
| 7 | Không dùng CHECK CONSTRAINT cho ràng buộc đa bảng | ĐÃ THỐNG NHẤT | SQL Server không cho truy vấn bảng khác trong CHECK Constraint |
| 8 | Dùng UNIQUE (MaHD, MaHV) trên HOADON + FK ghép từ DANGKYGOI để đảm bảo MaHV khớp | ĐỀ XUẤT | Phương án khai báo, không cần Trigger |
| 9 | 15 bảng (ngoài CHECKIN) dùng PK CLUSTERED; CHECKIN dùng PK NONCLUSTERED (ngoại lệ) | ĐÃ THỐNG NHẤT | Tránh heap; không phụ thuộc mặc định SQL Server |
| 10 | Clustered Index CHECKIN khóa chỉ `(TGVao)`, không có MaCheckIn (uniquifier nội bộ) | ĐÃ THỐNG NHẤT | Khóa gọn, giảm row locator |
| 11 | Tên Unique Index CHECKIN giữ `IX_CHECKIN_UQ_MaHV_TGVao` | ĐÃ THỐNG NHẤT | Khớp thực tế triển khai |
| 12 | `IX_TONKHO_SoLuong` là index thường (không filtered), cần benchmark | ĐÃ THỐNG NHẤT | Predicate hai cột không hợp lệ trong filtered index |

---

## 18. Những quyết định cần nhóm xác nhận

| STT | Quyết định cần xác nhận | Phân loại | Lý do |
|-----|------------------------|-----------|-------|
| 1 | Có thêm bảng PHONGTAP không? | CHỜ NHÓM XÁC NHẠN | Cần cho báo cáo tỷ lệ lấp đầy phòng tập |
| 2 | Có thêm bảng LOYALTY_HISTORY không? (bắt buộc theo quy trình 6) | CHỜ NHÓM XÁC NHẠN | Yêu cầu từ `ThietKeMucQuanNiem.md` |
| 3 | Có thêm bảng LICHSU_KHO không? (bắt buộc theo quy trình 9) | CHỜ NHÓM XÁC NHẠN | Yêu cầu từ `ThietKeMucQuanNiem.md` |
| 4 | Có thêm bảng LUONG_HISTORY không? (phần mở rộng) | CHỜ NHÓM XÁC NHẠN | Yêu cầu từ `ThietKeMucQuanNiem.md` |
| 5 | Có phân vùng HOADON, DANGKYGOI, LICHHENPT không? | CHỜ NHÓM XÁC NHẠN | Cần đánh giá hiệu quả phân vùng |
| 6 | Có dùng Indexed View hoặc bảng tổng hợp cho báo cáo không? | CHỜ NHÓM XÁC NHẠN | Cần cân nhắc hiệu năng và độ phức tạp |
| 7 | Ngưỡng hạng Silver/Gold/Platinum cụ thể là bao nhiêu? | CHƯA ĐỦ THÔNG TIN | `ThietKeMucLogic.md` chưa nêu ngưỡng cụ thể |
| 8 | Thời lượng buổi PT chuẩn là bao nhiêu? | CHƯA ĐỦ THÔNG TIN | RB28 nêu thời lượng do trung tâm quy định nhưng chưa có giá trị |
| 9 | Công cụ sinh dữ liệu kiểm thử chọn công cụ nào? | CHỜ NHÓM XÁC NHẠN | Đề cương tham khảo danh sách công cụ nhưng chưa chọn |
| 10 | Công cụ quản lý tiến độ nhóm chọn công cụ nào? | CHỜ NHÓM XÁC NHẠN | Yêu cầu của đề cương |
| 11 | Có liên kết CHECKIN với PHONGTAP (thêm MaPhong vào CHECKIN) không? | CHỜ NHÓM XÁC NHẠN | Cần phân tích nghiệp vụ tính tỷ lệ lấp đầy |
| 12 | Có dùng Partition Switching sau này không? | CHỜ NHÓM XÁC NHẠN | Nếu có, cần chuyển sang Phương án B cho CHECKIN |

---

## 19. Checklist kiểm tra SQL Script ở giai đoạn sau

| STT | Nội dung kiểm tra | Phương án chi tiết | Trạng thái |
|-----|------------------|-------------------|------------|
| 1 | Tất cả 16 bảng đã được tạo đúng tên, đúng cột, đúng kiểu dữ liệu | So sánh với Phần 6 | Chưa triển khai |
| 2 | Khóa chính đúng theo thiết kế (đơn hoặc ghép) | So sánh với Phần 7.1 | Chưa triển khai |
| 3 | Khóa ngoại đúng bảng tham chiếu, đúng cột, cùng kiểu dữ liệu | So sánh với Phần 7.2 | Chưa triển khai |
| 4 | UNIQUE constraint đúng cột (SoDT, CCCD, MaThe, MaCN trong QUANLYCN, (MaHV, TGVao) trong CHECKIN) | So sánh với Phần 7.3 | Chưa triển khai |
| 5 | CHECK constraint đúng miền giá trị (HangTV, TrangThai, LoaiGoi, v.v.) | So sánh với Phần 7.4 | Chưa triển khai |
| 6 | DEFAULT constraint đúng giá trị (DiemLoyalty=0, TrangThai='Đang hoạt động', v.v.) | So sánh với Phần 7.5 | Chưa triển khai |
| 7 | CHECKIN có PK MaCheckIn là Unique Nonclustered Index nonpartitioned | So sánh với Phần 10.1 | Chưa triển khai |
| 8 | CHECKIN có Clustered Index non-unique partitioned theo TGVao | So sánh với Phần 10.2 | Chưa triển khai |
| 9 | CHECKIN có Unique Nonclustered Index aligned trên (MaHV, TGVao) | So sánh với Phần 10.3 | Chưa triển khai |
| 10 | Không có CHECK CONSTRAINT tham chiếu bảng khác | So sánh với Phần 7.6 | Chưa triển khai |
| 11 | Các chỉ mục theo thiết kế Phần 11 không trùng lặp | So sánh với bảng chỉ mục | Chưa triển khai |
| 12 | Dữ liệu kiểm thử ≥70.000 dòng cho các bảng cần minh hoạ | So sánh với Phần 15.1 | Chưa triển khai |
| 13 | Kế hoạch đánh giá hiệu năng đã được thực thi (Execution Plan, STATISTICS IO, TIME) | So sánh với Phần 16 | Chưa triển khai |

---

## 20. Kiểm tra tính nhất quán

| Tài liệu nguồn | Nội dung | Tính nhất quán với Physical Design Specification |
|---------------|----------|--------------------------------------------------|
| `DeCuong_DoAn.md` | 12 chi nhánh, 3 hạng hội viên, 1 điểm = 100.000 VNĐ, 5 vấn đề hiệu năng, ≥70.000 dòng kiểm thử | Đã bảo đảm đầy đủ trong thiết kế |
| `ThietKeMucQuanNiem.md` | 10 quy trình, 38 ràng buộc RB01–RB38, bảng tần suất chức năng | Đã bao phủ tất cả ràng buộc trong Phần 7, chỉ mục trong Phần 11 |
| `ThietKeMucLogic.md` | 16 quan hệ, khóa chính/ngoại, kiểu dữ liệu, dạng chuẩn | Đã bảo đảm đầy đủ trong Phần 4–7 |
| `ERD_Trang_03.png` | 15 thực thể mức quan niệm | Kilo chưa đọc trực tiếp được hình ảnh; đối chiếu dựa trên văn bản Markdown, không tuyên bố đã đọc hình |

**Kết luận:** Tài liệu này đủ chi tiết để một thành viên khác có thể triển khai SQL Server mà không phải tự suy nghĩ lại cấu trúc Database hoặc tự ý thay đổi các quyết định thiết kế. Tất cả các quyết định cần nhóm xác nhận đã được liệt kê rõ ràng ở Phần 18.

