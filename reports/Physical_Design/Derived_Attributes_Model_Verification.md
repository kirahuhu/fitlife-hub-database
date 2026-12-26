# Thuộc tính dẫn xuất, từ điển dữ liệu và kiểm chứng mô hình — FitLife Hub

Tài liệu gồm ba phần:

- **A.** Thiết kế biểu diễn dữ liệu dẫn xuất: Chương 7, *Design representation for derived data*.
- **B.** Từ điển thực thể và mối kết hợp theo dạng câu: Chương 2.
- **C.** Kiểm chứng mô hình dữ liệu (*Data model verification*, 6 bước): Chương 4, bước 3.

Nguồn:

- ERD: `docs/ERD_Trang_03.png`.
- Quy tắc nghiệp vụ RB01–RB38: `docs/ThietKeMucQuanNiem.md`.
- Mã nguồn: `sql/`.
- Kết quả kiểm thử: `tests/`, `reports/Final_Report/Bugfix_Report.md`.

---

## A. Thuộc tính dẫn xuất

### A.1. Danh sách dữ liệu dẫn xuất (câu hỏi 1: *List of derived data?*)

ERD đánh dấu 4 thuộc tính dẫn xuất bằng ngoặc vuông:

- `HoiVien.[HangTV]`, `HoiVien.[DiemLoyalty]`, `HoiVien.[ChiTieuNam]`;
- `HoaDon.[TongTien]`.

Khi thiết kế vật lý, nhóm có thêm một số giá trị được tính từ dữ liệu khác và lưu lại. Chúng
được liệt kê để đầy đủ:

| # | Dữ liệu | Có trong ERD | Tính từ |
|---|---|---|---|
| DX1 | `HOADON.TongTien` | Có `[TongTien]` | Các dòng CHITIETBANHANG và GiamGia |
| DX2 | `HOIVIEN.DiemLoyalty` | Có `[DiemLoyalty]` | TongTien của các hóa đơn đã thanh toán |
| DX3 | `HOIVIEN.ChiTieuNam` | Có `[ChiTieuNam]` | Tổng TongTien hóa đơn đã thanh toán trong 12 tháng gần nhất |
| DX4 | `HOIVIEN.HangTV` | Có `[HangTV]` | ChiTieuNam và bảng ngưỡng `HangTV_Threshold` |
| DX5 | `DANGKYGOI.NgayHetHan` | Không (thuộc tính thường) | NgayBD + GOIDICHVU.ThoiHan |
| DX6 | `DANGKYGOI.SoBuoiConLai` | Không (thuộc tính thường) | GOIPT.SoBuoiPT − số buổi LICHHENPT 'Đã hoàn thành' |
| DX7 | `HOADON.DaTruKho` | Không (chỉ có ở mức vật lý) | Hóa đơn đã trừ kho hay chưa |
| DX8 | `TONKHO.DaCanhBaoTonThap` | Không (chỉ có ở mức vật lý) | SoLuongTon ≤ NguongTonToiThieu |
| DX9 | Indexed view `vw_DoanhThu_CN_Ngay` | Không | SUM(TongTien), COUNT theo (chi nhánh, ngày) của HOADON đã thanh toán |
| DX10 | Bảng `TONGHOP_CHECKIN_GIO` | Không | COUNT lượt vào, COUNT DISTINCT hội viên theo (ngày, chi nhánh, giờ) của CHECKIN |

### A.2. Cách tính (câu hỏi 2: *How to calculate derived data?*)

