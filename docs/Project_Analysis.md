# Báo cáo phân tích tài liệu đồ án FitLife Hub Database

> Nguồn: `DeCuong_DoAn.md`, `ThietKeMucQuanNiem.md`, `ThietKeMucLogic.md`, `ERD_Trang_03.png` (thư mục `docs/`)

## 1. Xác nhận trạng thái đọc tài liệu

| Tài liệu | Trạng thái | Ghi chú |
|----------|-----------|---------|
| `DeCuong_DoAn.md` | Đã đọc toàn bộ | 4 trang PDF, 177 dòng |
| `ThietKeMucQuanNiem.md` | Đã đọc toàn bộ | 22 trang PDF, 1345 dòng |
| `ThietKeMucLogic.md` | Đã đọc toàn bộ | 34 trang PDF, 1716 dòng |
| `ERD_Trang_03.png` | **Không đọc trực tiếp** | Mô hình không hỗ trợ image input. Phần đối chiếu ERD được xác nhận thủ công dựa trên văn bản trong `ThietKeMucQuanNiem.md` (trang 3) và `ThietKeMucLogic.md` (trang 5–13). |

**Lưu ý quan trọng:** Kilo chưa trực tiếp đọc được hình ảnh ERD. Không tuyên bố AI đã đọc hình nếu chưa thực sự đọc được. Phần đối chiếu hình ảnh được xác nhận thủ công dựa trên nội dung văn bản của 3 file Markdown.

## 1.1. Phân tích ERD mức quan niệm so với thiết kế mức logic

| Mục | Mức quan niệm (ERD) | Mức logic (Thiết kế quan hệ) |
|-----|---------------------|------------------------------|
| Số lượng thành phần | 15 thực thể | 16 quan hệ |
| CHINHANH_TIENICH | Không có (TienIch là thuộc tính đa trị của CHINHANH) | Có (được tách ra từ thuộc tính đa trị TienIch của CHINHANH) |
| Thành phần khác | 14 thực thể còn lại | 15 quan hệ tương ứng |

**Giải thích:** Khi chuyển từ ERD mức quan niệm sang lược đồ quan hệ mức logic, thuộc tính đa trị `TienIch` của thực thể `CHINHANH` đã được tách thành quan hệ riêng `CHINHANH_TIENICH(MaCN, TienIch, TrangThai)` để đảm bảo dạng chuẩn 1NF (mỗi ô chứa giá trị nguyên tử). Do đó, số lượng tăng từ 15 thực thể ở mức quan niệm lên 16 quan hệ ở mức logic.

**Cách xác nhận:** Thông tin trên được xác nhận thủ công bằng cách đối chiếu văn bản trong `ThietKeMucQuanNiem.md` (mô tả ERD trang 3) với `ThietKeMucLogic.md` (mô tả 16 quan hệ và phân tích chuẩn hóa của CHINHANH/CHINHANH_TIENICH tại trang 18–19). Hình ảnh `ERD_Trang_03.png` chưa được đọc trực tiếp do hạn chế nhập liệu ảnh.

## 1.2. Phân tích tần suất chức năng (theo ThietKeMucQuanNiem.md, trang 15–22)

Tài liệu `ThietKeMucQuanNiem.md` đã cung cấp bảng phân tích tần suất chức năng cho 10 quy trình nghiệp vụ (trang 15–22). Dữ liệu tần suất được dùng trực tiếp, không cần nhóm tự suy đoán thêm.

### Quy ước mức độ
- **Cao:** Chức năng phát sinh liên tục, thường xuyên hoặc cần xử lý gần thời gian thực.
- **Trung bình:** Chức năng phát sinh nhiều lần trong ngày nhưng không liên tục.
- **Thấp:** Chức năng phát sinh theo nhu cầu quản lý hoặc định kỳ.

### Tóm tắt tần suất theo quy trình