| # | Công thức | Nơi tính | RB |
|---|---|---|---|
| DX1 | `TongTien = SUM(SoLuong × DonGia) − GiamGia`; đơn giá lấy tại thời điểm bán; `GiamGia ≤ tổng` (lỗi 51012) | `sp_LapHoaDon` | RB20, RB21, RB22 |
| DX2 | `DiemLoyalty += FLOOR(TongTien / 100.000)`, cộng **một lần** khi hóa đơn chuyển sang 'Đã thanh toán' | `sp_ThanhToanHoaDon` | RB05 |
| DX3 | Khi thanh toán: `ChiTieuNam += TongTien` nếu `NgayLap ≥ hôm nay − 12 tháng`. Hằng ngày: tính lại `SUM(TongTien)` của hóa đơn đã thanh toán có `NgayLap ≥ ngày xét − 12 tháng` | `sp_ThanhToanHoaDon`, `sp_XetHangTheoKy` | RB04, RB06 |
| DX4 | Silver: ChiTieuNam < 5.000.000; Gold: 5.000.000 – 19.999.999; Platinum: ≥ 20.000.000 (`fn_GetHangTVByChiTieu`) | `sp_ThanhToanHoaDon`, `sp_XetHangTheoKy` | RB03, RB06 |
| DX5 | `NgayBD` = hôm nay, hoặc `NgayHetHan` của gói cùng loại còn hạn + 1 ngày; `NgayHetHan = NgayBD + ThoiHan (ngày)` | `sp_ThanhToanHoaDon` | RB23, RB24 |
| DX6 | Khởi tạo = `GOIPT.SoBuoiPT` khi kích hoạt; giảm 1 khi xác nhận hoàn thành buổi. Hủy lịch **không** hoàn lại vì chưa trừ lúc đặt | `sp_ThanhToanHoaDon`, `sp_XacNhanHoanTap` | RB23, RB26, RB30 |
| DX7 | `0` khi lập; `1` trong cùng transaction trừ kho của thanh toán | `sp_ThanhToanHoaDon` | RB15 |
| DX8 | `1` khi tồn ≤ ngưỡng và cờ đang `0`; về `0` khi tồn lại > ngưỡng | `trg_TONKHO_CanhBaoTonThap` | RB16 |
| DX9 | SQL Server tự bảo trì trong cùng transaction với lệnh ghi HOADON | (DBMS) | RB04, Q10 |
| DX10 | `sp_TongHop_CheckIn` tổng hợp từng ngày đã kết thúc (job ban đêm) | Job hằng ngày | RB35, Q10 |

### A.3. Các phương án (câu hỏi 3: *Which approaches may be applied?*)

Theo bảng ưu/nhược điểm của Chương 7 (Coronel & Morris, 2015):

| | Lưu giá trị dẫn xuất | Không lưu, tính khi truy vấn |
|---|---|---|
| Ưu | Tiết kiệm CPU; truy xuất nhanh; giá trị có sẵn; giữ được lịch sử | Tiết kiệm dung lượng; luôn cho giá trị hiện hành |
| Nhược | Phải bảo đảm giá trị luôn đúng khi dữ liệu nguồn thay đổi | Tốn CPU; truy xuất chậm hơn; truy vấn phức tạp |

Có ba cách hiện thực việc lưu:

| Cách | Khi nào giá trị được cập nhật |
|---|---|
| (a) Stored procedure | Cập nhật trong cùng transaction với thao tác nguồn |
| (b) Trigger | Cập nhật khi bảng nguồn thay đổi, mọi đường ghi đều đi qua |
| (c) Indexed view hoặc bảng tổng hợp chạy theo lịch | DBMS bảo trì (view), hoặc tính lại định kỳ (bảng tổng hợp) |

### A.4. Lựa chọn và lý do (câu hỏi 4: *Reasons for your choice*)