| Quy trình | Chức năng | Tần suất ước tính | Mức độ | Ràng buộc chức năng chính |
|-----------|-----------|-------------------|--------|---------------------------|
| Q1: Quản lý Chi nhánh | Tra cứu thông tin chi nhánh | 10–50 lần/ngày | Trung bình | Chỉ trả về chi nhánh tồn tại; thuộc phạm vi quyền truy cập |
| Q1: Quản lý Chi nhánh | Quản lý thông tin chi nhánh | 1–5 lần/tháng | Thấp | Mã CN duy nhất; giờ mở/đóng hợp lệ |
| Q1: Quản lý Chi nhánh | Quản lý dịch vụ và tiện ích | 1–10 lần/tuần | Thấp | Dịch vụ gắn đúng CN; không liên kết trùng |
| Q2: Quản lý Nhân sự | Quản lý hồ sơ nhân viên | 1–5 lần/ngày | Trung bình | Mã NV duy nhất; thông tin bắt buộc không trống |
| Q2: Quản lý Nhân sự | Quản lý lương nhân viên | 1–5 lần/tuần | Thấp | Lương cơ bản không âm |
| Q2: Quản lý Nhân sự | Điều chuyển nhân viên | 0–5 lần/tuần | Thấp | CN nguồn/dest tồn tại; NgayKT ≥ NgayBD |
| Q2: Quản lý Nhân sự | Tra cứu lịch sử công tác | 5–20 lần/ngày | Trung bình | Xác định CN công tác theo thời điểm |
| Q2: Quản lý Nhân sự | Thống kê hoa hồng PT | 1–5 lần/ngày | Thấp | Chỉ tính buổi đã hoàn thành; CN theo lịch sử công tác |
| Q3: Quản lý Hội viên | Đăng ký hội viên | 10–50 lần/ngày | Trung bình | MaHV duy nhất; SoDT/CCCD không trùng |
| Q3: Quản lý Hội viên | Tra cứu thông tin hội viên | 100–500 lần/ngày | Cao | Tìm theo MaHV/SoDT/CCCD; phân quyền |
| Q3: Quản lý Hội viên | Cập nhật thông tin hội viên | 5–30 lần/ngày | Trung bình | Không cập nhật SoDT/CCCD thành giá trị của HV khác |
| Q3: Quản lý Hội viên | Tra cứu lịch sử hội viên | 20–100 lần/ngày | Trung bình | Liên kết đúng một hội viên |
| Q4: Quản lý Danh mục | Quản lý danh mục gói dịch vụ | 1–5 lần/tuần | Thấp | MaGoi duy nhất; giá không âm; gói PT có SoBuoiPT > 0 |
| Q4: Quản lý Danh mục | Quản lý danh mục sản phẩm | 1–10 lần/tuần | Thấp | MaSP duy nhất; giá bán không âm |
| Q4: Quản lý Danh mục | Tra cứu gói/sản phẩm | 100–500 lần/ngày | Cao | Chỉ chọn gói/SP đang kinh doanh |
| Q5: Đăng ký Gói/Mua SP/Lập HD | Tạo hóa đơn | 100–500 lần/ngày | Cao | MaHD duy nhất; gắn HV, NV, CN |
| Q5: Đăng ký Gói/Mua SP/Lập HD | Thêm chi tiết hóa đơn | 100–500 lần/ngày | Cao | XOR MaSP/MaGoi; SoLuong > 0; DonGia lưu tại thời điểm bán |
| Q5: Đăng ký Gói/Mua SP/Lập HD | Kiểm tra tồn kho | 50–300 lần/ngày | Cao | Số lượng không vượt tồn khả dụng tại CN |
| Q5: Đăng ký Gói/Mua SP/Lập HD | Tính tổng tiền và giảm giá | 100–500 lần/ngày | Cao | TongTien = Σ(SoLuong × DonGia) − GiamGia |
| Q5: Đăng ký Gói/Mua SP/Lập HD | Lưu hóa đơn chờ | 100–500 lần/ngày | Cao | TrangThai = Chờ thanh toán |
| Q6: Thanh toán/Kích hoạt/Tích điểm | Xác nhận thanh toán | 100–500 lần/ngày | Cao | Hình thức TT ∈ {Tiền mặt, VNPay, Thẻ}; không thanh toán trùng |
| Q6: Thanh toán/Kích hoạt/Tích điểm | Kích hoạt gói dịch vụ | 50–300 lần/ngày | Cao | Chỉ khi HD Đã thanh toán; NgayHetHan > NgayBD |
| Q6: Thanh toán/Kích hoạt/Tích điểm | Cập nhật tồn kho | 20–200 lần/ngày | Cao | Trừ kho đúng một lần; tồn không âm |
| Q6: Thanh toán/Kích hoạt/Tích điểm | Tích điểm Loyalty | 100–500 lần/ngày | Cao | 1 điểm = 100.000 VNĐ; không cộng trùng |
| Q6: Thanh toán/Kích hoạt/Tích điểm | Cộng dồn chi tiêu, xét hạng | 100–500 lần/ngày | Cao | Không quét lại toàn bộ HD mỗi lần thanh toán |
| Q6: Thanh toán/Kích hoạt/Tích điểm | Tra cứu điểm và hạng | 20–100 lần/ngày | Trung bình | Lấy từ hồ sơ hiện hành; đối chiếu giao dịch |
| Q7: Đặt lịch PT | Tra cứu lịch trống PT | 20–100 lần/ngày | Trung bình | Hiển thị khung giờ trống, không trùng lịch đã đặt |
| Q7: Đặt lịch PT | Đặt lịch PT | 10–80 lần/ngày | Trung bình | Gói PT còn hiệu lực; PT và CN hợp lệ; giờ tập trong khung CN |
| Q7: Đặt lịch PT | Kiểm tra trùng lịch PT | 10–80 lần/ngày | Trung bình | Một PT không bị chồng lấn lịch |
| Q7: Đặt lịch PT | Hủy/thay đổi lịch hẹn | 1–20 lần/ngày | Trung bình | Chỉ lịch Đã đặt mới được đổi/hủy |
| Q7: Đặt lịch PT | Xác nhận hoàn thành buổi tập | 10–80 lần/ngày | Trung bình | Giảm SoBuoiConLai đúng 1 |
| Q7: Đặt lịch PT | Ghi nhận đánh giá PT | 1–30 lần/ngày | Trung bình | Chỉ buổi Đã hoàn thành; điểm ∈ [1, 5] |
| Q8: Check-in/Check-out | Xác thực hội viên | Khoảng 10.000 lượt/ngày; tăng mạnh 17h–20h | Cao | Tra cứu quyền vào cổng dưới 50ms |
| Q8: Check-in/Check-out | Ghi nhận Check-in | Khoảng 10.000 lượt/ngày | Cao | Lưu MaHV, MaCN, TGVao, CuaKiemSoat |
| Q8: Check-in/Check-out | Ghi nhận Check-out | Khoảng tương đương số lượt Check-in/ngày | Cao | TGRa ≥ TGVao; không cập nhật lặp |
| Q8: Check-in/Check-out | Tra cứu lịch sử Check-in | 10–100 lần/ngày | Trung bình | Lọc đúng HV, CN, khoảng thời gian; không thay đổi log gốc |
| Q8: Check-in/Check-out | Thống kê lượt ra vào | 5–30 lần/ngày | Trung bình | Chỉ tính Check-in hợp lệ; quy tắc đếm thống nhất |
| Q9: Quản lý Kho | Nhập kho sản phẩm | 5–30 lần/ngày | Trung bình | Số lượng nhập là số nguyên dương |
| Q9: Quản lý Kho | Xuất kho sản phẩm | 20–200 lần/ngày | Cao | Số lượng xuất > 0, không vượt tồn; tồn sau xuất không âm |
| Q9: Quản lý Kho | Điều chuyển hàng hóa | 1–10 lần/ngày | Trung bình | CN nguồn ≠ CN đích; xuất và nhập phải khớp |
| Q9: Quản lý Kho | Tra cứu tồn kho | 20–100 lần/ngày | Trung bình | Tồn theo từng cặp SP–CN; không gộp gây nhầm lẫn |
| Q9: Quản lý Kho | Cảnh báo tồn thấp | Kiểm tra sau mỗi lần cập nhật tồn kho | Trung bình | Cảnh báo khi SoLuongTon ≤ ngưỡng; không gửi lặp |
| Q9: Quản lý Kho | Kiểm kê và điều chỉnh tồn kho | 1–4 lần/tháng | Thấp | Số lượng thực tế không âm; ghi lý do, người thực hiện |
| Q10: Thống kê và Báo cáo | Báo cáo doanh thu | 5–30 lần/ngày | Trung bình | Chỉ tính HD thanh toán thành công; phân bổ đúng CN và kỳ |
| Q10: Thống kê và Báo cáo | Thống kê Check-in và tỷ lệ lấp đầy | 5–30 lần/ngày | Trung bình | Chỉ tính Check-in hợp lệ; cần dữ liệu sức chứa phòng |
| Q10: Thống kê và Báo cáo | Báo cáo SP và gói dịch vụ bán chạy | 1–10 lần/ngày | Trung bình | Chỉ tính giao dịch đã thanh toán; không tính HD hủy/chưa TT |
| Q10: Thống kê và Báo cáo | Báo cáo tồn kho | 1–10 lần/ngày | Trung bình | Đối chiếu tồn theo từng SP và từng CN |
| Q10: Thống kê và Báo cáo | Báo cáo hội viên | 1–5 lần/ngày | Thấp | Phân loại Silver/Gold/Platinum; HV sắp hết hạn dựa trên gói |
| Q10: Thống kê và Báo cáo | Báo cáo hiệu suất PT | 1–5 lần/ngày | Thấp | Chỉ tính buổi đã hoàn thành; hoa hồng dùng CN công tác tại thời điểm dạy |
| Q10: Thống kê và Báo cáo | Báo cáo nhân sự | 1–5 lần/ngày | Thấp | Phân biệt CN hiện tại với lịch sử công tác; phân quyền xem lương |
| Q10: Thống kê và Báo cáo | Cập nhật dữ liệu tổng hợp | Sau các giao dịch liên quan hoặc theo lịch định kỳ | Cao | Dữ liệu tổng hợp nhất quán với giao dịch gốc; không bỏ sót/trùng |

### Yêu cầu mô phỏng hiệu năng cao điểm
- Quá trình Check-in giờ cao điểm (17h00–20h00) yêu cầu mô phỏng hơn **10.000 lượt truy cập đồng thời** trên toàn hệ thống.
- Mục tiêu tra cứu quyền vào cổng phải dưới **50ms**.

---

## 2. Tổng quan hệ thống FitLife Hub

| Mục | Nội dung |
|-----|----------|
| Tên đề tài | Hệ thống Quản lý Chuỗi phòng tập FitLife Hub |
| Môn học | CSC12002 - Cơ sở dữ liệu nâng cao |
| Mã số đồ án | 2627.ADB.01 |
| Thời gian thực hiện | 10 tuần |
| Hình thức | Theo nhóm, nộp qua Moodle |
| Giảng viên hướng dẫn | TS. Vũ Thị Mỹ Hằng, ThS. Tiết Gia Hồng |
| Mục tiêu | Quan sát, hiểu quy trình hệ thống thực tế, thu thập dữ liệu, tự thiết kế và cài đặt mô phỏng quy trình |

**Mô tả hệ thống:** FitLife Hub là chuỗi 12 chi nhánh tại các thành phố lớn, cung cấp dịch vụ phòng tập (Gym/Yoga/GroupX), HLV cá nhân, Spa/Sauna, và cửa hàng bán thực phẩm bổ sung/phụ kiện tập luyện.

**Thành viên nhóm (4 thành viên):**
1. 24127064 - Lương Minh Khôi
2. 24127116 - Phạm Lâm Quyền (nhóm trưởng)
3. 24127339 - Trần Nhật Đăng
4. 24127354 - Phan Ngọc Duy

---

## 3. Quy trình nghiệp vụ của hệ thống (10 quy trình)

| STT | Quy trình | Tác nhân thực hiện |
|-----|-----------|-------------------|
| 1 | Quản lý Chi nhánh và Tiện ích | Quản trị viên hệ thống, Quản lý chi nhánh |
| 2 | Quản lý Nhân sự và Điều chuyển Công tác | Quản lý chi nhánh, Ban giám đốc, Quản trị viên hệ thống |
| 3 | Quản lý và Đăng ký Hội viên | Khách hàng/Hội viên, Nhân viên lễ tân, Quản trị viên hệ thống |
| 4 | Quản lý Danh mục Gói dịch vụ và Sản phẩm bán lẻ | Quản trị viên hệ thống, Quản lý chi nhánh |
| 5 | Đăng ký Gói dịch vụ, Mua Sản phẩm và Lập Hóa đơn | Hội viên/Khách hàng, Nhân viên bán hàng, Nhân viên lễ tân |
| 6 | Thanh toán Hóa đơn, Kích hoạt Gói dịch vụ và Tích điểm Loyalty | Hội viên, Nhân viên bán hàng, Nhân viên lễ tân, Hệ thống tự động, Cổng thanh toán VNPay |
| 7 | Đặt lịch và Thực hiện Buổi tập Huấn luyện viên Cá nhân (PT 1-1) | Hội viên, Huấn luyện viên cá nhân, Nhân viên lễ tân, Hệ thống tự động |
| 8 | Check-in / Check-out và Kiểm soát Cửa quay Tự động | Hội viên, Thiết bị kiểm soát cửa quay (QR/RFID), Hệ thống tự động |
| 9 | Quản lý Kho và Tồn kho Sản phẩm Bán lẻ | Quản lý chi nhánh, Nhân viên bán hàng, Nhân viên được phân quyền quản lý kho, Hệ thống tự động |
| 10 | Thống kê và Báo cáo Quản trị | Quản lý chi nhánh, Ban giám đốc, Quản trị viên hệ thống |