| # | Lựa chọn | Lý do |
|---|---|---|
| DX1 TongTien | **Lưu**, tính trong SP | RB20 yêu cầu hóa đơn đã thanh toán giữ nguyên giá trị khi giá gói/sản phẩm thay đổi → phải lưu. Chi tiết không đổi sau thanh toán nên không có nguy cơ lệch |
| DX2 DiemLoyalty | **Lưu**, cập nhật trong SP thanh toán | Tra cứu điểm 20–100 lần/ngày; tính lại từ mọi hóa đơn là quét HOADON. Cộng trong cùng transaction có `UPDLOCK` trên HOADON → không cộng hai lần (RB05; kiểm chứng ở CC02) |
| DX3 ChiTieuNam | **Lưu**, SP cộng dồn + job tính lại hằng ngày | RB06: "cập nhật tổng chi tiêu từ giao dịch hợp lệ mà **không quét lại toàn bộ hóa đơn** mỗi lần thanh toán" → cộng dồn lúc thanh toán. Cửa sổ 12 tháng trượt khiến hóa đơn cũ phải được trừ ra theo thời gian → job 02:00 tính lại (`sp_XetHangTheoKy`) |
| DX4 HangTV | **Lưu** | Phụ thuộc DX3. Xét ngay khi thanh toán (quyết định D1b của nhóm), job hằng ngày xét lại khi cửa sổ trượt. Ngưỡng để trong bảng `HangTV_Threshold`, đổi ngưỡng không cần sửa code |
| DX5 NgayHetHan | **Lưu** | Check-in đọc giá trị này ~10.000 lần/ngày, yêu cầu < 50 ms (RB32). Ngày bắt đầu nối tiếp gói trước (RB24) không tính lại được từ một dòng → phải lưu |
| DX6 SoBuoiConLai | **Lưu**, cập nhật trong SP | Đặt lịch kiểm tra "còn buổi" (RB26). RB30 "chỉ trừ một lần cho mỗi buổi hoàn thành": SP chỉ trừ khi lịch chuyển từ 'Đã đặt' sang 'Đã hoàn thành' |
| DX7 DaTruKho | **Lưu** (cờ) | Bảo đảm "chỉ trừ kho một lần" (RB15) kể cả khi thanh toán bị gọi lại |
| DX8 DaCanhBaoTonThap | **Lưu**, **trigger** | RB16 "tránh gửi lặp cảnh báo". Kho bị cập nhật từ nhiều nơi (thanh toán, nhập kho, điều chỉnh) → trigger bắt được mọi đường ghi |
| DX9 Doanh thu | **Indexed view** | Báo cáo đọc 4 trang thay vì 125 (có chỉ mục) hoặc 3.157 (không chỉ mục) — xem `Transaction_Analysis.md` §4.3. Ghi HOADON chỉ ~31 lần/giờ nên chi phí bảo trì view nhỏ |
| DX10 Check-in theo giờ | **Bảng tổng hợp + job**, không dùng indexed view | CHECKIN ghi ~1.333 lần/giờ cao điểm. Indexed view sẽ khiến mọi lượt quẹt cùng cập nhật một dòng (chi nhánh, giờ) → tranh chấp khóa đúng thao tác cần < 50 ms. Indexed view trên bảng phân vùng cũng chặn `TRUNCATE/SWITCH` partition |

Rủi ro của việc lưu ("phải bảo đảm giá trị luôn đúng") được kiểm soát như sau:

- **Chỉ ghi qua SP.** Role `r_WebApp` của ứng dụng web không có quyền INSERT/UPDATE/DELETE
  trực tiếp lên bảng (`sql/08_Security/01_Roles_Permissions.sql`).
- **Kiểm thử:**
  - `Test_sp_ThanhToanHoaDon.sql`, `Test_RB06_XetHang.sql` (11 case);
  - `Test_sp_XacNhanHoanTap.sql`;
  - `Test_trg_TONKHO_CanhBaoTonThap.sql`;
  - `Test_BaoCao_TongHop.sql` (so view với SUM trên HOADON).
- **Đồng thời:** CC02 (thanh toán trùng) và CC03 (bán vượt tồn) đều PASS với 20 phiên.

---

## B. Từ điển dữ liệu dạng câu

### B.1. Thực thể

| Thực thể | Định nghĩa |
|---|---|
| HoiVien | Một **hội viên** là một khách hàng đã đăng ký thẻ tại FitLife Hub, được xác định bởi mã hội viên (MaHV). Hội viên có họ tên, số điện thoại, CCCD, mã thẻ (không trùng nhau), hạng thành viên, điểm Loyalty và chi tiêu 12 tháng. |
| ChiNhanh | Một **chi nhánh** là một cơ sở phòng tập trong chuỗi 12 chi nhánh, được xác định bởi mã chi nhánh (MaCN). Chi nhánh có giờ mở/đóng cửa và tập tiện ích {TienIch} (Gym, Yoga, GroupX, PT, Spa/Sauna…). |
| CheckIn | Một **lượt check-in** là một lần hội viên vào cửa một chi nhánh, được xác định bởi mã check-in (MaCheckIn). Lượt check-in ghi thời gian vào, thời gian ra (có thể chưa có) và cửa kiểm soát. |
| GoiDichVu | Một **gói dịch vụ** là một sản phẩm thời hạn được bán cho hội viên, được xác định bởi mã gói (MaGoi). Gói có loại, thời hạn (ngày) và giá. |
| GoiPT | Một **gói PT** là một gói dịch vụ loại PT 1-1, có thêm số buổi tập với huấn luyện viên (lớp con của GoiDichVu). |
| DangKyGoi | Một **đăng ký gói** là một lần hội viên sở hữu một gói dịch vụ sau khi thanh toán, được xác định bởi mã đăng ký (MaDKG). Đăng ký gói có ngày bắt đầu, ngày hết hạn, số buổi PT còn lại và giá bán. |
| HoaDon | Một **hóa đơn** là một giao dịch mua gói và/hoặc sản phẩm của hội viên tại một chi nhánh do một nhân viên lập, được xác định bởi mã hóa đơn (MaHD). |
| ChiTietBanHang | Một **chi tiết bán hàng** là một dòng của hóa đơn, ghi số lượng và đơn giá tại thời điểm bán của một sản phẩm hoặc một gói. |
| SanPham | Một **sản phẩm** là một mặt hàng bán lẻ (nước uống, thực phẩm bổ sung, phụ kiện), được xác định bởi mã sản phẩm (MaSP). |
| TonKho | **Tồn kho** là số lượng của một sản phẩm tại một chi nhánh, được xác định bởi cặp (MaCN, MaSP). |
| LichHenPT | Một **lịch hẹn PT** là một buổi tập hội viên đặt với huấn luyện viên, được xác định bởi mã lịch hẹn (MaLH). Lịch hẹn có thời gian, trạng thái (Đã đặt, Đã hoàn thành, Hủy) và điểm đánh giá. |
| NhanVien | Một **nhân viên** là một người làm việc cho FitLife Hub, được xác định bởi mã nhân viên (MaNV). Nhân viên có chức vụ và lương cơ bản. |
| HLV | Một **huấn luyện viên (PT)** là một nhân viên có chuyên môn và tỷ lệ hoa hồng (lớp con của NhanVien). |
| QuanLyCN | Một **quản lý chi nhánh** là một nhân viên phụ trách một chi nhánh (lớp con của NhanVien). |
| CongTac | Một **công tác** là một khoảng thời gian một nhân viên làm việc tại một chi nhánh, được xác định bởi (MaNV, MaCN, NgayBD). Công tác có ngày kết thúc và loại phân công (Chính hoặc Kiêm nhiệm). |

### B.2. Mối kết hợp