---

## 4. Danh sách bảng và mối quan hệ (16 quan hệ)

Dựa trên `ThietKeMucLogic.md` (giai đoạn 2 - Thiết kế mức logic), nhóm chia 16 quan hệ thành 4 mảng nghiệp vụ:

### Mảng hội viên
| Bảng | Khóa chính | Khóa ngoại | Mô tả ngắn |
|------|-----------|-----------|------------|
| HOIVIEN | MaHV | Không | Thông tin hội viên |
| DANGKYGOI | MaDKG | MaHV → HOIVIEN, MaGoi → GOIDICHVU, MaHD → HOADON | Đăng ký gói dịch vụ |
| CHECKIN | MaCheckIn | MaHV → HOIVIEN, MaCN → CHINHANH | Lượt check-in/check-out |
| LICHHENPT | MaLH | MaDKG → DANGKYGOI, MaPT → HLV(MaNV), MaCN → CHINHANH | Lịch hẹn PT |

### Mảng bán hàng
| Bảng | Khóa chính | Khóa ngoại | Mô tả ngắn |
|------|-----------|-----------|------------|
| HOADON | MaHD | MaHV → HOIVIEN, MaNV → NHANVIEN, MaCN → CHINHANH | Hóa đơn |
| CHITIETBANHANG | MaCTBH | MaHD → HOADON, MaSP → SANPHAM, MaGoi → GOIDICHVU | Chi tiết bán hàng |
| SANPHAM | MaSP | Không | Sản phẩm bán lẻ |
| TONKHO | (MaCN, MaSP) | MaCN → CHINHANH, MaSP → SANPHAM | Tồn kho theo chi nhánh |

### Mảng chi nhánh & danh mục
| Bảng | Khóa chính | Khóa ngoại | Mô tả ngắn |
|------|-----------|-----------|------------|
| CHINHANH | MaCN | Không | Chi nhánh |
| CHINHANH_TIENICH | (MaCN, TienIch) | MaCN → CHINHANH | Tiện ích của chi nhánh |
| GOIDICHVU | MaGoi | Không | Gói dịch vụ |
| GOIPT | MaGoi | MaGoi → GOIDICHVU | Gói PT 1-1 (chuyên biệt hóa GOIDICHVU) |

### Mảng nhân sự
| Bảng | Khóa chính | Khóa ngoại | Mô tả ngắn |
|------|-----------|-----------|------------|
| NHANVIEN | MaNV | Không | Nhân viên |
| HLV | MaNV | MaNV → NHANVIEN | Huấn luyện viên (chuyên biệt hóa) |
| QUANLYCN | MaNV | MaNV → NHANVIEN, MaCN → CHINHANH | Quản lý chi nhánh (1-1) |
| CONGTAC | (MaNV, MaCN, NgayBD) | MaNV → NHANVIEN, MaCN → CHINHANH | Lịch sử công tác / điều chuyển |

**Tổng số quan hệ:** 16 (không phân rã thêm, tất cả đạt BCNF ngoại trừ HOIVIEN giữ 2NF chủ ý)

---

## 5. Thành viên và phạm vi phụ trách (theo ThietKeMucLogic.md)

| Thành viên | MSSV | Nội dung phụ trách | Ràng buộc |
|------------|------|-------------------|-----------|
| Lương Minh Khôi | 24127064 | HOIVIEN, DANGKYGOI, CHECKIN, LICHHENPT: lược đồ, khóa, phụ thuộc hàm, dạng chuẩn, mô tả thuộc tính | RB01–RB06, RB23–RB24, RB32–RB35 |
| Phạm Lâm Quyền (nhóm trưởng) | 24127116 | HOADON, CHITIETBANHANG, SANPHAM, TONKHO: lược đồ, khóa, phụ thuộc hàm, dạng chuẩn, mô tả thuộc tính. Phân công, tổng hợp báo cáo | RB11, RB13–RB22 |
| Trần Nhật Đăng | 24127339 | CHINHANH, CHINHANH_TIENICH, GOIDICHVU, GOIPT: lược đồ, khóa, phụ thuộc hàm, dạng chuẩn, mô tả thuộc tính; tách thuộc tính đa trị TienIch | RB07–RB10, RB12 |
| Phan Ngọc Duy | 24127354 | NHANVIEN, HLV, QUANLYCN, CONGTAC: lược đồ, khóa, phụ thuộc hàm, dạng chuẩn, mô tả thuộc tính | RB25–RB31, RB36–RB38 |

---

## 6. Ràng buộc toàn vẹn RB01 – RB38

### 38 ràng buộc (trích từ ThietKeMucQuanNiem.md và ThietKeMucLogic.md)

| Mã | Bối cảnh | Nội dung ngắn |
|----|----------|---------------|
| RB01 | HOIVIEN | MaHV duy nhất; HoTen, SoDT không được để trống |
| RB02 | HOIVIEN | SoDT, CCCD, MaThe không được trùng giữa các hội viên; không cập nhật thành giá trị đã thuộc về hội viên khác |
| RB03 | HOIVIEN | HangTV chỉ nhận Silver, Gold, Platinum |
| RB04 | HOIVIEN, HOADON | DiemLoyalty, ChiTieuNam, HangTV là dữ liệu tổng hợp; phải nhất quán với giao dịch gốc |
| RB05 | HOIVIEN, HOADON | 1 điểm = 100.000 VNĐ chi tiêu; không cộng điểm hai lần cho một hóa đơn |
| RB06 | HOIVIEN, HOADON | ChiTieuNam = tổng TongTien các hóa đơn Đã thanh toán trong kỳ 12 tháng; cộng dồn ngay khi thanh toán, không quét lại toàn bộ |
| RB07 | CHINHANH | MaCN duy nhất; TenCN, DiaChi, SoDT không để trống; GioDong > GioMo |
| RB08 | CHINHANH_TIENICH, CHINHANH | Dịch vụ gắn với đúng chi nhánh; không tạo liên kết trùng (MaCN, TienIch); ngừng cung cấp không xóa lịch sử |
| RB09 | GOIDICHVU | MaGoi duy nhất; TenGoi không trống; giá không âm; thời hạn > 0; loại gói hợp lệ (Gym, Yoga, GroupX, PT 1-1, Spa/Sauna) |
| RB10 | GOIDICHVU, GOIPT | Gói PT 1-1 bắt buộc có dòng trong GOIPT với SoBuoiPT > 0; gói không phải PT không có dòng trong GOIPT |
| RB11 | SANPHAM | MaSP duy nhất; TenSP, LoaiSP không trống; GiaBan không âm |
| RB12 | GOIDICHVU, SANPHAM, CHITIETBANHANG | Ngừng kinh doanh thay vì xóa; chỉ chọn gói/sản phẩm đang kinh doanh khi lập chi tiết |
| RB13 | TONKHO | SoLuongTon không âm |
| RB14 | TONKHO, CHITIETBANHANG, HOADON | Số lượng yêu cầu không vượt tồn khả dụng tại chi nhánh giao dịch |
| RB15 | TONKHO, HOADON, CHITIETBANHANG | Trừ kho đúng một lần khi hóa đơn Đã thanh toán và DaTruKho = 0; sau đó đặt DaTruKho = 1 |
| RB16 | TONKHO | Ngưỡng tồn tối thiểu không âm; cảnh báo khi SoLuongTon ≤ ngưỡng, không gửi lặp |
| RB17 | HOADON, HOIVIEN, NHANVIEN, CHINHANH | MaHD duy nhất; hóa đơn gắn với hội viên, nhân viên lập, chi nhánh tồn tại |
| RB18 | HOADON | HinhThucTT ∈ {Tiền mặt, VNPay, Thẻ}; chỉ xác nhận khi nhận đủ tiền; không thanh toán trùng |
| RB19 | HOADON, CHITIETBANHANG | Hóa đơn mới = Chờ thanh toán; chỉ chuyển sang Đã thanh toán (có ≥1 dòng chi tiết) hoặc Đã hủy; không chuyển ngược |
| RB20 | HOADON, CHITIETBANHANG, GOIDICHVU, SANPHAM | Hóa đơn Đã thanh toán không được xóa/sửa giao dịch; DonGia lưu giá tại thời điểm bán |
| RB21 | HOADON, CHITIETBANHANG | TongTien = tổng thành tiền chi tiết − GiamGia; 0 ≤ GiamGia ≤ tổng thành tiền |
| RB22 | CHITIETBANHANG | Mỗi dòng đúng một trong MaSP hoặc MaGoi (XOR); SoLuong > 0; DonGia ≥ 0 |
| RB23 | DANGKYGOI, HOADON, GOIPT | Kích hoạt chỉ khi hóa đơn Đã thanh toán; NgayHetHan > NgayBD; gói PT 1-1: SoBuoiConLai = SoBuoiPT |
| RB24 | DANGKYGOI, GOIDICHVU | Gói mới cùng loại nối tiếp bắt đầu sau ngày hết hạn gói trước (NgayBD mới > NgayHetHan cũ) |
| RB25 | LICHHENPT | TrangThai ∈ {Đã đặt, Đã hoàn thành, Hủy} |
| RB26 | LICHHENPT, DANGKYGOI, GOIDICHVU, HLV, CHINHANH | MaDKG thuộc gói PT 1-1 đang hoạt động; ngày tập trong [NgayBD, NgayHetHan]; SoBuoiConLai > 0; MaPT là HLV; chi nhánh hoạt động, giờ tập trong khung GioMo–GioDong |
| RB27 | LICHHENPT, HLV, CONGTAC | Tại ngày tập, PT có dòng CONGTAC ở đúng chi nhánh với NgayBD ≤ ngày tập ≤ NgayKT (hoặc NgayKT = NULL) |
| RB28 | LICHHENPT | Một PT không có hai lịch hẹn chưa hủy chồng lấn thời gian |
| RB29 | LICHHENPT | Chỉ lịch Đã đặt mới được đổi/hủy; lịch Đã hoàn thành/Hủy không được sửa; hủy không xóa dòng; đổi lịch kiểm tra lại RB26–RB28 |
| RB30 | LICHHENPT, DANGKYGOI | Chuyển Đã đặt → Đã hoàn thành giảm SoBuoiConLai đúng 1, không âm |
| RB31 | LICHHENPT | Chỉ buổi Đã hoàn thành có điểm đánh giá; điểm ∈ [1, 5] |
| RB32 | CHECKIN, DANGKYGOI, CHINHANH_TIENICH | Check-in chỉ khi có đăng ký Đang hoạt động, TGVao trong [NgayBD, NgayHetHan], chi nhánh cung cấp dịch vụ của gói; tra cứu quyền dưới 50ms |
| RB33 | CHECKIN, HOIVIEN, CHINHANH | Ghi sau khi xác thực thành công; lưu đầy đủ MaHV, MaCN, TGVao, CuaKiemSoat; MaHV, MaCN phải tồn tại |
| RB34 | CHECKIN | TGRa = NULL khi chưa ra; TGRa ≥ TGVao |
| RB35 | CHECKIN | Log gốc: không xóa, không sửa MaHV, MaCN, TGVao, CuaKiemSoat; chỉ ghi TGRa một lần khi check-out |
| RB36 | NHANVIEN, HLV, QUANLYCN, CONGTAC | MaNV duy nhất; HoTen, SoDT, ChucVu không trống; ChucVu thuộc danh mục; LuongCoBan không âm; TyLeHoaHong ∈ [0, 100] |
| RB37 | CONGTAC, NHANVIEN, CHINHANH | NV và CN của dòng công tác phải tồn tại; NgayKT = NULL hoặc ≥ NgayBD; điều chuyển bằng ghi NgayKT dòng cũ + thêm dòng mới |
| RB38 | CONGTAC | Cùng NV, các dòng LoaiPhanCong = Chính không chồng lấn [NgayBD, NgayKT]; dòng Kiêm nhiệm được phép trùng |

---

## 7. Năm vấn đề hiệu năng mà đề cương yêu cầu giải quyết

| STT | Vấn đề | Mô tả | Nhiệm vụ sinh viên | Mục tiêu hiệu năng |
|-----|--------|-------|-------------------|-------------------|
| 1 | Nghẽn Check-in giờ cao điểm | 17h–20h hàng ngày >10.000 lượt check-in đồng thời. Truy vấn xác thực hội viên (kiểm tra hạn gói + lưu log) bị đơ, gây ùn tắc cửa quay | Đề xuất cấu trúc bảng/Index/kỹ thuật lưu trữ/partition log check-in | Tra cứu quyền vào cổng dưới 50ms |
| 2 | Xung đột đặt lịch HLV cá nhân | Hai hội viên cùng lúc đặt cùng một PT cùng khung giờ; giao dịch đồng thời bị ghi đè → PT trùng lịch | Đề xuất cơ chế ràng buộc ngăn chặn tuyệt đối Overbooking | Ngăn chặn trùng lịch PT |
| 3 | Bùng explosion dữ liệu Log & báo cáo doanh thu chậm | Bảng Check-in và lịch sử tập luyện tăng >300.000 dòng/tháng. Báo cáo Tỷ lệ lấp đầy phòng tập hoặc Doanh thu theo tháng mất >1 phút | Đề xuất giải pháp phân vùng dữ liệu và thiết kế bảng tổng hợp/View/Trigger | Tối ưu hóa báo cáo |
| 4 | Chi phí tính toán lại hạng hội viên bị quá tải | Mỗi lần thanh toán, hệ thống chạy SUM() tổng tiền 12 tháng qua để xét hạng Silver/Gold/Platinum và tính điểm thưởng; làm chậm in hóa đơn | Thiết kế lại cấu trúc lưu trữ điểm/hạng để thanh toán không bị nghẽn | Thanh toán không bị nghẽn do tính toán hạng |
| 5 | Tra cứu Lịch sử điều chuyển Nhân sự & Lương/Hoa hồng sai lệch | PT chuyển từ CN A sang CN B trong tháng. Khi tính hoa hồng (dựa trên số buổi dạy tại từng CN), truy vấn xác định thời điểm tập, PT thuộc CN nào bị sai | Thiết kế lược đồ quản lý Lịch sử công tác/Điều chuyển hợp lý | Truy vấn hoa hồng chuẩn xác và nhanh |

---

## 8. Yêu cầu đối với giai đoạn thiết kế vật lý

Theo `DeCuong_DoAn.md` (Giai đoạn 2) và `ThietKeMucLogic.md`:

1. **Bảng thiết kế cơ sở dữ liệu mức vật lý** theo đề xuất của nhóm
2. **Đề xuất cải thiện hiệu quả truy vấn** dựa trên thiết kế đề xuất
3. **Source code của project mô phỏng** một số chức năng (tìm kiếm, thêm/xóa/sửa, thống kê) có tần suất cao và thấp, bao gồm các kịch bản minh hoạ hiệu quả của các giải pháp cải thiện hiệu suất
4. **Source script tạo CSDL, query, index, partition…**
5. **Tạo, thực thi các chỉ mục, chụp hình và giải thích kết quả**, so sánh giữa có/không có áp dụng giải pháp nâng cao hiệu suất
6. **Mô tả 8 đến 10 kịch bản sử dụng** có liên quan nhau trong hệ thống, xác định tần suất các truy vấn liên quan
7. Áp dụng kiến thức lý thuyết về phân tích dữ liệu mức vật lý để xác định các giải pháp phù hợp
8. **Sinh dữ liệu kiểm thử** đủ lớn để kiểm chứng các đề xuất chỉ mục (≥70,000 dòng/bảng) cho một số bảng cần minh hoạ

**Trong đó phải sử dụng:** Chỉ mục (Index), Phân vùng (Partition), Stored Procedure, Function, Trigger.

**Trọng số thang điểm:**
- Mức quan niệm: 20%
- Mức logic: 10%
- Mức vật lý: 50% (script CSDL, stored, function, trigger, phân tích tần suất, chỉ mục, partition, báo cáo…)
- Cài đặt ứng dụng: 20%

---

## 9. Yêu cầu về ứng dụng mô phỏng

- Dự án mô phỏng một số chức năng (tìm kiếm, thêm/xóa/sửa, thống kê)
- Có tần suất cao và thấp
- Bao gồm được các kịch bản minh hoạ hiệu quả của các giải pháp cải thiện hiệu suất
- Có thể là Web hoặc WinForm
- Tất cả thành viên đều tham gia vào các giai đoạn (quan niệm, logic, vật lý, cài đặt)