| Mối kết hợp | Định nghĩa | Bản số |
|---|---|---|
| của (HoiVien – CheckIn) | Mỗi lượt check-in là **của** đúng một hội viên; một hội viên có thể có nhiều lượt check-in. | 1 – 0..n |
| tại (CheckIn – ChiNhanh) | Mỗi lượt check-in diễn ra **tại** đúng một chi nhánh. | n – 1 |
| TonKho (ChiNhanh – SanPham) | Một chi nhánh **tồn** nhiều sản phẩm; một sản phẩm có tồn tại nhiều chi nhánh. | n – n (thuộc tính SoLuongTon) |
| mua (HoiVien – HoaDon) | Mỗi hóa đơn do đúng một hội viên **mua**. | 1 – 0..n |
| lập tại (ChiNhanh – HoaDon) | Mỗi hóa đơn được **lập tại** đúng một chi nhánh. | 1 – 0..n |
| lập (NhanVien – HoaDon) | Mỗi hóa đơn do đúng một nhân viên **lập**. | 1 – 0..n |
| gồm (HoaDon – ChiTietBanHang) | Mỗi hóa đơn **gồm** một hoặc nhiều dòng chi tiết. | 1 – 1..n |
| bán (SanPham – ChiTietBanHang) | Mỗi dòng chi tiết sản phẩm **bán** đúng một sản phẩm. | 1 – 0..n |
| gồm gói (HoaDon – DangKyGoi) | Mỗi đăng ký gói sinh ra từ đúng một hóa đơn; một hóa đơn **gồm** 0..n gói. | 1 – 0..n |
| thuộc (DangKyGoi – GoiDichVu) | Mỗi đăng ký gói **thuộc** đúng một gói dịch vụ. | n – 1 |
| sử dụng (DangKyGoi – LichHenPT) | Mỗi lịch hẹn PT **sử dụng** đúng một đăng ký gói PT. | 1 – 0..n |
| tại (LichHenPT – ChiNhanh) | Mỗi lịch hẹn diễn ra **tại** đúng một chi nhánh. | n – 1 |
| dạy (HLV – LichHenPT) | Mỗi lịch hẹn do đúng một huấn luyện viên **dạy**. | 1 – 0..n |
| công tác (NhanVien – CongTac – ChiNhanh) | Một nhân viên **công tác** tại nhiều chi nhánh theo thời gian; một chi nhánh có nhiều nhân viên. | n – n theo thời gian |
| quản lý (QuanLyCN – ChiNhanh) | Mỗi chi nhánh do đúng một quản lý chi nhánh **quản lý**. | 1 – 1 |
| Chuyên biệt hóa NhanVien {HLV, QuanLyCN} | Rời nhau (d); một nhân viên có thể không thuộc lớp con nào (lễ tân, bán hàng). | — |
| Chuyên biệt hóa GoiDichVu {GoiPT} | GoiPT là tập con của GoiDichVu có LoaiGoi = 'PT 1-1' (RB10). | — |

---

## C. Kiểm chứng mô hình dữ liệu (Chương 4, bước 3)

Mục tiêu (Chương 4): kiểm tra mô hình khái niệm có hỗ trợ được các quy trình của hệ thống
không, bằng bốn phép thử:

1. khung nhìn dữ liệu của người dùng cuối;
2. các giao tác cần có (select, insert, delete, update);
3. quyền truy cập và bảo mật;
4. yêu cầu và ràng buộc nghiệp vụ.

### C.1. Bước 3.1 – Thực thể trung tâm

Thực thể trung tâm là thực thể tham gia nhiều mối kết hợp nhất. Đếm trên ERD:

| Thực thể | Số mối kết hợp | Các mối kết hợp |
|---|---|---|
| **ChiNhanh** | **6** | CheckIn (tại), TonKho, HoaDon (lập tại), LichHenPT (tại), CongTac, QuanLyCN (quản lý) |
| HoaDon | 5 | HoiVien (mua), ChiNhanh (lập tại), NhanVien (lập), ChiTietBanHang (gồm), DangKyGoi (gồm gói) |
| DangKyGoi | 3 | HoaDon, GoiDichVu, LichHenPT |
| LichHenPT | 3 | DangKyGoi, ChiNhanh, HLV |
| HoiVien | 2 | CheckIn (của), HoaDon (mua) |

**ChiNhanh** là thực thể trung tâm. Điều này khớp với đề tài: chuỗi 12 chi nhánh, mọi giao
dịch (check-in, bán hàng, tồn kho, lịch PT, nhân sự) đều gắn với một chi nhánh, và ràng buộc
RB32 kiểm tra quyền theo chi nhánh.

### C.2. Bước 3.2 – Phân hệ (module)