---

## 10. Yêu cầu về dữ liệu kiểm thử và đánh giá hiệu năng

| Yêu cầu | Chi tiết |
|---------|----------|
| Dữ liệu kiểm thử | Sinh dữ liệu đủ lớn để kiểm chứng các đề xuất chỉ mục (≥70,000 dòng/bảng) cho một số bảng cần minh hoạ |
| Công cụ phát triển dữ liệu | Sinh viên tự phát sinh hoặc tự code; tham khảo công cụ phát sinh dữ liệu kiểm tra dữ liệu khoá ngoại |
| Kiểm tra khoá ngoại | Kiểm tra dữ liệu khoá ngoại khi sinh dữ liệu |
| So sánh hiệu năng | Chụp hình và giải thích kết quả, so sánh giữa có/không có áp dụng giải pháp nâng cao hiệu suất |
| Công cụ quản lý tiến độ | Nhóm cần sử dụng 1 công cụ quản lý phân công và theo dõi tiến độ nhóm |

---

## 11. Các sản phẩm cuối cùng nhóm cần bàn giao

Theo `DeCuong_DoAn.md` trang 4:

1. **Báo cáo tổng kết** từ giai đoạn phân tích, thiết kế, cài đặt, đánh giá kết quả giải pháp của nhóm (ghi rõ thông tin cá nhân, thông tin nhóm, đánh giá cá nhân và nhóm)
2. **Thiết kế dữ liệu mức quan niệm và logic** (ERD, lược đồ quan hệ, ràng buộc, dạng chuẩn, chuẩn hoá)
3. **Bảng thiết kế cơ sở dữ liệu mức vật lý** theo đề xuất của nhóm
4. **Đề xuất cải thiện hiệu quả truy vấn** dựa trên thiết kế đề xuất
5. **Source code project mô phỏng** chức năng (tìm kiếm, thêm/xóa/sửa, thống kê)
6. **Source script tạo CSDL, query, index, partition…**
7. **Hình ảnh chụp màn hình và giải thích kết quả** khi tạo/thực thi chỉ mục, so sánh có/không có giải pháp nâng cao hiệu suất
8. **Dữ liệu kiểm thử** (≥70,000 dòng/bảng cho một số bảng cần minh hoạ)

---

## 12. Kiểm tra tính nhất quán giữa các tài liệu

### 12.1. Thông tin nhất quán (không phát hiện mâu thuẫn lớn)

- Số lượng chi nhánh: 12 (DeCuong và ThietKeMucQuanNiem đều nêu)
- 3 hạng hội viên: Silver, Gold, Platinum (đồng nhất across 3 tài liệu)
- Quy tắc tích điểm: 1 điểm = 100.000 VNĐ (đồng nhất)
- 5 vấn đề hiệu năng được nêu rõ trong DeCuong và tham chiếu trong ThietKeMucQuanNiem (Quy trình 8, RB32)
- 38 ràng buộc RB01–RB38 được nêu đầy đủ trong cả ThietKeMucQuanNiem (trang 3–5) và ThietKeMucLogic (Phần III, trang 23–34) với nội dung tương đương
- 16 quan hệ, khóa chính/khóa ngoại, kiểu dữ liệu được thống nhất trong ThietKeMucLogic

### 12.2. Các điểm cần lưu ý (không phải mâu thuẫn, nhưng cần nắm rõ khi thiết kế vật lý)

| Vấn đề | Mô tả | Nguồn |
|--------|-------|-------|
| HOIVIEN giữ ở 2NF (chủ ý) | Thuộc tính HangTV được lưu dư thừa trong HOIVIEN thay vì chuẩn hóa triệt để, vì hạng được đọc thường xuyên trong nghiệp vụ thanh toán và check-in. Dữ liệu dư thừa được kiểm soát bởi RB03, RB04, RB06. | ThietKeMucLogic (trang 22, bảng tổng hợp) |
| ChiTieuNam → HangTV là phụ thuộc bắc cầu | Vi phạm 3NF/BCNF, nhưng nhóm quyết định giữ nguyên vì lý do hiệu năng. | ThietKeMucLogic (trang 15) |
| LICHHENPT không có thuộc tính MaHV trực tiếp | Hội viên của buổi tập được xác định qua MaDKG tham chiếu DANGKYGOI. | ThietKeMucLogic (trang 16) |
| CHINHANH ban đầu có thuộc tính đa trị TienIch | Đã được tách ra quan hệ CHINHANH_TIENICH để đạt 1NF. | ThietKeMucLogic (trang 18–19) |
| GOIPT là quan hệ chuyên biệt hóa của GOIDICHVU | Chỉ gói có LoaiGoi = PT 1-1 mới có dòng trong GOIPT (RB10). | ThietKeMucLogic (trang 19–20) |
| QUANLYCN là mối quan hệ 1-1 giữa NHANVIEN và CHINHANH | Mỗi nhân viên quản lý gắn với một chi nhánh, mỗi chi nhánh có một quản lý. | ThietKeMucLogic (trang 20–21) |
| CONGTAC sử dụng khóa ghép (MaNV, MaCN, NgayBD) | Giúp phân biệt các lần công tác khác nhau của cùng một nhân viên tại cùng một chi nhánh. | ThietKeMucLogic (trang 20–21) |

### 12.3. Điểm chưa xác định được (do không đọc được hình ảnh ERD)

Vì không đọc được `ERD_Trang_03.png`, các điểm sau chưa được xác định trực tiếp từ hình:
- Số thực thể chính trong sơ đồ ERD (dự kiến dựa trên văn bản: HOIVIEN, DANGKYGOI, CHECKIN, LICHHENPT, HOADON, CHITIETBANHANG, SANPHAM, TONKHO, CHINHANH, CHINHANH_TIENICH, GOIDICHVU, GOIPT, NHANVIEN, HLV, QUANLYCN, CONGTAC)
- Các mối quan hệ một-một, một-nhiều, nhiều-nhiều được minh họa trực tiếp trong hình
- Các cardinality và optionality của mối quan hệ

**Khuyến nghị:** Cần cung cấp nội dung văn bản hoặc mô tả chi tiết của hình ERD để đối chiếu hoàn toàn.

---

## 13. Vấn đề cần làm rõ trước khi bắt đầu thiết kế vật lý

1. **Hình ảnh ERD_Trang_03.png chưa đọc trực tiếp** — cần nội dung văn bản của sơ đồ để đối chiếu chính xác với 16 quan hệ trong ThietKeMucLogic.md. Phần đối chiếu hiện tại đã được xác nhận thủ công dựa trên văn bản Markdown.
2. **Tần suất giao dịch** — `ThietKeMucQuanNiem.md` (trang 15–22) đã cung cấp phạm vi tần suất ước tính cho từng chức năng (ví dụ: 10–50 lần/ngày, 100–500 lần/ngày). Nhóm cần chọn con số cụ thể trong mỗi phạm vi để thiết kế chỉ mục/partition phù hợp.
3. **Ngưỡng hạng hội viên (Silver/Gold/Platinum)** — RB06 nêu xét hạng theo tổng chi tiêu trong 12 tháng nhưng chưa nêu ngưỡng cụ thể của từng hạng trong tài liệu đã đọc.
4. **Thời lượng buổi PT** — RB28 nêu "mỗi buổi kéo dài theo thời lượng buổi PT do trung tâm quy định" nhưng tài liệu chưa nêu giá trị cụ thể của thời lượng này.
5. **Công cụ sinh dữ liệu kiểm thử** — đề cuan tham khảo https://www.guru99.com/test-data-generation-tools.html nhưng nhóm chưa chọn công cụ cụ thể.

---

## 14. Các khoảng trống thiết kế cần xem xét

Dưới đây là các khoảng trống giữa yêu cầu tài liệu mức quan niệm và tình trạng thiết kế mức logic. Đây **không phải là đề xuất thêm bảng vào thiết kế chính thức**, chỉ là vấn đề cần nhóm xem xét và thống nhất trước khi thiết kế vật lý.

### 14.1. Thiếu dữ liệu phòng/khu vực và sức chứa để tính tỷ lệ lấp đầy phòng tập

- **Yêu cầu từ tài liệu mức quan niệm:** Quy trình 10 (Thống kê và Báo cáo Quản trị) yêu cầu "tính tỷ lệ lấp đầy phòng tập dựa trên số lượt sử dụng và sức chứa của từng khu vực/phòng tập" (Trang PDF 14, mục Thống kê Check-in và công suất sử dụng).
- **Tình trạng trong thiết kế logic:** Không có bảng nào lưu thông tin phòng/khu tập và sức chứa. Bảng CHECKIN chỉ lưu lượt ra vào, không liên kết với phòng cụ thể.
- **Đề xuất hướng xử lý:** Thêm bảng PHONGTAP(MaPhong, MaCN, TenPhong, LoaiPhong, SucChua) và liên kết CHECKIN với MaPhong (tuỳ chọn).
- **Phân loại:** Phần mở rộng cần nhóm thống nhất. Không bắt buộc theo thiết kế logic hiện tại nhưng cần thiết để tính tỷ lệ lấp đầy theo yêu cầu báo cáo.

### 14.2. Thiếu bảng lịch sử biến động điểm Loyalty

- **Yêu cầu từ tài liệu mức quan niệm:** Quy trình 6 (Thanh toán Hóa đơn, Kích hoạt Gói dịch vụ và Tích điểm Loyalty) nêu "mọi biến động điểm phải có lịch sử" (Trang PDF 18, mục Tích lũy điểm thưởng). Quy trình 3 nêu "tra cứu ... thông tin hạng thành viên" và lịch sử sử dụng dịch vụ.
- **Tình trạng trong thiết kế logic:** Bảng HOIVIEN chỉ lưu DiemLoyalty (số dư hiện tại) và ChiTieuNam (tổng chi tiêu). Không có bảng lưu lịch sử tăng/giảm điểm.
- **Đề xuất hướng xử lý:** Thêm bảng LOYALTY_HISTORY(MaLichSu, MaHV, NgayThayDoi, SoDiem, LyDo, MaHD tham chiếu).
- **Phân loại:** Yêu cầu bắt buộc theo quy trình 6 ("mọi biến động điểm phải có lịch sử") nhưng chưa có trong thiết kế logic hiện tại.

### 14.3. Thiếu bảng lịch sử nhập kho, xuất kho, điều chuyển và kiểm kê

- **Yêu cầu từ tài liệu mức quan niệm:** Quy trình 9 (Quản lý Kho và Tồn kho Sản phẩm Bán lẻ) yêu cầu ghi nhận nhập kho, xuất kho, điều chuyển, kiểm kê với "người thực hiện và thời điểm" (Trang PDF 13–14).
- **Tình trạng trong thiết kế logic:** Bảng TONKHO chỉ lưu số lượng tồn hiện tại (SoLuongTon) và ngưỡng cảnh báo. Không có bảng lịch sử nhập/xuất/điều chuyển/kiểm kê.
- **Đề xuất hướng xử lý:** Thêm bảng LICHSU_KHO(MaLichSu, MaCN, MaSP, LoaiGiaoDich (Nhập/Xuất/Điều chuyển/Kiểm kê), SoLuong, NgayGiaoDich, NguoiThucHien, LyDo).
- **Phân loại:** Yêu cầu bắt buộc theo quy trình 9 nhưng chưa có trong thiết kế logic hiện tại.

### 14.4. Thiếu bảng lịch sử thay đổi lương nhân viên

- **Yêu cầu từ tài liệu mức quan niệm:** Quy trình 2 (Quản lý Nhân sự và Điều chuyển Công tác) nêu "hệ thống có thể lưu lịch sử thay đổi lương để phục vụ đối chiếu" (Trang PDF 7, mục Cập nhật thông tin lương).
- **Tình trạng trong thiết kế logic:** Bảng NHANVIEN chỉ lưu LuongCoBan (mức hiện tại). Không có bảng lịch sử thay đổi lương.
- **Đề xuất hướng xử lý:** Thêm bảng LUONG_HISTORY(MaLichSu, MaNV, LuongCu, LuongMoi, NgayApDung, LyDo).
- **Phân loại:** Phần mở rộng ("có thể lưu" trong tài liệu) cần nhóm thống nhất.

---

## 15. Các kiểm tra kỹ thuật khi triển khai SQL Server

### 15.1. Khóa ứng viên (MaHV, TGVao) của CHECKIN
- CHECKIN có hai khóa ứng viên: MaCheckIn (khóa chính, BIGINT tự tăng) và (MaHV, TGVao).
- Khi thiết kế Partition cho CHECKIN theo TGVao, cần lưu ý quy tắc của SQL Server: cột phân vùng (partitioning column) phải là một phần của mọi unique index trên bảng được phân vùng.
- Nghĩa là: nếu bảng CHECKIN được phân vùng theo TGVao, thì mọi unique index (bao gồm khóa chính nếu nó là unique index) phải chứa TGVao trong danh sách cột khóa.
- Ngoại lệ: nonunique index hoặc nonpartitioned index không bắt buộc phải chứa cột phân vùng.
- Điều này ảnh hưởng trực tiếp đến việc chọn thiết kế khóa chính và chỉ mục cho CHECKIN.

### 15.2. Khóa ứng viên MaCN của QUANLYCN để bảo đảm quan hệ 1-1
- QUANLYCN có khóa ứng viên MaNV và MaCN (cả hai đều unique).
- Điều này đảm bảo quan hệ một-một giữa nhân viên quản lý và chi nhánh: mỗi nhân viên chỉ quản lý một chi nhánh, mỗi chi nhánh chỉ có một quản lý.
- **Kiểm tra kỹ thuật:** Khi tạo CONSTRAINT UNIQUE trên MaCN trong QUANLYCN, SQL Server sẽ tự động bảo đảm ràng buộc 1-1 này. Cần kiểm tra khi insert/update để không vi phạm unique trên MaCN.

### 15.3. Kiểm tra nhất quán MaHV giữa DANGKYGOI và HOADON
- DANGKYGOI có MaHV (FK → HOIVIEN) và MaHD (FK → HOADON).
- HOADON cũng có MaHV (FK → HOIVIEN).
- **Rủi ro:** Có thể xảy ra trường hợp MaHV trong DANGKYGOI khác với MaHV trong HOADON được tham chiếu, dẫn đến dữ liệu không nhất quán (hội viên đăng ký gói không phải là chủ hóa đơn).

**Phân tích phương án kiểm tra:**

| Tiêu chí | CHECK CONSTRAINT | UNIQUE (MaHD, MaHV) trên HOADON + FK ghép | TRIGGER |
|----------|-----------------|-------------------------------------------|---------|
| Khả năng tham chiếu bảng khác | **Không được** – CHECK CONSTRAINT trong SQL Server không thể truy vấn bảng khác. | Có – qua FOREIGN KEY ghép (MaHD, MaHV) từ DANGKYGOI tham chiếu UNIQUE (MaHD, MaHV) trên HOADON. | Có – TRIGGER có thể truy vấn nhiều bảng. |
| Tính toàn vẹn tham chiếu | Không áp dụng được. | Đảm bảo MaHD + MaHV của DANGKYGOI luôn khớp với một dòng hợp lệ trong HOADON. | Đảm bảo được nhưng phụ thuộc vào việc viết TRIGGER chính xác. |
| Dư thừa khóa ngoại | Không liên quan. | Cần xem xét xem FK MaHD đơn lẻ hiện tại có cần giữ hay không. | Không liên quan. |
| Hiệu năng | N/A. | Tốt – được enforce bởi engine SQL Server. | Trung bình – có overhead do TRIGGER chạy trên mỗi insert/update. |
| Độ phức tạp triển khai | N/A. | Trung bình – cần tạo UNIQUE constraint trước, rồi tạo FK ghép. | Cao – cần viết và bảo trì TRIGGER. |

**Phương án đề xuất:**
Sử dụng **UNIQUE constraint trên cặp (MaHD, MaHV) của HOADON** cùng với **FOREIGN KEY ghép (MaHD, MaHV) từ DANGKYGOI tham chiếu HOADON**. Đây là phương án khai báo (declarative), được SQL Server enforce tự động, không cần viết TRIGGER.

**Đánh giá về khóa ngoại hiện tại:**
- Hiện tại DANGKYGOI có FK MaHD → HOADON (đơn cột).
- Nếu thay bằng FK ghép (MaHD, MaHV), thì FK MaHD đơn lẻ có thể bị dư thừa vì FK ghép đã bao gồm MaHD.
- Tuy nhiên, việc giữ hoặc loại bỏ FK MaHD đơn lẻ phụ thuộc vào việc nhóm muốn giữ tính riêng biệt của ràng buộc hay không. Nếu chọn FK ghép, khóa ngoại MaHD đơn lẻ có thể được loại bỏ để tránh dư thừa.
- Không được tự ý thay đổi khóa chính trong thiết kế logic; việc này chỉ là bổ sung ràng buộc tham chiếu trên cấp vật lý.