| Phân hệ | Thực thể | Quy trình |
|---|---|---|
| M1. Chi nhánh & nhân sự | ChiNhanh, NhanVien, HLV, QuanLyCN, CongTac | Q1, Q2 |
| M2. Hội viên & ra vào | HoiVien, CheckIn | Q3, Q8 |
| M3. Bán hàng & gói | GoiDichVu, GoiPT, SanPham, HoaDon, ChiTietBanHang, DangKyGoi | Q4, Q5, Q6 |
| M4. Kho | TonKho (SanPham, ChiNhanh) | Q9 |
| M5. Huấn luyện PT | LichHenPT (DangKyGoi, HLV, ChiNhanh, CongTac) | Q7 |
| M6. Báo cáo | đọc M2–M5; `vw_DoanhThu_CN_Ngay`, `TONGHOP_CHECKIN_GIO` | Q10 |

Liên kết giữa các phân hệ (coupling) chỉ qua khóa ngoại tới thực thể trung tâm ChiNhanh và
qua DangKyGoi (M3 → M2 cho RB32, M3 → M5 cho RB26).

### C.3. Bước 3.3 – Yêu cầu giao tác

| Loại | Giao tác | Phân hệ | Tần suất | CRUD |
|---|---|---|---|---|
| Nội bộ (nhân viên) | Lập hóa đơn `sp_LapHoaDon` | M3 | 50–300/ngày | I HOADON, CHITIETBANHANG |
| Nội bộ | Thanh toán `sp_ThanhToanHoaDon` | M3, M4, M2 | 100–500/ngày | U HOADON, TONKHO, HOIVIEN; I DANGKYGOI |
| Nội bộ | Thêm/sửa/ngưng hội viên `sp_ThemHoiVien`, `sp_CapNhatHoiVien`, `sp_NgungHoiVien` | M2 | 10–50/ngày | I U HOIVIEN |
| Nội bộ | Điều chuyển `sp_DieuChuyenNV` | M1 | thấp | I U CONGTAC, U QUANLYCN |
| Nội bộ | Xác nhận buổi PT `sp_XacNhanHoanTap` | M5 | theo số buổi | U LICHHENPT, DANGKYGOI |
| Nội bộ | Báo cáo `sp_BaoCao_DoanhThu`, `sp_BaoCao_CheckInKhungGio` | M6 | 5–30/ngày | R |
| Bên ngoài (hội viên, thiết bị) | Quẹt thẻ `sp_CheckIn`, `sp_CheckOut` | M2 | ~10.000/ngày | R DANGKYGOI; I U CHECKIN |
| Bên ngoài | Đặt / hủy lịch PT `sp_DatLichPT`, `sp_HuyLichPT` | M5 | 10–80/ngày | I U LICHHENPT |
| Theo lịch | Job 02:00: `sp_TongHop_CheckIn`, `sp_XetHangTheoKy` | M6, M2 | 1/ngày | I TONGHOP_CHECKIN_GIO; U HOIVIEN |

### C.4. Bước 3.4 – Kiểm chứng bằng 4 phép thử

| Phép thử | Cách kiểm | Kết quả |
|---|---|---|
| 1. Khung nhìn người dùng | View `vw_HoVien_GoiHieuLich`, `vw_HoaDon_ThanhToan`, `vw_Checkin_Stats`, `vw_LichSuCongTac`, `vw_DoanhThu_CN_Ngay`; 10 kịch bản `sql/06_Query_Scenarios/Scenario_01..10` | 10/10 kịch bản chạy đúng |
| 2. Giao tác | 12 file `tests/Functional/*` (mỗi SP có case dương và âm); đồng thời `tests/Concurrency/Auto` CC01–CC04; tải 10.000 check-in | Tất cả PASS; CC01–CC04 PASS với 20 phiên; 10.000/10.000 lượt, 0 deadlock |
| 3. Quyền truy cập | 5 role (`r_LeTan`, `r_HLV`, `r_QuanLyCN`, `r_BanGiamDoc`, `r_WebApp`); `tests/Security/Test_Roles_Permissions.sql` | 21/21 case đúng (cho phép / từ chối) |
| 4. Ràng buộc nghiệp vụ | `tests/Constraints/*` (CHECK, UNIQUE, FK, trigger); mã lỗi riêng 51xxx–68xxx cho từng SP | 22/22 case ràng buộc + test trigger RB10, RB16 PASS |