**So sánh với TRIGGER:**
- TRIGGER có thể thực hiện kiểm tra tương tự nhưng phải được viết thủ công và bảo trì.
- TRIGGER phù hợp nếu nhóm cần kiểm tra logic phức tạp hơn (ví dụ: kiểm tra trạng thái hóa đơn phải là "Đã thanh toán" trước khi cho phép đăng ký gói).
- Tuy nhiên, cho yêu cầu đơn giản là đảm bảo MaHV khớp giữa hai bảng, UNIQUE + FK ghép là phương án sạch hơn và ít lỗi hơn.

### 15.4. Partition bảng CHECKIN – phân tích kỹ thuật

#### 15.4.1. Phân biệt các khái niệm quan trọng

| Khái niệm | Ý nghĩa trong SQL Server |
|-----------|-------------------------|
| Bảng được partition (Partitioned Table) | Bảng dữ liệu được chia thành nhiều partition dựa trên cột phân vùng (trong trường hợp này là TGVao). Mỗi partition là một đơn vị lưu trữ riêng biệt. |
| Clustered Index được partition (Partitioned Clustered Index) | Chỉ mục grouped được chia theo cùng scheme phân vùng với bảng. Dữ liệu thực tế được lưu trữ theo partition. Nếu bảng không có clustered index, bảng được lưu dưới dạng heap và có thể được partition. |
| Unique Nonclustered Index không partition (Nonpartitioned Unique Nonclustered Index) | Chỉ mục unique nonclustered không được chia partition, nằm hoàn toàn ngoài scheme phân vùng. Có thể được tạo trên bảng partitioned. |
| Aligned Index | Chỉ mục có cùng cột phân vùng và cùng scheme/số partition với bảng. Hỗ trợ partition switching. |
| Nonaligned Index | Chỉ mục không chia partition theo cùng cách với bảng (khác cột phân vùng hoặc khác scheme partition). Không hỗ trợ partition switching. |

#### 15.4.2. Phương án A: Giữ Primary Key MaCheckIn đơn (đề xuất ưu tiên)

**Kiến trúc:**
- Primary Key: MaCheckIn (đơn), được triển khai dưới dạng **Unique Nonclustered Index không phân vùng (nonpartitioned)**.
- Clustered Index: **Non-unique, partitioned theo TGVao**, dùng để lưu trữ dữ liệu thực tế của bảng. Vì clustered index không phải unique, nó không bị ràng buộc bắt buộc phải chứa cột phân vùng (nhưng trong thực tế, clustered index trên bảng partitioned thường chứa cột phân vùng để tối ưu lưu trữ).
- Bảng CHECKIN được partitioned theo TGVao.

**Ưu điểm:**
- Không thay đổi khóa chính trong thiết kế logic. MaCheckIn vẫn là khóa chính đơn như đã thiết kế.
- Các bảng tham chiếu CHECKIN qua MaCheckIn (nếu có) không cần thay đổi cấu trúc khóa ngoại.
- Primary Key duy nhất được đảm bảo bằng Unique Nonclustered Index.
- Dữ liệu được lưu trữ vật lý theo TGVao nhờ clustered index partitioned, giúp truy vấn lọc theo thời gian hiệu quả.

**Nhược điểm:**
- Unique Nonclustered Index trên MaCheckIn là nonaligned (không chứa cột phân vùng TGVao), do đó **không hỗ trợ Partition Switching** trên bảng CHECKIN.
- Khi split/merge partition, chỉ mục nonaligned phải được rebuild lại, có thể gây tốn chi phí khi dữ liệu lớn.
- Truy vấn tìm kiếm theo MaCheckIn vẫn nhanh nhờ unique nonclustered index, nhưng chỉ mục này không được partition.

**Tác động của index không căn chỉnh đến Partition Switching:**
- Partition Switching yêu cầu tất cả các index (bao gồm clustered và nonclustered) phải là aligned (cùng cột phân vùng và cùng scheme với bảng).
- Vì Unique Nonclustered Index trên MaCheckIn là nonaligned (không chứa TGVao), nó không thể tham gia partition switching.
- Nếu nhóm muốn sử dụng partition switching để archive dữ liệu check-in cũ, phương án A không phù hợp trừ khi chấp nhận loại bỏ hoặc rebuild lại chỉ mục này trước khi switch.

**Độ phức tạp triển khai:** Trung bình.

#### 15.4.3. Phương án B: Primary Key ghép (MaCheckIn, TGVao)

**Kiến trúc:**
- Primary Key: (MaCheckIn, TGVao), được triển khai dưới dạng Clustered Index partitioned theo TGVao.
- Bảng CHECKIN được partitioned theo TGVao.
- Khóa chính ghép đảm bảo tính duy nhất của cả cặp (MaCheckIn, TGVao).

**Ưu điểm:**
- Khóa chính chứa TGVao (cột phân vùng), thoả mãn yêu cầu của SQL Server về unique index trên bảng partitioned.
- Có thể tạo clustered index partitioned trực tiếp trên khóa chính.
- Tất cả các index đều có thể là aligned, hỗ trợ partition switching đầy đủ.
- Dễ dàng archive dữ liệu check-in cũ thông qua partition switching.

**Nhược điểm:**
- Thay đổi cấu trúc khóa chính từ đơn thành ghép. Đây là thay đổi trên cấp thiết kế logic.
- Khóa ghép (MaCheckIn, TGVao) chỉ đảm bảo tính duy nhất của cặp, **không tự động đảm bảo MaCheckIn là duy nhất riêng lẻ**. Cần thêm Unique Constraint riêng trên MaCheckIn nếu muốn đảm bảo mã check-in không trùng lặp độc lập với thời gian.
- Tất cả các bảng tham chiếu đến CHECKIN (nếu có) cần lưu cả hai cột (MaCheckIn, TGVao) trong khóa ngoại, làm tăng độ phức tạp của schema và truy vấn join.
- Khóa chính lớn hơn, ảnh hưởng đến kích thước các chỉ mục nonclustered (vì chúng chứa giá trị khóa chính làm row locator).

**Ảnh hưởng đến khóa ngoại và truy vấn:**
- Nếu có bảng khác tham chiếu CHECKIN, khóa ngoại phải là ghép (MaCheckIn, TGVao), làm phức tạp thiết kế các bảng con.
- Truy vấn tìm kiếm theo MaCheckIn đơn lẻ vẫn hoạt động nhờ unique constraint riêng trên MaCheckIn, nhưng có thể kém hiệu quả hơn nếu chỉ mục không được thiết kế đúng.
- Truy vấn lọc theo TGVao (ví dụ: lấy dữ liệu check-in trong một khoảng thời gian) hiệu quả nhờ partitioned clustered index.

**Khả năng quản lý dữ liệu cũ:** Rất tốt – hỗ trợ partition switching đầy đủ.

**Độ phức tạp triển khai:** Cao – đòi hỏi thay đổi nhiều nơi trong thiết kế logic và code ứng dụng.

#### 15.4.4. Phương án C (đã gộp vào Phương án A)

Phương án C ban đầu đề xuất "Giữ khóa chính MaCheckIn bằng unique index không căn chỉnh" thực chất là tương đương với phần phân mục chỉ mục của Phương án A (Unique Nonclustered Index không phân vùng trên MaCheckIn). Do đó, hai phương án này được gộp thành một trong Phương án A để tránh trùng lặp kiến trúc.

#### 15.4.5. Xem xét yêu cầu thực tế của đồ án

- **Bắt buộc có Partition:** Cả hai phương án đều đáp ứng được yêu cầu partition bảng CHECKIN theo TGVao.
- **Có dữ liệu lớn để thử nghiệm:** CHECKIN có hơn 300.000 dòng/tháng, đủ lớn để kiểm chứng hiệu năng partitioned index.
- **Có so sánh hiệu năng:** Cả hai phương án đều cho phép so sánh truy vấn có/không chỉ mục partition.
- **Không có yêu cầu bắt buộc phải sử dụng Partition Switching:** Đề cương không bắt buộc phải dùng partition switching để archive dữ liệu. Do đó, giới hạn của Phương án A về partition switching không phải là rào cản bắt buộc.

#### 15.4.6. Khuyến nghị (chưa chốt thay mặt nhóm)

**Phương án A được đề xuất ưu tiên** vì:
- Giữ nguyên khóa chính MaCheckIn đơn như thiết kế logic, không cần thay đổi schema khóa chính.
- Không có yêu cầu bắt buộc về partition switching trong đề cương.
- Đáp ứng yêu cầu partition bảng CHECKIN và so sánh hiệu năng.
- Ít thay đổi thiết kế logic nhất, giảm rủi ro khi triển khai.

**Giới hạn của Phương án A:**
- Không hỗ trợ partition switching do Unique Nonclustered Index trên MaCheckIn là nonaligned.
- Nếu sau này nhóm quyết định sử dụng partition switching để archive dữ liệu cũ, sẽ cần chuyển sang Phương án B hoặc rebuild lại chỉ mục nonaligned trước khi switch.

**Nếu nhóm sau này cần partition switching**, có thể xem xét chuyển sang Phương án B, nhưng cần lưu ý rằng đây là thay đổi thiết kế logic (khóa chính thành ghép).

Cần nhóm thống nhất phương án trước khi viết script thiết kế vật lý.

---

## 16. Những điểm đã xác minh

| Mục | Nội dung đã xác minh | Nguồn |
|-----|---------------------|-------|
| 3 file Markdown | Đã đọc toàn bộ nội dung (DeCuong: 177 dòng, MucQuanNiem: 1345 dòng, MucLogic: 1716 dòng) | 3 file Markdown trong docs/ |
| 10 quy trình nghiệp vụ | Đã liệt kê đầy đủ với tác nhân thực hiện | ThietKeMucQuanNiem.md (trang 6–14) |
| 16 quan hệ thiết kế logic | Đã liệt kê đầy đủ với khóa chính, khóa ngoại, kiểu dữ liệu | ThietKeMucLogic.md (trang 5–13) |
| 38 ràng buộc RB01–RB38 | Đã liệt kê đầy đủ với bối cảnh và nội dung | ThietKeMucQuanNiem.md (trang 3–5), ThietKeMucLogic.md (trang 23–34) |
| 5 vấn đề hiệu năng | Đã liệt kê đầy đủ với nhiệm vụ và mục tiêu | DeCuong_DoAn.md (trang 2–3) |
| 4 thành viên và phân công | Đã liệt kê MSSV, nội dung phụ trách, ràng buộc | ThietKeMucLogic.md (trang 4) |
| Tần suất chức năng | Đã tóm tắt từ bảng phân tích tần suất (trang 15–22) | ThietKeMucQuanNiem.md |
| ERD 15 thực thể vs 16 quan hệ | Đã xác nhận sự khác biệt do tách thuộc tính đa trị TienIch | Đối chiếu thủ công văn bản Markdown |
| Hình ảnh ERD_Trang_03.png | **Không đọc trực tiếp được** (hạn chế nhập liệu ảnh) | — |

---

## 17. Những vấn đề còn thiếu

| STT | Vấn đề | Mô tả ngắn | Mức độ ưu tiên |
|-----|--------|------------|----------------|
| 1 | Nội dung hình ảnh ERD_Trang_03.png | Chưa đọc trực tiếp được; đối chiếu dựa trên văn bản Markdown | Cao (cần đối chiếu chính xác) |
| 2 | Dữ liệu phòng/khu tập và sức chứa | Chưa có bảng trong thiết kế logic; cần cho báo cáo tỷ lệ lấp đầy | Cao (theo yêu cầu báo cáo) |
| 3 | Bảng lịch sử biến động điểm Loyalty | Chưa có trong thiết kế logic; yêu cầu từ quy trình 6 | Cao (bắt buộc theo quy trình) |
| 4 | Bảng lịch sử kho (nhập/xuất/điều chuyển/kiểm kê) | Chưa có trong thiết kế logic; yêu cầu từ quy trình 9 | Cao (bắt buộc theo quy trình) |
| 5 | Bảng lịch sử thay đổi lương nhân viên | Chưa có trong thiết kế logic; phần mở rộng theo quy trình 2 | Trung bình |
| 6 | Ngưỡng hạng Silver/Gold/Platinum cụ thể | Chưa nêu trong tài liệu | Trung bình |
| 7 | Thời lượng buổi PT cụ thể | Chưa nêu trong tài liệu | Trung bình |
| 8 | Kiểm tra nhất quán DANGKYGOI vs HOADON | Chưa có ràng buộc đảm bảo MaHV của DANGKYGOI khớp với MaHV của HOADON tham chiếu; cần UNIQUE (MaHD, MaHV) trên HOADON + FK ghép | Cao (cần thiết kế kỹ thuật) |
| 9 | Công cụ sinh dữ liệu kiểm thử | Chưa chọn công cụ cụ thể | Thấp |

---

## 18. Những quyết định cần nhóm thống nhất trước khi thiết kế vật lý

1. **Phương án phân vùng CHECKIN:** Chọn phương án A (giữ MaCheckIn khóa chính đơn + Unique Nonclustered Index nonpartitioned + Clustered Index partitioned theo TGVao) hay B (khóa chính ghép MaCheckIn + TGVao)?
2. **Thêm bảng PHONGTAP:** Có thêm bảng phòng tập và sức chứa để tính tỷ lệ lấp đầy phòng tập không?
3. **Thêm bảng LOYALTY_HISTORY:** Có thêm bảng lịch sử biến động điểm Loyalty không (bắt buộc theo quy trình 6)?
4. **Thêm bảng LICHSU_KHO:** Có thêm bảng lịch sử nhập/xuất/điều chuyển/kiểm kê kho không (bắt buộc theo quy trình 9)?
5. **Thêm bảng LUONG_HISTORY:** Có thêm bảng lịch sử thay đổi lương nhân viên không (phần mở rộng)?
6. **Ngưỡng hạng hội viên:** Xác định số tiền chi tiêu tối thiểu cho Silver, Gold, Platinum.
7. **Thời lượng buổi PT:** Xác định thời lượng tiêu chuẩn của một buổi PT để tính chồng lấn lịch (RB28).
8. **Kiểm tra nhất quán DANGKYGOI vs HOADON:** Có dùng UNIQUE (MaHD, MaHV) trên HOADON + FK ghép từ DANGKYGOI không, hay dùng TRIGGER?
9. **Công cụ sinh dữ liệu:** Chọn công cụ phát sinh dữ liệu kiểm thử (tham khảo danh sách trong đề cương).
10. **Công cụ quản lý tiến độ:** Chọn công cụ quản lý phân công và theo dõi tiến độ nhóm (yêu cầu của đề cương).

---

Kết thúc báo cáo phân tích. Vui lòng kiểm tra và phản hồi trước khi chuyển sang giai đoạn thiết kế vật lý.

---

## 19. Nội dung đã sửa trong lần cập nhật này

| Mục | Nội dung trước | Nội dung sau |
|-----|---------------|--------------|
| 15.1 | SQL Server yêu cầu cột phân vùng phải là một phần của khóa chính. | Sửa chi tiết hơn: mọi unique index trên bảng partitioned phải chứa cột phân vùng trong danh sách cột khóa (bao gồm khóa chính nếu là unique index). |
| 15.3 | Đề xuất CHECK CONSTRAINT hoặc TRIGGER để kiểm tra MaHV DANGKYGOI = MaHV HOADON. | Sửa thành phân tích chi tiết: CHECK CONSTRAINT không thể truy vấn bảng khác; đề xuất UNIQUE (MaHD, MaHV) trên HOADON + FK ghép (MaHD, MaHV) từ DANGKYGOI; so sánh với TRIGGER. |
| 15.4 | Phân tích ba phương án phân vùng CHECKIN (A, B, C riêng biệt). | Sửa thành phân tích hai phương án (A, B) sau khi gộp C vào A. Phân biệt rõ: bảng partitioned, clustered index partitioned, unique nonclustered index nonpartitioned, aligned và nonaligned index. Phương án A giữ MaCheckIn là PK đơn, dùng clustered index non-unique partitioned theo TGVao, giữ PK bằng unique nonclustered index nonpartitioned. Phương án B dùng PK ghép (MaCheckIn, TGVao). Giải thích rõ tác động của index nonaligned đến partition switching. Xem xét yêu cầu thực tế: bắt buộc partition, dữ liệu lớn, so sánh hiệu năng, không bắt buộc partition switching. Đề xuất ưu tiên Phương án A. |
| 17 | Danh sách 8 vấn đề còn thiếu. | Thêm vấn đề số 8: Kiểm tra nhất quán DANGKYGOI vs HOADON; dịch công cụ sinh dữ liệu xuống số 9. |
| 18 | Danh sách 10 quyết định cần nhóm thống nhất. | Cập nhật mục 1 về phương án phân vùng CHECKIN (A, B, C mới); cập nhật mục 8, 9, 10 theo số thứ tự mới trong mục 17. |