### C.5. Bước 3.5 – Thay đổi đã thực hiện sau kiểm chứng

Các phép thử ở C.4 phát hiện những chỗ mã nguồn chưa khớp quy tắc nghiệp vụ. Nhóm **sửa mã
cho khớp RB**, không sửa RB.

| Đợt | Phát hiện | Thay đổi | RB |
|---|---|---|---|
| PR #1 | Hạn gói tính theo tháng thay vì ngày | `DATEADD(DAY, ThoiHan, …)` | RB23 |
| PR #1 | Gói mới không nối tiếp gói cùng loại còn hạn | Ngày bắt đầu = hết hạn cũ + 1 | RB24 |
| PR #1 | Kiểm tra quyền check-in không xét chi nhánh | Thêm tham số `@MaCN`, đối chiếu CHINHANH_TIENICH | RB32 |
| PR #1 | Trigger trừ kho làm trừ 2 lần | Trigger chỉ còn vai trò chặn | RB15 |
| PR #2 | Quẹt thẻ đồng thời tạo 2–9 lượt check-in mở | `sp_getapplock` theo hội viên (54003) | RB33 |
| PR #2 | Thanh toán đồng thời có thể trùng hoặc bán vượt tồn | `UPDLOCK` HOADON và TONKHO | RB14, RB18 |
| PR #8 | Trigger RB10 dùng trùng mã lỗi với `sp_HuyLichPT`; chưa chặn khai báo số buổi cho gói không phải PT | Mã riêng 65001–65004; thêm `trg_GOIPT_ChiGoiPT` | RB10 |
| PR #8 | Điều chuyển chỉ kiểm tra một phần chồng lấn phân công Chính | Kiểm tra chồng lấn đầy đủ (64008) | RB38 |
| PR #9 | Chưa có quy tắc xét hạng | Ngưỡng nhóm chốt (quyết định D1), cửa sổ 12 tháng, job hằng ngày | RB06 |
| PR #9 | Kiêm nhiệm đóng nhầm phân công Chính | Kiêm nhiệm chỉ thêm dòng CONGTAC (quyết định D2) | RB37, RB38 |
| PR #9 | PK CHECKIN không aligned, không TRUNCATE được partition | PK `(MaCheckIn, TGVao)` trên partition scheme (quyết định D3) | RB35 (giữ log, dọn theo partition) |

Chi tiết từng lỗi: `reports/Final_Report/Bugfix_Report.md`.

### C.6. Bước 3.6 – Lặp lại

Sau mỗi đợt thay đổi, nhóm triển khai lại cơ sở dữ liệu từ đầu (`deploy_on.sql`) và chạy lại
toàn bộ:

- 16 file test;
- 10 kịch bản;
- 4 kịch bản đồng thời;
- load test;
- benchmark, nếu thay đổi chạm tới chỉ mục hoặc partition.

Lần lặp cuối (23/12/2026, sau khi gộp PR #9): mọi phép thử đều đạt.

Các điểm còn chờ nhóm quyết, chưa đưa vào mô hình:

- **D4–D7**: các câu hỏi nghiệp vụ còn mở của nhóm.
- **Hội viên "Ngưng hoạt động"** còn gói hiệu lực có được check-in không? RB32 không nhắc tới
  trạng thái hội viên; hiện tại vẫn cho vào.
- **Một nhân viên có 2 dòng Kiêm nhiệm đang mở tại cùng một chi nhánh**: hiện chưa chặn.
- **Tỷ lệ lấp đầy (Q10)**: dùng thuộc tính `CHINHANH.SucChua` (thêm ngày 26/12/2026).
  Tỷ lệ = lượt vào trong giờ / sức chứa × 100, tính khi đọc `sp_BaoCao_CheckInKhungGio`, không lưu sẵn.
