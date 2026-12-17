# ThietKeMucLogic

> Bản chuyển đổi từ `ThietKeMucLogic.pdf` sang Markdown.
> Số trang PDF gốc: 34.
> Nội dung văn bản được giữ theo từng trang; các ngắt trang được đánh dấu để tiện đối chiếu.

## Trang PDF 1

```text
     VIETNAM NATIONAL UNIVERSITY, HO CHI MINH CITY
                     UNIVERSITY OF SCIENCE
            FACULTY OF INFORMATION TECHNOLOGY




                      ĐỒ ÁN THỰC HÀNH
ĐỀ TÀI: HỆ THỐNG QUẢN TRỊ CHUỖI PHÒNG TẬP FITLIFE HUB
            GIAI ĐOẠN 2: THIẾT KẾ MỨC LUẬN LÝ

           Course: Cơ sở dữ liệu nâng cao, 24C02 – Nhóm 02


 Thành viên:                           Giáo viên hướng dẫn:
 24127064 - Lương Minh Khôi            TS. Vũ Thị Mỹ Hằng
 24127116 - Phạm Lâm Quyền             ThS. Tiết Gia Hồng
 24127339 - Trần Nhật Đăng
 24127354 - Phan Ngọc Duy



                        TP. Hồ Chí Minh – 2026
```

## Trang PDF 2

```text
                                                                MỤC LỤC
BẢNG PHÂN CÔNG VÀ ĐÁNH GIÁ MỨC ĐỘ ĐÓNG GÓP........................................................4
I. LƯỢC ĐỒ QUAN HỆ...................................................................................................................... 5
    1. Lược đồ và mô tả thuộc tính........................................................................................................ 5
       HOIVIEN.................................................................................................................................... 5
       DANGKYGOI............................................................................................................................ 6
       CHECKIN................................................................................................................................... 6
       LICHHENPT.............................................................................................................................. 7
       HOADON...................................................................................................................................7
       CHITIETBANHANG................................................................................................................. 8
       SANPHAM................................................................................................................................. 9
       TONKHO....................................................................................................................................9
       CHINHANH.............................................................................................................................10
       CHINHANH_TIENICH........................................................................................................... 10
       GOIDICHVU............................................................................................................................ 11
       GOIPT....................................................................................................................................... 11
       NHANVIEN..............................................................................................................................11
       HLV.......................................................................................................................................... 12
       QUANLYCN............................................................................................................................ 12
       CONGTAC...............................................................................................................................13
    2. Ý nghĩa tổ chức lược đồ.............................................................................................................13
II. KHÓA, PHỤ THUỘC HÀM VÀ DẠNG CHUẨN......................................................................14
    1. Nguyên tắc phân tích.................................................................................................................14
    2. Phân tích từng quan hệ...............................................................................................................14
       HOIVIEN.................................................................................................................................. 14
       DANGKYGOI..........................................................................................................................15
       CHECKIN................................................................................................................................. 16
       LICHHENPT............................................................................................................................ 16
       HOADON.................................................................................................................................16
       CHITIETBANHANG............................................................................................................... 17
       SANPHAM............................................................................................................................... 17
       TONKHO..................................................................................................................................18
       CHINHANH.............................................................................................................................18
       CHINHANH_TIENICH........................................................................................................... 19
       GOIDICHVU............................................................................................................................ 19
       GOIPT....................................................................................................................................... 19
       NHANVIEN..............................................................................................................................20
       HLV.......................................................................................................................................... 20
       QUANLYCN............................................................................................................................ 20
       CONGTAC...............................................................................................................................21
    3. Bảng tổng hợp kết quả chuẩn hóa..............................................................................................21
III. RÀNG BUỘC TOÀN VẸN......................................................................................................... 23
       RB01 – Tính duy nhất hội viên và thông tin bắt buộc..............................................................23
       RB02 – Định danh số điện thoại, CCCD và mã thẻ..................................................................23
       RB03 – Miền hạng hội viên......................................................................................................23
       RB04 – Nhất quán dữ liệu tổng hợp và giao dịch gốc..............................................................24
       RB05 – Quy đổi và chống cộng điểm trùng..............................................................................24
       RB06 – Cập nhật tổng chi tiêu và xét hạng theo kỳ 12 tháng...................................................24
       RB07 – Thông tin và giờ hoạt động chi nhánh.........................................................................25
       RB08 – Gắn dịch vụ với đúng chi nhánh.................................................................................. 25
       RB09 – Danh mục gói dịch vụ..................................................................................................25

                                                                          2
```

## Trang PDF 3

```text
RB10 – Gói PT 1-1................................................................................................................... 26
RB11 – Danh mục sản phẩm.....................................................................................................26
RB12 – Ngừng kinh doanh thay vì xóa.....................................................................................26
RB13 – Tồn kho không âm....................................................................................................... 26
RB14 – Kiểm tra tồn khả dụng................................................................................................. 27
RB15 – Trừ kho đúng một lần.................................................................................................. 27
RB16 – Ngưỡng tồn và cảnh báo.............................................................................................. 27
RB17 – Khóa và tham chiếu hóa đơn....................................................................................... 28
RB18 – Hình thức thanh toán hợp lệ.........................................................................................28
RB19 – Vòng đời trạng thái hóa đơn........................................................................................28
RB20 – Bảo toàn hóa đơn đã thanh toán và giá lịch sử............................................................29
RB21 – Tổng tiền và giảm giá..................................................................................................29
RB22 – Dòng chi tiết bán hàng................................................................................................. 29
RB23 – Kích hoạt gói dịch vụ...................................................................................................30
RB24 – Nối tiếp gói cùng loại còn hạn..................................................................................... 30
RB25 – Miền trạng thái lịch hẹn............................................................................................... 30
RB26 – Điều kiện đặt lịch PT...................................................................................................31
RB27 – Chi nhánh công tác PT tại thời điểm tập..................................................................... 31
RB28 – Ngăn trùng lịch PT.......................................................................................................31
RB29 – Thay đổi và hủy lịch....................................................................................................32
RB30 – Hoàn thành và trừ buổi đúng một lần.......................................................................... 32
RB31 – Đánh giá buổi PT......................................................................................................... 32
RB32 – Điều kiện Check-in...................................................................................................... 32
RB33 – Ghi nhận Check-in hợp lệ............................................................................................ 33
RB34 – Thời gian ra Check-out................................................................................................ 33
RB35 – Bất biến dữ liệu log gốc...............................................................................................33
RB36 – Thông tin nhân viên bắt buộc và hợp lệ.......................................................................34
RB37 – Hợp lệ điều chuyển công tác........................................................................................34
RB38 – Không chồng lấn phân công chính..............................................................................34




                                                              3
```

## Trang PDF 4

```text
BẢNG PHÂN CÔNG VÀ ĐÁNH GIÁ MỨC ĐỘ ĐÓNG GÓP
Nhóm chia 16 quan hệ theo bốn mảng nghiệp vụ; mỗi thành viên phụ trách lược đồ, phân tích dạng
chuẩn, mô tả thuộc tính và các ràng buộc toàn vẹn thuộc mảng của mình. Sau khi tổng hợp, cả nhóm
cùng rà soát và thống nhất kiểu dữ liệu, ký hiệu bảng tầm ảnh hưởng trong toàn báo cáo.
                                                                                           Mức độ
      Thành viên         MSSV                       Nội dung phụ trách                      hoàn
                                                                                           thành
                                   HOIVIEN, DANGKYGOI, CHECKIN,
                                   LICHHENPT: lược đồ, khóa, phụ thuộc hàm, dạng
Lương Minh Khôi         24127064                                                           100%
                                   chuẩn, mô tả thuộc tính. Ràng buộc RB01 – RB06,
                                   RB23 – RB24, RB32 – RB35.
                                   HOADON, CHITIETBANHANG, SANPHAM,
Phạm Lâm Quyền                     TONKHO: lược đồ, khóa, phụ thuộc hàm, dạng
                        24127116                                                           100%
(nhóm trưởng)                      chuẩn, mô tả thuộc tính. Ràng buộc RB11, RB13 –
                                   RB22. Phân công, tổng hợp báo cáo.
                                   CHINHANH, CHINHANH_TIENICH,
                                   GOIDICHVU, GOIPT: lược đồ, khóa, phụ thuộc
Trần Nhật Đăng          24127339                                                           100%
                                   hàm, dạng chuẩn, mô tả thuộc tính; tách thuộc tính đa
                                   trị TienIch. Ràng buộc RB07 – RB10, RB12.
                                   NHANVIEN, HLV, QUANLYCN, CONGTAC: lược
Phan Ngọc Duy           24127354   đồ, khóa, phụ thuộc hàm, dạng chuẩn, mô tả thuộc        100%
                                   tính. Ràng buộc RB25 – RB31, RB36 – RB38.




                                                4
```

## Trang PDF 5

```text
I. LƯỢC ĐỒ QUAN HỆ
1. Lược đồ và mô tả thuộc tính
Mỗi quan hệ được trình bày gồm lược đồ, khóa chính, khóa ứng viên, khóa ngoại và bảng mô tả thuộc
tính. Khóa chính được gạch chân, khóa ngoại ghi (FK). Kiểu dữ liệu theo SQL Server và thống nhất
cho toàn bộ lược đồ: mã hội viên, mã gói, mã sản phẩm, mã hóa đơn, mã nhân viên, mã đăng ký và mã
lịch hẹn dùng CHAR(10); mã chi nhánh dùng CHAR(5); MaCheckIn và MaCTBH là BIGINT tự
tăng; số tiền dùng DECIMAL không phần lẻ (VNĐ). Một thuộc tính khóa ngoại luôn có cùng kiểu với
khóa chính mà nó tham chiếu.

HOIVIEN
  Lược đồ/thuộc tính                                         Giá trị
                       HOIVIEN(MaHV, HoTen, SoDT, Email, CCCD, GioiTinh, NgaySinh,
Quan hệ
                       NgayDangKy, TrangThai, MaThe, HangTV, DiemLoyalty, ChiTieuNam)
Khóa chính             MaHV
Khóa ứng viên          MaHV; SoDT; CCCD; MaThe
Khóa ngoại             Không


Mô tả thuộc tính của HOIVIEN
   Thuộc tính                 Ý nghĩa           Kiểu dữ liệu / miền giá trị           Ràng buộc
MaHV              Mã hội viên                  CHAR(10)                       Khóa chính, NOT NULL
HoTen             Họ tên hội viên              NVARCHAR(100)                  NOT NULL
                                               VARCHAR(10), gồm 10 chữ
SoDT              Số điện thoại                                               NOT NULL, UNIQUE
                                               số
Email             Email liên hệ                VARCHAR(100), có ký tự @ Cho phép NULL
CCCD              Số căn cước công dân         CHAR(12), gồm 12 chữ số        NOT NULL, UNIQUE
                                               NVARCHAR(5) ∈ {Nam,            Cho phép NULL, CHECK
GioiTinh          Giới tính
                                               Nữ, Khác}                      miền
                                                                              Cho phép NULL; NgaySinh
NgaySinh          Ngày sinh                    DATE
                                                                              < NgayDangKy
                                                                              NOT NULL, mặc định ngày
NgayDangKy        Ngày đăng ký hồ sơ           DATE
                                                                              hiện tại
                                               NVARCHAR(20) ∈ {Đang
TrangThai         Trạng thái hồ sơ                                         NOT NULL, CHECK miền
                                               hoạt động, Ngưng hoạt động}
                  Mã thẻ thành viên dùng khi
MaThe                                        VARCHAR(20)                      NOT NULL, UNIQUE
                  check-in
                                               VARCHAR(10) ∈ {Silver,         NOT NULL, CHECK miền
HangTV            Hạng thành viên hiện hành
                                               Gold, Platinum}                (RB03); cập nhật theo RB06
                                                                              NOT NULL, mặc định 0
DiemLoyalty       Số dư điểm tích lũy          INT ≥ 0
                                                                              (RB04, RB05)
                  Tổng chi tiêu trong kỳ xét                                  NOT NULL, mặc định 0
ChiTieuNam                                     DECIMAL(15,0) (VNĐ) ≥ 0
                  hạng 12 tháng                                               (RB04, RB06)




                                                   5
```

## Trang PDF 6

```text
DANGKYGOI
 Lược đồ/thuộc tính                                         Giá trị
                      DANGKYGOI(MaDKG, MaHV(FK), MaGoi(FK), MaHD(FK), NgayBD,
Quan hệ
                      NgayHetHan, SoBuoiConLai, GiaBan, TrangThai)
Khóa chính            MaDKG
Khóa ứng viên         MaDKG
Khóa ngoại            MaHV → HOIVIEN; MaGoi → GOIDICHVU; MaHD → HOADON


Mô tả thuộc tính của DANGKYGOI
   Thuộc tính             Ý nghĩa              Kiểu dữ liệu / miền giá trị            Ràng buộc
MaDKG            Mã đăng ký gói               CHAR(10)                       Khóa chính, NOT NULL
                                                                             NOT NULL, FK →
MaHV             Hội viên đăng ký             CHAR(10)
                                                                             HOIVIEN
                                                                             NOT NULL, FK →
MaGoi            Gói dịch vụ được mua         CHAR(10)
                                                                             GOIDICHVU
                                                                             NOT NULL, FK →
MaHD             Hóa đơn thanh toán gói       CHAR(10)
                                                                             HOADON
NgayBD           Ngày bắt đầu hiệu lực        DATE                           NOT NULL
                                                                             NOT NULL; NgayHetHan >
NgayHetHan       Ngày hết hạn                 DATE
                                                                             NgayBD (RB23)
                                                                             Chỉ có giá trị với gói PT 1-1;
SoBuoiConLai     Số buổi PT còn lại           INT ≥ 0
                                                                             gói khác để NULL
                 Giá bán tại thời điểm đăng
GiaBan                                        DECIMAL(12,0) (VNĐ) ≥ 0        NOT NULL
                 ký
                                              NVARCHAR(20) ∈ {Chưa
TrangThai        Trạng thái sử dụng gói       kích hoạt, Đang hoạt động,     NOT NULL, CHECK miền
                                              Hết hạn}


CHECKIN
 Lược đồ/thuộc tính                                         Giá trị
Quan hệ               CHECKIN(MaCheckIn, MaHV(FK), MaCN(FK), TGVao, TGRa, CuaKiemSoat)
Khóa chính            MaCheckIn
Khóa ứng viên         MaCheckIn; (MaHV, TGVao)
Khóa ngoại            MaHV → HOIVIEN; MaCN → CHINHANH


Mô tả thuộc tính của CHECKIN
   Thuộc tính             Ý nghĩa              Kiểu dữ liệu / miền giá trị            Ràng buộc
MaCheckIn        Mã lượt check-in             BIGINT, tự tăng                Khóa chính, NOT NULL
                                                                             NOT NULL, FK →
MaHV             Hội viên ra/vào              CHAR(10)
                                                                             HOIVIEN
                 Chi nhánh phát sinh lượt                                    NOT NULL, FK →
MaCN                                          CHAR(5)
                 vào                                                         CHINHANH

                                                  6
```

## Trang PDF 7

```text
   Thuộc tính             Ý nghĩa              Kiểu dữ liệu / miền giá trị           Ràng buộc
                                                                             NOT NULL; UNIQUE
TGVao            Thời điểm vào                DATETIME2
                                                                             (MaHV, TGVao)
                                                                             NULL khi chưa check-out;
TGRa             Thời điểm ra                 DATETIME2
                                                                             TGRa ≥ TGVao (RB34)
                 Cửa kiểm soát ghi nhận
CuaKiemSoat                                   VARCHAR(10)                    NOT NULL
                 lượt vào


LICHHENPT
 Lược đồ/thuộc tính                                         Giá trị
                      LICHHENPT(MaLH, MaDKG(FK), MaPT(FK), MaCN(FK), NgayGioTap,
Quan hệ
                      TrangThai, DiemDanhGia)
Khóa chính            MaLH
Khóa ứng viên         MaLH
Khóa ngoại            MaDKG → DANGKYGOI; MaPT → HLV(MaNV); MaCN → CHINHANH


Mô tả thuộc tính của LICHHENPT
   Thuộc tính             Ý nghĩa              Kiểu dữ liệu / miền giá trị           Ràng buộc
MaLH             Mã lịch hẹn                  CHAR(10)                       Khóa chính, NOT NULL
                 Đăng ký gói PT dùng cho                                     NOT NULL, FK →
MaDKG                                         CHAR(10)
                 buổi tập                                                    DANGKYGOI
                                                                             NOT NULL, FK →
MaPT             Huấn luyện viên phụ trách    CHAR(10)
                                                                             HLV(MaNV)
                                                                             NOT NULL, FK →
MaCN             Chi nhánh diễn ra buổi tập   CHAR(5)
                                                                             CHINHANH
NgayGioTap       Ngày giờ bắt đầu buổi tập    DATETIME2                      NOT NULL
                                              NVARCHAR(20) ∈ {Đã đặt, NOT NULL, mặc định Đã
TrangThai        Trạng thái lịch hẹn
                                              Đã hoàn thành, Hủy}     đặt (RB25)
                 Điểm hội viên đánh giá                                      NULL cho đến khi buổi tập
DiemDanhGia                                   TINYINT, từ 1 đến 5
                 buổi tập                                                    hoàn thành (RB31)


HOADON
 Lược đồ/thuộc tính                                         Giá trị
                      HOADON(MaHD, MaHV(FK), MaNV(FK), MaCN(FK), NgayLap, GiamGia,
Quan hệ
                      HinhThucTT, TongTien, TrangThai, DaTruKho)
Khóa chính            MaHD
Khóa ứng viên         MaHD
Khóa ngoại            MaHV → HOIVIEN; MaNV → NHANVIEN; MaCN → CHINHANH




                                                  7
```

## Trang PDF 8

```text
Mô tả thuộc tính của HOADON
   Thuộc tính               Ý nghĩa            Kiểu dữ liệu / miền giá trị           Ràng buộc
MaHD             Mã hóa đơn                   CHAR(10)                       Khóa chính, NOT NULL
                                                                             NOT NULL, FK →
MaHV             Hội viên mua hàng            CHAR(10)
                                                                             HOIVIEN
                                                                             NOT NULL, FK →
MaNV             Nhân viên lập hóa đơn        CHAR(10)
                                                                             NHANVIEN
                 Chi nhánh phát sinh giao                                    NOT NULL, FK →
MaCN                                          CHAR(5)
                 dịch                                                        CHINHANH
NgayLap          Thời điểm lập hóa đơn        DATETIME2                      NOT NULL
                                                                             NOT NULL, mặc định 0
GiamGia          Số tiền được giảm            DECIMAL(12,0) (VNĐ) ≥ 0
                                                                             (RB21)
                                                                             NULL khi chưa thanh toán;
                                              NVARCHAR(20) ∈ {Tiền
HinhThucTT       Hình thức thanh toán                                        bắt buộc khi Đã thanh toán
                                              mặt, VNPay, Thẻ}
                                                                             (RB18)
                 Số tiền phải trả sau giảm
TongTien                                      DECIMAL(15,0) (VNĐ) ≥ 0        NOT NULL (RB21)
                 giá
                                              NVARCHAR(20) ∈ {Chờ
                                                                            NOT NULL, mặc định Chờ
TrangThai        Trạng thái hóa đơn           thanh toán, Đã thanh toán, Đã
                                                                            thanh toán (RB19)
                                              hủy}
                 Đánh dấu hóa đơn đã trừ                                     NOT NULL, mặc định 0
DaTruKho                                      BIT ∈ {0, 1}
                 tồn kho                                                     (RB15)


CHITIETBANHANG
 Lược đồ/thuộc tính                                          Giá trị
                      CHITIETBANHANG(MaCTBH, MaHD(FK), MaSP(FK), MaGoi(FK),
Quan hệ
                      SoLuong, DonGia)
Khóa chính            MaCTBH
Khóa ứng viên         MaCTBH
Khóa ngoại            MaHD → HOADON; MaSP → SANPHAM; MaGoi → GOIDICHVU


Mô tả thuộc tính của CHITIETBANHANG
   Thuộc tính               Ý nghĩa            Kiểu dữ liệu / miền giá trị           Ràng buộc
MaCTBH           Mã dòng chi tiết bán hàng    BIGINT, tự tăng                Khóa chính, NOT NULL
                                                                             NOT NULL, FK →
MaHD             Hóa đơn chứa dòng chi tiết   CHAR(10)
                                                                             HOADON
                                                                             NULL nếu dòng là gói dịch
MaSP             Sản phẩm bán lẻ              CHAR(10)
                                                                             vụ; FK → SANPHAM
                                                                             NULL nếu dòng là sản phẩm;
MaGoi            Gói dịch vụ được bán         CHAR(10)
                                                                             FK → GOIDICHVU
SoLuong          Số lượng                     INT > 0                        NOT NULL (RB22)
DonGia           Đơn giá tại thời điểm bán    DECIMAL(12,0) (VNĐ) ≥ 0        NOT NULL (RB20, RB22)


                                                  8
```

## Trang PDF 9

```text
Ghi chú: Mỗi dòng có đúng một trong hai thuộc tính MaSP, MaGoi khác NULL (ràng buộc XOR,
RB22).


SANPHAM
 Lược đồ/thuộc tính                                       Giá trị
Quan hệ               SANPHAM(MaSP, TenSP, LoaiSP, GiaBan, TrangThaiKD)
Khóa chính            MaSP
Khóa ứng viên         MaSP
Khóa ngoại            Không


Mô tả thuộc tính của SANPHAM
   Thuộc tính             Ý nghĩa           Kiểu dữ liệu / miền giá trị          Ràng buộc
MaSP             Mã sản phẩm               CHAR(10)                       Khóa chính, NOT NULL
TenSP            Tên sản phẩm              NVARCHAR(100)                  NOT NULL
LoaiSP           Loại sản phẩm             NVARCHAR(50)                   NOT NULL
GiaBan           Giá bán hiện hành         DECIMAL(12,0) (VNĐ) ≥ 0        NOT NULL (RB11)
                                           NVARCHAR(20) ∈ {Đang
                                                                          NOT NULL, mặc định Đang
TrangThaiKD      Trạng thái kinh doanh     kinh doanh, Ngừng kinh
                                                                          kinh doanh (RB12)
                                           doanh}


TONKHO
 Lược đồ/thuộc tính                                       Giá trị
                      TONKHO(MaCN(FK), MaSP(FK), SoLuongTon, NguongTonToiThieu,
Quan hệ
                      DaCanhBaoTonThap)
Khóa chính            (MaCN, MaSP)
Khóa ứng viên         (MaCN, MaSP)
Khóa ngoại            MaCN → CHINHANH; MaSP → SANPHAM


Mô tả thuộc tính của TONKHO
   Thuộc tính             Ý nghĩa           Kiểu dữ liệu / miền giá trị          Ràng buộc
                                                                          Thuộc khóa chính, FK →
MaCN             Chi nhánh giữ hàng        CHAR(5)
                                                                          CHINHANH
                                                                          Thuộc khóa chính, FK →
MaSP             Sản phẩm tồn kho          CHAR(10)
                                                                          SANPHAM
SoLuongTon       Số lượng tồn hiện tại     INT ≥ 0                        NOT NULL (RB13)
NguongTonToiTh   Ngưỡng tồn tối thiểu để
                                           INT ≥ 0                        NOT NULL (RB16)
ieu              cảnh báo
DaCanhBaoTonT    Đã gửi cảnh báo cho lần                                  NOT NULL, mặc định 0
                                           BIT ∈ {0, 1}
hap              tồn thấp hiện tại                                        (RB16)




                                               9
```

## Trang PDF 10

```text
CHINHANH
 Lược đồ/thuộc tính                                      Giá trị
Quan hệ               CHINHANH(MaCN, TenCN, DiaChi, SoDT, GioMo, GioDong, TrangThai)
Khóa chính            MaCN
Khóa ứng viên         MaCN
Khóa ngoại            Không


Mô tả thuộc tính của CHINHANH
   Thuộc tính             Ý nghĩa           Kiểu dữ liệu / miền giá trị          Ràng buộc
MaCN             Mã chi nhánh              CHAR(5)                        Khóa chính, NOT NULL
TenCN            Tên chi nhánh             NVARCHAR(100)                  NOT NULL
DiaChi           Địa chỉ chi nhánh         NVARCHAR(200)                  NOT NULL
                                           VARCHAR(10), gồm 10 chữ
SoDT             Số điện thoại chi nhánh                                  NOT NULL
                                           số
GioMo            Giờ mở cửa                TIME                           NOT NULL
                                                                          NOT NULL; GioDong >
GioDong          Giờ đóng cửa              TIME
                                                                          GioMo (RB07)
                                           NVARCHAR(20) ∈ {Đang
TrangThai        Trạng thái hoạt động      hoạt động, Tạm ngưng,          NOT NULL, CHECK miền
                                           Ngừng hoạt động}


CHINHANH_TIENICH
 Lược đồ/thuộc tính                                      Giá trị
Quan hệ               CHINHANH_TIENICH(MaCN(FK), TienIch, TrangThai)
Khóa chính            (MaCN, TienIch)
Khóa ứng viên         (MaCN, TienIch)
Khóa ngoại            MaCN → CHINHANH


Mô tả thuộc tính của CHINHANH_TIENICH
   Thuộc tính             Ý nghĩa           Kiểu dữ liệu / miền giá trị          Ràng buộc
                 Chi nhánh cung cấp tiện                                  Thuộc khóa chính, FK →
MaCN                                       CHAR(5)
                 ích                                                      CHINHANH
                                           NVARCHAR(30) ∈ {Gym,
                                                                          Thuộc khóa chính, CHECK
TienIch          Tên tiện ích/dịch vụ      Yoga, GroupX, PT, Spa,
                                                                          miền
                                           Sauna, Cửa hàng bán lẻ}
                                           NVARCHAR(20) ∈ {Đang
TrangThai        Trạng thái cung cấp                                      NOT NULL (RB08)
                                           cung cấp, Ngừng cung cấp}




                                              10
```

## Trang PDF 11

```text
GOIDICHVU
 Lược đồ/thuộc tính                                      Giá trị
Quan hệ               GOIDICHVU(MaGoi, TenGoi, LoaiGoi, ThoiHan, GiaTien, TrangThaiKD)
Khóa chính            MaGoi
Khóa ứng viên         MaGoi
Khóa ngoại            Không


Mô tả thuộc tính của GOIDICHVU
   Thuộc tính               Ý nghĩa         Kiểu dữ liệu / miền giá trị           Ràng buộc
MaGoi            Mã gói dịch vụ            CHAR(10)                       Khóa chính, NOT NULL
TenGoi           Tên gói                   NVARCHAR(100)                  NOT NULL
                                           NVARCHAR(20) ∈ {Gym,
                                                                          NOT NULL, CHECK miền
LoaiGoi          Loại gói                  Yoga, GroupX, PT 1-1,
                                                                          (RB09)
                                           Spa/Sauna}
ThoiHan          Thời hạn sử dụng (ngày)   INT > 0                        NOT NULL (RB09)
GiaTien          Giá niêm yết hiện hành    DECIMAL(12,0) (VNĐ) ≥ 0        NOT NULL (RB09)
                                           NVARCHAR(20) ∈ {Đang
                                                                          NOT NULL, mặc định Đang
TrangThaiKD      Trạng thái kinh doanh     kinh doanh, Ngừng kinh
                                                                          kinh doanh (RB12)
                                           doanh}


GOIPT
 Lược đồ/thuộc tính                                      Giá trị
Quan hệ               GOIPT(MaGoi(FK), SoBuoiPT)
Khóa chính            MaGoi
Khóa ứng viên         MaGoi
Khóa ngoại            MaGoi → GOIDICHVU


Mô tả thuộc tính của GOIPT
   Thuộc tính               Ý nghĩa         Kiểu dữ liệu / miền giá trị           Ràng buộc
                                                                          Khóa chính, FK →
MaGoi            Mã gói PT 1-1             CHAR(10)                       GOIDICHVU; gói tham
                                                                          chiếu có LoaiGoi = PT 1-1
SoBuoiPT         Số buổi PT của gói        INT > 0                        NOT NULL (RB10)


NHANVIEN
 Lược đồ/thuộc tính                                      Giá trị
Quan hệ               NHANVIEN(MaNV, HoTen, SoDT, ChucVu, LuongCoBan)
Khóa chính            MaNV
Khóa ứng viên         MaNV; SoDT
Khóa ngoại            Không

                                              11
```

## Trang PDF 12

```text
Mô tả thuộc tính của NHANVIEN
   Thuộc tính              Ý nghĩa           Kiểu dữ liệu / miền giá trị          Ràng buộc
MaNV             Mã nhân viên               CHAR(10)                       Khóa chính, NOT NULL
HoTen            Họ tên nhân viên           NVARCHAR(100)                  NOT NULL
                                            VARCHAR(10), gồm 10 chữ
SoDT             Số điện thoại                                             NOT NULL, UNIQUE
                                            số
                                            NVARCHAR(30), thuộc
ChucVu           Chức vụ                    danh mục chức vụ của hệ        NOT NULL (RB36)
                                            thống
LuongCoBan       Lương cơ bản               DECIMAL(12,0) (VNĐ) ≥ 0        NOT NULL (RB36)


HLV
 Lược đồ/thuộc tính                                       Giá trị
Quan hệ               HLV(MaNV(FK), ChuyenMon, TyLeHoaHong)
Khóa chính            MaNV
Khóa ứng viên         MaNV
Khóa ngoại            MaNV → NHANVIEN


Mô tả thuộc tính của HLV
   Thuộc tính              Ý nghĩa           Kiểu dữ liệu / miền giá trị          Ràng buộc
                 Mã nhân viên là huấn                                      Khóa chính, FK →
MaNV                                        CHAR(10)
                 luyện viên                                                NHANVIEN
ChuyenMon        Chuyên môn huấn luyện      NVARCHAR(100)                  NOT NULL
TyLeHoaHong      Tỷ lệ hoa hồng (%)         DECIMAL(5,2), từ 0 đến 100 NOT NULL


QUANLYCN
 Lược đồ/thuộc tính                                       Giá trị
Quan hệ               QUANLYCN(MaNV(FK), MaCN(FK))
Khóa chính            MaNV
Khóa ứng viên         MaNV; MaCN
Khóa ngoại            MaNV → NHANVIEN; MaCN → CHINHANH


Mô tả thuộc tính của QUANLYCN
   Thuộc tính              Ý nghĩa           Kiểu dữ liệu / miền giá trị          Ràng buộc
                                                                           Khóa chính, FK →
MaNV             Mã nhân viên quản lý       CHAR(10)
                                                                           NHANVIEN
                 Chi nhánh được giao quản                                  NOT NULL, UNIQUE, FK
MaCN                                        CHAR(5)
                 lý                                                        → CHINHANH



                                               12
```

## Trang PDF 13

```text
CONGTAC
  Lược đồ/thuộc tính                                       Giá trị
Quan hệ                 CONGTAC(MaNV(FK), MaCN(FK), NgayBD, NgayKT, LoaiPhanCong)
Khóa chính              (MaNV, MaCN, NgayBD)
Khóa ứng viên           (MaNV, MaCN, NgayBD)
Khóa ngoại              MaNV → NHANVIEN; MaCN → CHINHANH


Mô tả thuộc tính của CONGTAC
    Thuộc tính              Ý nghĩa           Kiểu dữ liệu / miền giá trị           Ràng buộc
                                                                            Thuộc khóa chính, FK →
MaNV               Nhân viên được phân công   CHAR(10)
                                                                            NHANVIEN
                                                                            Thuộc khóa chính, FK →
MaCN               Chi nhánh công tác         CHAR(5)
                                                                            CHINHANH
NgayBD             Ngày bắt đầu công tác      DATE                          Thuộc khóa chính
                                                                            NULL khi đang công tác;
NgayKT             Ngày kết thúc công tác     DATE
                                                                            NgayKT ≥ NgayBD (RB37)
                                              NVARCHAR(20) ∈ {Chính,        NOT NULL, CHECK miền
LoaiPhanCong       Loại phân công
                                              Kiêm nhiệm}                   (RB38)



2. Ý nghĩa tổ chức lược đồ
  – Nhóm hội viên gồm HOIVIEN, DANGKYGOI, CHECKIN và LICHHENPT; HOIVIEN là
    điểm tham chiếu chung cho gói đã mua, lượt ra/vào và lịch hẹn.
  – Nhóm bán hàng gồm HOADON, CHITIETBANHANG, SANPHAM và TONKHO; HOADON
    là hóa đơn chính, CHITIETBANHANG tách danh sách gói/sản phẩm khỏi hóa đơn.
  – Nhóm chi nhánh gồm CHINHANH và CHINHANH_TIENICH; GOIDICHVU và GOIPT biểu
    diễn danh mục gói, trong đó GOIPT kế thừa MaGoi.
  – Nhóm nhân sự gồm NHANVIEN, HLV, QUANLYCN và CONGTAC; chuyên biệt hóa được
    tách thành hai quan hệ con để tránh giá trị không áp dụng.
Khóa chính tạo định danh nội bộ cho mỗi bản ghi. Khóa ngoại liên kết hóa đơn, đăng ký, lịch hẹn, tồn
kho và công tác với các quan hệ danh mục, hội viên và nhân viên. Quan hệ TONKHO dùng khóa ghép
(MaCN, MaSP) để lưu tồn riêng theo từng chi nhánh.




                                                 13
```

## Trang PDF 14

```text
II. KHÓA, PHỤ THUỘC HÀM VÀ DẠNG CHUẨN
1. Nguyên tắc phân tích
Khóa ứng viên của một quan hệ là tập thuộc tính có khả năng xác định toàn bộ các thuộc tính của quan
hệ và đảm bảo tính tối thiểu. Một tập thuộc tính được xác định là khóa ứng viên khi bao đóng của nó
chứa toàn bộ thuộc tính của quan hệ, đồng thời không có tập con thực sự nào của nó vẫn xác định được
toàn bộ quan hệ.
Phụ thuộc hàm (PTH) thể hiện mối quan hệ giữa các thuộc tính trong một lược đồ quan hệ. Nếu X →
Y thì giá trị của tập thuộc tính X xác định duy nhất giá trị của tập thuộc tính Y. Các phụ thuộc hàm
được xác định dựa trên định danh của quan hệ, khóa ứng viên và đặc điểm nghiệp vụ của hệ thống.
Việc kiểm tra dạng chuẩn được thực hiện lần lượt theo các điều kiện:
  – Dạng chuẩn 1 (1NF): Mỗi thuộc tính chứa giá trị nguyên tử, không có nhóm lặp hoặc nhiều giá
    trị trong cùng một ô.
  – Dạng chuẩn 2 (2NF): Quan hệ đạt 1NF và mọi thuộc tính không khóa phụ thuộc đầy đủ vào các
    khóa ứng viên, không tồn tại phụ thuộc bộ phận vào một tập con thực sự của khóa ứng viên.
  – Dạng chuẩn 3 (3NF): Với mọi phụ thuộc hàm không tầm thường X → A, X là siêu khóa hoặc A
    là thuộc tính khóa.
  – Dạng chuẩn Boyce–Codd (BCNF): Với mọi phụ thuộc hàm không tầm thường X → Y, X phải
    là siêu khóa.
Khi một quan hệ vi phạm điều kiện dạng chuẩn, tiến hành phân rã dựa trên phụ thuộc hàm gây vi
phạm. Sau phân rã, kiểm tra tính không mất mát thông tin và khả năng bảo toàn phụ thuộc hàm để đảm
bảo dữ liệu vẫn được biểu diễn đầy đủ và nhất quán. Trường hợp nhóm chủ động giữ một quan hệ ở
dạng chuẩn thấp hơn vì lý do hiệu năng, báo cáo nêu rõ lý do và ràng buộc dùng để kiểm soát dữ liệu
dư thừa.

2. Phân tích từng quan hệ
HOIVIEN
Khóa ứng viên (CK):
  – MaHV
  – SoDT
  – CCCD
  – MaThe
Tập phụ thuộc hàm (F):
  – MaHV → HoTen, SoDT, Email, CCCD, GioiTinh, NgaySinh, NgayDangKy, TrangThai,
     MaThe, HangTV, DiemLoyalty, ChiTieuNam.
  – SoDT → MaHV, HoTen, Email, CCCD, GioiTinh, NgaySinh, NgayDangKy, TrangThai,
     MaThe, HangTV, DiemLoyalty, ChiTieuNam.
  – CCCD → MaHV, HoTen, SoDT, Email, GioiTinh, NgaySinh, NgayDangKy, TrangThai,
     MaThe, HangTV, DiemLoyalty, ChiTieuNam.
  – MaThe → MaHV, HoTen, SoDT, Email, CCCD, GioiTinh, NgaySinh, NgayDangKy,
     TrangThai, HangTV, DiemLoyalty, ChiTieuNam.
  – ChiTieuNam → HangTV (hạng được xác định từ tổng chi tiêu theo ngưỡng của chính sách hạng
     thành viên).

                                                14
```

## Trang PDF 15

```text
Kiểm tra dạng chuẩn:
   – 1NF: Đạt vì các thuộc tính đều lưu trữ giá trị nguyên tử, không có nhóm lặp hoặc thuộc tính đa
      trị.
   – 2NF: Đạt vì các khóa ứng viên MaHV, SoDT, CCCD và MaThe đều là khóa đơn, không tồn tại
      phụ thuộc bộ phận.
   – 3NF: Không đạt vì tồn tại phụ thuộc hàm ChiTieuNam → HangTV, trong đó ChiTieuNam
      không phải siêu khóa và HangTV không phải thuộc tính khóa. HangTV phụ thuộc bắc cầu vào
      khóa: MaHV → ChiTieuNam → HangTV.
   – BCNF: Không đạt do cùng phụ thuộc hàm ChiTieuNam → HangTV.
Hướng chuẩn hóa theo lý thuyết:
Nếu chuẩn hóa triệt để, HangTV không lưu trong HOIVIEN mà được suy ra từ một bảng ngưỡng hạng
HANGTHANHVIEN(MaHang, TenHang, ChiTieuToiThieu): hạng của hội viên là hạng có
ChiTieuToiThieu lớn nhất không vượt ChiTieuNam. Nhóm không chọn cách phân rã thành bảng ánh
xạ (ChiTieuNam, HangTV) vì ChiTieuNam là số tiền liên tục; dùng nó làm khóa sẽ tạo ra vô số dòng
chỉ để biểu diễn vài khoảng ngưỡng.
Quyết định thiết kế – lưu dư thừa có kiểm soát:
Nhóm giữ HangTV trong HOIVIEN và chấp nhận quan hệ ở 2NF. Lý do: hạng thành viên được đọc ở
hầu hết nghiệp vụ thường xuyên (thanh toán, áp dụng ưu đãi, hiển thị hồ sơ khi check-in), trong khi chỉ
thay đổi khi ChiTieuNam thay đổi hoặc khi xét hạng theo kỳ. Lưu sẵn HangTV giúp các nghiệp vụ
trên không phải so khoảng ngưỡng ở mỗi lần truy vấn. Rủi ro bất thường cập nhật được kiểm soát bằng
RB03 (miền giá trị), RB04 (nhất quán với giao dịch gốc) và RB06 (cập nhật ChiTieuNam và xét lại
HangTV), nên HangTV luôn được cập nhật cùng lúc với ChiTieuNam.
Kết luận: HOIVIEN đạt 2NF. Đây là lựa chọn phi chuẩn hóa có chủ đích; lược đồ HOIVIEN ở Phần I
và các ràng buộc ở Phần III giữ nguyên thuộc tính HangTV.

DANGKYGOI
Khóa ứng viên (CK): MaDKG.
Tập phụ thuộc hàm (F):
MaDKG → MaHV, MaGoi, MaHD, NgayBD, NgayHetHan, SoBuoiConLai, GiaBan, TrangThai.
Kiểm tra dạng chuẩn:
   – 1NF: Đạt vì các thuộc tính đều chứa giá trị nguyên tử.
   – 2NF: Đạt vì MaDKG là khóa đơn, không tồn tại phụ thuộc bộ phận.
   – 3NF: Đạt vì mọi phụ thuộc hàm không tầm thường đều có vế trái là khóa ứng viên, không tồn tại
      phụ thuộc bắc cầu gây vi phạm.
   – BCNF: Đạt vì MaDKG là siêu khóa trong phụ thuộc hàm không tầm thường.
Chuẩn hóa:
Không cần phân rã quan hệ. Thuộc tính GiaBan lưu giá bán tại thời điểm hội viên đăng ký gói, đảm
bảo giữ được giá trị lịch sử của giao dịch và không bị thay đổi theo giá hiện hành trong danh mục gói
dịch vụ.
Kết luận: DANGKYGOI đạt BCNF.




                                                  15
```

## Trang PDF 16

```text
CHECKIN
Khóa ứng viên (CK):
  – MaCheckIn
  – (MaHV, TGVao)
Tập phụ thuộc hàm (F):
  – MaCheckIn → MaHV, MaCN, TGVao, TGRa, CuaKiemSoat.
  – (MaHV, TGVao) → MaCheckIn, MaCN, TGRa, CuaKiemSoat.
Kiểm tra dạng chuẩn:
  – 1NF: Đạt vì các thuộc tính đều lưu trữ giá trị nguyên tử.
  – 2NF: Đạt vì không tồn tại phụ thuộc bộ phận của thuộc tính không khóa vào một phần của khóa
     ứng viên. Khóa MaCheckIn là khóa đơn; đối với khóa ghép (MaHV, TGVao), các thuộc tính
     còn lại phụ thuộc vào toàn bộ khóa.
  – 3NF: Đạt vì mọi phụ thuộc hàm không tầm thường đều có vế trái là khóa ứng viên, không tồn tại
     phụ thuộc bắc cầu gây vi phạm.
  – BCNF: Đạt vì cả MaCheckIn và (MaHV, TGVao) đều là siêu khóa.
Chuẩn hóa:
Không cần phân rã quan hệ. Hai khóa ứng viên thể hiện hai cách định danh duy nhất một bản ghi
check-in: mã check-in và tổ hợp mã hội viên với thời điểm vào.
Kết luận: CHECKIN đạt BCNF.

LICHHENPT
Khóa ứng viên (CK): MaLH.
Tập phụ thuộc hàm (F):
MaLH → MaDKG, MaPT, MaCN, NgayGioTap, TrangThai, DiemDanhGia.
Kiểm tra dạng chuẩn:
   – 1NF: Đạt vì các thuộc tính đều lưu trữ giá trị nguyên tử.
   – 2NF: Đạt vì MaLH là khóa đơn, không tồn tại phụ thuộc bộ phận.
   – 3NF: Đạt vì vế trái của phụ thuộc hàm không tầm thường là khóa ứng viên và không tồn tại phụ
      thuộc bắc cầu.
   – BCNF: Đạt vì MaLH là siêu khóa trong phụ thuộc hàm không tầm thường.
Chuẩn hóa:
Không cần phân rã quan hệ. Ngay từ khi lập lược đồ, LICHHENPT không có thuộc tính MaHV; hội
viên của buổi tập được xác định qua MaDKG tham chiếu DANGKYGOI, nên không phát sinh dữ liệu
lặp.
Kết luận: LICHHENPT đạt BCNF.

HOADON
Khóa ứng viên (CK): MaHD.
Tập phụ thuộc hàm (F):
MaHD → MaHV, MaNV, MaCN, NgayLap, GiamGia, HinhThucTT, TongTien, TrangThai,
DaTruKho.


                                               16
```

## Trang PDF 17

```text
Kiểm tra dạng chuẩn:
   – 1NF: Đạt vì các thuộc tính lưu trữ giá trị nguyên tử. Các dòng sản phẩm hoặc gói dịch vụ được
       tách riêng trong quan hệ CHITIETBANHANG.
   – 2NF: Đạt vì MaHD là khóa đơn, không tồn tại phụ thuộc bộ phận.
   – 3NF: Đạt vì mọi phụ thuộc hàm không tầm thường đều có vế trái là khóa ứng viên, không tồn tại
       phụ thuộc bắc cầu gây vi phạm.
   – BCNF: Đạt vì MaHD là siêu khóa trong phụ thuộc hàm không tầm thường.
Chuẩn hóa:
Không cần phân rã quan hệ. Hai thuộc tính TrangThai và DaTruKho được sử dụng để quản lý trạng
thái thanh toán của hóa đơn và kiểm soát việc trừ tồn kho, đảm bảo một hóa đơn đã thanh toán chỉ thực
hiện trừ kho một lần.
TongTien là giá trị tính được từ các dòng chi tiết và GiamGia (RB21). Nhóm lưu TongTien để bảo
toàn số tiền thực trả của hóa đơn đã thanh toán; tính nhất quán được kiểm soát bằng RB21 và RB20.
Kết luận: HOADON đạt BCNF.

CHITIETBANHANG
Khóa ứng viên (CK): MaCTBH.
Tập phụ thuộc hàm (F):
MaCTBH → MaHD, MaSP, MaGoi, SoLuong, DonGia.
Kiểm tra dạng chuẩn:
  – 1NF: Đạt vì mỗi dòng chi tiết thể hiện một mặt hàng hoặc một gói dịch vụ với các giá trị thuộc
      tính nguyên tử.
  – 2NF: Đạt vì MaCTBH là khóa đơn, không tồn tại phụ thuộc bộ phận.
  – 3NF: Đạt vì các phụ thuộc hàm không tầm thường đều có vế trái là khóa ứng viên. DonGia lưu
      giá tại thời điểm phát sinh giao dịch, không phụ thuộc vào giá hiện tại của sản phẩm hoặc gói
      dịch vụ.
  – BCNF: Đạt vì MaCTBH là siêu khóa.
Chuẩn hóa:
Không cần phân rã quan hệ. MaCTBH được sử dụng để định danh duy nhất từng dòng chi tiết bán
hàng. Mỗi dòng tham chiếu đúng một sản phẩm hoặc một gói dịch vụ (RB22); số lượng phải là số
nguyên dương và đơn giá được lưu để bảo toàn giá trị giao dịch tại thời điểm bán.
Kết luận: CHITIETBANHANG đạt BCNF.

SANPHAM
Khóa ứng viên (CK): MaSP.
Tập phụ thuộc hàm (F):
MaSP → TenSP, LoaiSP, GiaBan, TrangThaiKD.
Kiểm tra dạng chuẩn:
  – 1NF: Đạt vì các thuộc tính đều lưu trữ giá trị nguyên tử.
  – 2NF: Đạt vì MaSP là khóa đơn, không tồn tại phụ thuộc bộ phận.
  – 3NF: Đạt vì mọi phụ thuộc hàm không tầm thường đều có vế trái là khóa ứng viên.
  – BCNF: Đạt vì MaSP là siêu khóa trong phụ thuộc hàm không tầm thường.

                                                 17
```

## Trang PDF 18

```text
Chuẩn hóa:
Không cần phân rã quan hệ. Các thông tin về tên sản phẩm, loại sản phẩm, giá bán và trạng thái kinh
doanh được xác định trực tiếp thông qua mã sản phẩm.
Kết luận: SANPHAM đạt BCNF.

TONKHO
Khóa ứng viên (CK): (MaCN, MaSP).
Tập phụ thuộc hàm (F):
(MaCN, MaSP) → SoLuongTon, NguongTonToiThieu, DaCanhBaoTonThap.
Kiểm tra dạng chuẩn:
  – 1NF: Đạt vì các thuộc tính đều chứa giá trị nguyên tử.
  – 2NF: Đạt vì SoLuongTon, NguongTonToiThieu và DaCanhBaoTonThap phụ thuộc đầy đủ vào
     toàn bộ khóa ghép (MaCN, MaSP). Không có phụ thuộc bộ phận từ riêng MaCN hoặc MaSP
     đến các thuộc tính không khóa.
  – 3NF: Đạt vì không tồn tại phụ thuộc hàm bắc cầu gây vi phạm.
  – BCNF: Đạt vì vế trái của phụ thuộc hàm không tầm thường là toàn bộ khóa ứng viên, do đó là
     siêu khóa.
Chuẩn hóa:
Không cần phân rã quan hệ. Số lượng tồn kho được xác định theo từng cặp chi nhánh và sản phẩm.
Cùng một sản phẩm có thể có số lượng tồn khác nhau tại các chi nhánh, do đó không thể xác định
SoLuongTon chỉ từ MaCN hoặc chỉ từ MaSP.
Kết luận: TONKHO đạt BCNF.

CHINHANH
Khóa ứng viên (CK): MaCN.
Tập phụ thuộc hàm (F):
MaCN → TenCN, DiaChi, SoDT, GioMo, GioDong, TrangThai.
Kiểm tra dạng chuẩn:
   – 1NF: Lược đồ ban đầu ánh xạ từ EERD là CHINHANH(MaCN, TenCN, DiaChi, SoDT,
      GioMo, GioDong, {TienIch}) có thuộc tính đa trị TienIch nên chưa đạt 1NF. Sau khi tách
      TienIch sang quan hệ CHINHANH_TIENICH, các thuộc tính còn lại của CHINHANH đều
      nguyên tử nên đạt 1NF.
   – 2NF: Đạt vì MaCN là khóa đơn.
   – 3NF: Đạt vì mọi phụ thuộc hàm không tầm thường đều có vế trái là khóa ứng viên.
   – BCNF: Đạt vì MaCN là siêu khóa.
Chuẩn hóa:
Phân rã lược đồ ban đầu thành CHINHANH(MaCN, TenCN, DiaChi, SoDT, GioMo, GioDong,
TrangThai) và CHINHANH_TIENICH(MaCN, TienIch, TrangThai). Phép tách không mất thông tin
vì MaCN là khóa của CHINHANH và có mặt trong CHINHANH_TIENICH. Sau khi tách, MaCN xác
định các thông tin tên, địa chỉ, số điện thoại và thời gian hoạt động của chi nhánh.
Kết luận: CHINHANH đạt BCNF.



                                                18
```

## Trang PDF 19

```text
CHINHANH_TIENICH
Khóa ứng viên (CK): (MaCN, TienIch).
Tập phụ thuộc hàm (F):
(MaCN, TienIch) → TrangThai.
Kiểm tra dạng chuẩn:
   – 1NF: Đạt vì mỗi tiện ích được lưu thành một giá trị riêng biệt trong từng dòng dữ liệu, không lưu
      nhiều tiện ích trong cùng một ô.
   – 2NF: Đạt vì TrangThai phụ thuộc đầy đủ vào toàn bộ khóa ghép (MaCN, TienIch).
   – 3NF: Đạt vì không tồn tại phụ thuộc hàm bắc cầu gây vi phạm.
   – BCNF: Đạt vì vế trái của phụ thuộc hàm không tầm thường là khóa ứng viên.
Chuẩn hóa:
Quan hệ CHINHANH_TIENICH được tách từ thuộc tính đa trị TienIch của CHINHANH. Mỗi cặp
mã chi nhánh và tiện ích được biểu diễn bằng một bản ghi riêng, đảm bảo giá trị thuộc tính là nguyên
tử. Thuộc tính TrangThai được bổ sung để ngừng cung cấp mà không xóa lịch sử (RB08).
Không cần phân rã thêm vì quan hệ đã đạt BCNF.
Kết luận: CHINHANH_TIENICH đạt BCNF.

GOIDICHVU
Khóa ứng viên (CK): MaGoi.
Tập phụ thuộc hàm (F):
MaGoi → TenGoi, LoaiGoi, ThoiHan, GiaTien, TrangThaiKD.
Kiểm tra dạng chuẩn:
  – 1NF: Đạt vì các thuộc tính lưu trữ giá trị nguyên tử.
  – 2NF: Đạt vì MaGoi là khóa đơn.
  – 3NF: Đạt vì các thuộc tính không khóa phụ thuộc trực tiếp vào khóa ứng viên. Không tồn tại phụ
     thuộc hàm (LoaiGoi, ThoiHan) → GiaTien, vì các gói có cùng loại và thời hạn vẫn có thể có
     mức giá khác nhau.
  – BCNF: Đạt vì MaGoi là siêu khóa trong phụ thuộc hàm không tầm thường.
Chuẩn hóa:
Không cần phân rã quan hệ. Các thông tin về tên gói, loại gói, thời hạn, giá tiền và trạng thái kinh
doanh được xác định thông qua mã gói dịch vụ.
Kết luận: GOIDICHVU đạt BCNF.

GOIPT
Khóa ứng viên (CK): MaGoi.
Tập phụ thuộc hàm (F):
MaGoi → SoBuoiPT.
Kiểm tra dạng chuẩn:
  – 1NF: Đạt vì các thuộc tính lưu trữ giá trị nguyên tử.
  – 2NF: Đạt vì MaGoi là khóa đơn.
  – 3NF: Đạt vì phụ thuộc hàm không tầm thường có vế trái là khóa ứng viên.

                                                 19
```

## Trang PDF 20

```text
   – BCNF: Đạt vì MaGoi là siêu khóa.
Chuẩn hóa:
Không cần phân rã quan hệ. GOIPT là quan hệ chuyên biệt hóa của GOIDICHVU, sử dụng MaGoi
làm khóa chính đồng thời là khóa ngoại tham chiếu đến quan hệ GOIDICHVU.
Kết luận: GOIPT đạt BCNF.

NHANVIEN
Khóa ứng viên (CK):
  – MaNV
  – SoDT
Tập phụ thuộc hàm (F):
  – MaNV → HoTen, SoDT, ChucVu, LuongCoBan.
  – SoDT → MaNV, HoTen, ChucVu, LuongCoBan.
Kiểm tra dạng chuẩn:
  – 1NF: Đạt vì các thuộc tính lưu trữ giá trị nguyên tử.
  – 2NF: Đạt vì cả hai khóa ứng viên đều là khóa đơn.
   – 3NF: Đạt vì các phụ thuộc hàm không tầm thường đều có vế trái là khóa ứng viên.
   – BCNF: Đạt vì MaNV và SoDT đều là siêu khóa.
Chuẩn hóa:
Không cần phân rã quan hệ. MaNV là mã định danh nhân viên, đồng thời SoDT được sử dụng như một
thuộc tính có giá trị duy nhất để nhận diện nhân viên.
Kết luận: NHANVIEN đạt BCNF.

HLV
Khóa ứng viên (CK): MaNV.
Tập phụ thuộc hàm (F):
MaNV → ChuyenMon, TyLeHoaHong.
Kiểm tra dạng chuẩn:
   – 1NF: Đạt vì các thuộc tính đều lưu trữ giá trị nguyên tử.
   – 2NF: Đạt vì MaNV là khóa đơn.
   – 3NF: Đạt vì không tồn tại phụ thuộc hàm bắc cầu gây vi phạm.
   – BCNF: Đạt vì MaNV là siêu khóa trong phụ thuộc hàm không tầm thường.
Chuẩn hóa:
Không cần phân rã quan hệ. HLV là quan hệ chuyên biệt hóa từ NHANVIEN, sử dụng MaNV làm
khóa chính đồng thời là khóa ngoại tham chiếu đến NHANVIEN. Quan hệ này lưu trữ các thông tin
riêng của huấn luyện viên gồm chuyên môn và tỷ lệ hoa hồng.
Kết luận: HLV đạt BCNF.

QUANLYCN
Khóa ứng viên (CK):
  – MaNV
  – MaCN

                                                20
```

## Trang PDF 21

```text
Tập phụ thuộc hàm (F):
   – MaNV → MaCN.
   – MaCN → MaNV.
Kiểm tra dạng chuẩn:
   – 1NF: Đạt vì các thuộc tính đều lưu trữ giá trị nguyên tử.
   – 2NF: Đạt vì MaNV và MaCN đều là khóa đơn.
   – 3NF: Đạt vì cả hai thuộc tính đều là thuộc tính khóa và các phụ thuộc hàm không tầm thường có
      vế trái là khóa ứng viên.
   – BCNF: Đạt vì cả MaNV và MaCN đều là siêu khóa.
Chuẩn hóa:
Không cần phân rã quan hệ. QUANLYCN biểu diễn mối quan hệ một-một giữa nhân viên quản lý và
chi nhánh được phân công phụ trách. Mỗi nhân viên quản lý gắn với một chi nhánh và mỗi chi nhánh
có một nhân viên quản lý tương ứng.
Kết luận: QUANLYCN đạt BCNF.

CONGTAC
Khóa ứng viên (CK): (MaNV, MaCN, NgayBD).
Tập phụ thuộc hàm (F):
(MaNV, MaCN, NgayBD) → NgayKT, LoaiPhanCong.
Kiểm tra dạng chuẩn:
   – 1NF: Đạt vì các thuộc tính lưu trữ giá trị nguyên tử.
   – 2NF: Đạt vì NgayKT và LoaiPhanCong phụ thuộc đầy đủ vào toàn bộ khóa ghép (MaNV,
      MaCN, NgayBD), không phụ thuộc vào một phần của khóa.
   – 3NF: Đạt vì không tồn tại phụ thuộc hàm bắc cầu gây vi phạm.
   – BCNF: Đạt vì vế trái của phụ thuộc hàm không tầm thường là toàn bộ khóa ứng viên, do đó là
      siêu khóa.
Chuẩn hóa:
Không cần phân rã quan hệ. Khóa ghép (MaNV, MaCN, NgayBD) giúp phân biệt các lần công tác
khác nhau của cùng một nhân viên tại cùng một chi nhánh, đồng thời lưu trữ được lịch sử điều chuyển
và phân công công việc.
Kết luận: CONGTAC đạt BCNF.

3. Bảng tổng hợp kết quả chuẩn hóa
                                        Dạng                                                  Dạng
                          Khóa ứng
        Quan hệ                         chuẩn     Vấn đề phát hiện         Cách xử lý         chuẩn
                            viên
                                       ban đầu                                                 cuối
                                                 ChiTieuNam →        Không phân rã; giữ
                        MaHV; SoDT;
                                                 HangTV (phụ thuộc   HangTV làm dữ liệu      2NF (chủ
HOIVIEN                 CCCD;            2NF
                                                 bắc cầu), vi phạm   dư thừa có kiểm soát,    động)
                        MaThe
                                                 3NF                 đồng bộ bằng RB06
                                                 Không có phụ
DANGKYGOI               MaDKG           BCNF                         Không phân rã            BCNF
                                                 thuộc hàm vi phạm




                                                 21
```

## Trang PDF 22

```text
                                     Dạng                                                  Dạng
                        Khóa ứng
        Quan hệ                      chuẩn      Vấn đề phát hiện         Cách xử lý        chuẩn
                          viên
                                    ban đầu                                                 cuối
                      MaCheckIn;
                                               Không có phụ
CHECKIN               (MaHV,         BCNF                           Không phân rã          BCNF
                                               thuộc hàm vi phạm
                      TGVao)
                                               Không có phụ
LICHHENPT             MaLH           BCNF                           Không phân rã          BCNF
                                               thuộc hàm vi phạm
                                               Không có phụ
HOADON                MaHD           BCNF                           Không phân rã          BCNF
                                               thuộc hàm vi phạm
                                               Không có phụ
CHITIETBANHANG        MaCTBH         BCNF                           Không phân rã          BCNF
                                               thuộc hàm vi phạm
                                               Không có phụ
SANPHAM               MaSP           BCNF                           Không phân rã          BCNF
                                               thuộc hàm vi phạm
                                               Không có phụ
                      (MaCN,
TONKHO                               BCNF      thuộc bộ phận hoặc   Không phân rã          BCNF
                      MaSP)
                                               bắc cầu
                                                                    Tách TienIch ra quan
                                    Chưa đạt   Thuộc tính đa trị
CHINHANH              MaCN                                          hệ riêng (xem dòng     BCNF
                                      1NF      {TienIch}
                                                                    dưới)
                                               Quan hệ mới tạo
                      (MaCN,
CHINHANH_TIENICH                     BCNF      khi tách {TienIch}   Không phân rã thêm     BCNF
                      TienIch)
                                               khỏi CHINHANH
                                               Không có phụ
GOIDICHVU             MaGoi          BCNF                           Không phân rã          BCNF
                                               thuộc hàm vi phạm
                                               Không có phụ
GOIPT                 MaGoi          BCNF                           Không phân rã          BCNF
                                               thuộc hàm vi phạm
                                               Không có phụ
NHANVIEN              MaNV; SoDT     BCNF                           Không phân rã          BCNF
                                               thuộc hàm vi phạm
                                               Không có phụ
HLV                   MaNV           BCNF                           Không phân rã          BCNF
                                               thuộc hàm vi phạm
                                               Không có phụ
QUANLYCN              MaNV; MaCN     BCNF                           Không phân rã          BCNF
                                               thuộc hàm vi phạm
                      (MaNV,                   Không có phụ
CONGTAC               MaCN,          BCNF      thuộc bộ phận hoặc   Không phân rã          BCNF
                      NgayBD)                  bắc cầu

Có 15/16 quan hệ đạt BCNF; riêng HOIVIEN được nhóm chủ động giữ ở 2NF để phục vụ hiệu năng
thanh toán và áp dụng ưu đãi; dữ liệu dư thừa HangTV được kiểm soát bằng RB03, RB04 và RB06.




                                               22
```

## Trang PDF 23

```text
III. RÀNG BUỘC TOÀN VẸN
Mỗi ràng buộc gồm bối cảnh, nội dung (kèm biểu diễn hình thức với ràng buộc miền giá trị hoặc liên
thuộc tính) và bảng tầm ảnh hưởng. Bảng tầm ảnh hưởng có một dòng cho mỗi quan hệ trong bối cảnh,
với các ký hiệu:
  – + : thao tác có thể làm vi phạm ràng buộc, hệ thống phải kiểm tra (hoặc chặn thao tác).
  – – : thao tác không làm vi phạm ràng buộc.
  – +(A, B) : thao tác sửa chỉ cần kiểm tra khi sửa các thuộc tính A, B.
  – –(*) : không xét vì thao tác sửa chỉ liên quan đến khóa chính, mà khóa chính không được phép
    sửa.

RB01 – Tính duy nhất hội viên và thông tin bắt buộc
Bối cảnh: HOIVIEN.
Nội dung: Mã hội viên phải duy nhất; họ tên và số điện thoại không được để trống.
Biểu diễn: ∀t1, t2 ∈ HOIVIEN: t1 ≠ t2 ⇒ t1.MaHV ≠ t2.MaHV; ∀t ∈ HOIVIEN: t.HoTen ≠
NULL ∧ t.SoDT ≠ NULL
Bảng tầm ảnh hưởng:
          Quan hệ                 Thêm              Xóa                      Sửa
HOIVIEN                             +                –                 +(HoTen, SoDT)


RB02 – Định danh số điện thoại, CCCD và mã thẻ
Bối cảnh: HOIVIEN.
Nội dung: Số điện thoại, CCCD và mã thẻ không được trùng giữa các hội viên; không cập nhật thành
giá trị đã thuộc về hội viên khác.
Biểu diễn: ∀t1, t2 ∈ HOIVIEN: t1.MaHV ≠ t2.MaHV ⇒ t1.SoDT ≠ t2.SoDT ∧ t1.CCCD ≠
t2.CCCD ∧ t1.MaThe ≠ t2.MaThe
Bảng tầm ảnh hưởng:
          Quan hệ                 Thêm              Xóa                      Sửa
HOIVIEN                             +                –             +(SoDT, CCCD, MaThe)


RB03 – Miền hạng hội viên
Bối cảnh: HOIVIEN.
Nội dung: HangTV chỉ nhận một trong các giá trị Silver, Gold, Platinum.
Biểu diễn: ∀t ∈ HOIVIEN: t.HangTV ∈ {'Silver', 'Gold', 'Platinum'}
Bảng tầm ảnh hưởng:
          Quan hệ                 Thêm              Xóa                      Sửa
HOIVIEN                             +                –                    +(HangTV)




                                               23
```

## Trang PDF 24

```text
RB04 – Nhất quán dữ liệu tổng hợp và giao dịch gốc
Bối cảnh: HOIVIEN, HOADON.
Nội dung: DiemLoyalty, ChiTieuNam và HangTV là dữ liệu tổng hợp được lưu sẵn trong HOIVIEN;
giá trị của chúng phải khớp với các hóa đơn Đã thanh toán của hội viên. Hội viên mới chưa có hóa đơn
nên DiemLoyalty = 0 và ChiTieuNam = 0. Hóa đơn đã thanh toán không bị xóa hoặc đổi chủ để dữ liệu
tổng hợp luôn truy ngược được về giao dịch gốc.
Bảng tầm ảnh hưởng:
          Quan hệ                  Thêm              Xóa                      Sửa
                                                                  +(DiemLoyalty, ChiTieuNam,
HOIVIEN                              +                –
                                                                          HangTV)
HOADON                               –                +          +(MaHV, TongTien, TrangThai)
Ghi chú: HOADON khi thêm luôn ở trạng thái Chờ thanh toán (RB19) nên chưa ảnh hưởng dữ liệu
tổng hợp.


RB05 – Quy đổi và chống cộng điểm trùng
Bối cảnh: HOIVIEN, HOADON.
Nội dung: Khi hóa đơn chuyển từ Chờ thanh toán sang Đã thanh toán, DiemLoyalty của hội viên được
cộng ⌊TongTien / 100.000⌋ điểm (1 điểm tương ứng 100.000 VNĐ thanh toán thực tế). Mỗi hóa đơn
chỉ được cộng điểm một lần.
Bảng tầm ảnh hưởng:
          Quan hệ                  Thêm              Xóa                      Sửa
HOIVIEN                              –                –                  +(DiemLoyalty)
HOADON                               –                +              +(TrangThai, TongTien)


RB06 – Cập nhật tổng chi tiêu và xét hạng theo kỳ 12 tháng
Bối cảnh: HOIVIEN, HOADON.
Nội dung: ChiTieuNam bằng tổng TongTien của các hóa đơn Đã thanh toán của hội viên trong kỳ xét
hạng 12 tháng. Khi một hóa đơn được thanh toán, ChiTieuNam được cộng dồn ngay, không quét lại
toàn bộ hóa đơn. HangTV được xét lại theo ngưỡng chi tiêu của từng hạng khi ChiTieuNam thay đổi
hoặc khi sang kỳ mới.
Bảng tầm ảnh hưởng:
          Quan hệ                  Thêm              Xóa                      Sửa
HOIVIEN                              –                –             +(ChiTieuNam, HangTV)
                                                                 +(MaHV, TongTien, TrangThai,
HOADON                               –                +
                                                                          NgayLap)




                                                24
```

## Trang PDF 25

```text
RB07 – Thông tin và giờ hoạt động chi nhánh
Bối cảnh: CHINHANH.
Nội dung: MaCN duy nhất; tên, địa chỉ, số điện thoại không được để trống; giờ đóng cửa phải sau giờ
mở cửa.
Biểu diễn: ∀t ∈ CHINHANH: t.TenCN ≠ NULL ∧ t.DiaChi ≠ NULL ∧ t.SoDT ≠ NULL ∧
t.GioDong > t.GioMo
Bảng tầm ảnh hưởng:
          Quan hệ                 Thêm               Xóa                     Sửa
                                                                +(TenCN, DiaChi, SoDT, GioMo,
CHINHANH                            +                 –
                                                                          GioDong)


RB08 – Gắn dịch vụ với đúng chi nhánh
Bối cảnh: CHINHANH_TIENICH, CHINHANH.
Nội dung: Mỗi tiện ích phải gắn với một chi nhánh có trong CHINHANH; không tạo hai dòng trùng
(MaCN, TienIch). Khi ngừng cung cấp, chuyển TrangThai thành Ngừng cung cấp thay vì xóa dòng để
không mất lịch sử.
Bảng tầm ảnh hưởng:
          Quan hệ                 Thêm               Xóa                     Sửa
CHINHANH_TIENICH                    +                 +                  +(TrangThai)
CHINHANH                            –                 +                      –(*)


RB09 – Danh mục gói dịch vụ
Bối cảnh: GOIDICHVU.
Nội dung: MaGoi duy nhất; TenGoi không trống; giá không âm; thời hạn lớn hơn 0; loại gói thuộc
miền {Gym, Yoga, GroupX, PT 1-1, Spa/Sauna}.
Biểu diễn: ∀t ∈ GOIDICHVU: t.GiaTien ≥ 0 ∧ t.ThoiHan > 0 ∧ t.LoaiGoi ∈ {'Gym', 'Yoga',
'GroupX', 'PT 1-1', 'Spa/Sauna'}
Bảng tầm ảnh hưởng:
          Quan hệ                 Thêm               Xóa                     Sửa
GOIDICHVU                           +                 –      +(TenGoi, LoaiGoi, ThoiHan, GiaTien)




                                                25
```

## Trang PDF 26

```text
RB10 – Gói PT 1-1
Bối cảnh: GOIDICHVU, GOIPT.
Nội dung: Gói có LoaiGoi = PT 1-1 bắt buộc có đúng một dòng trong GOIPT với SoBuoiPT > 0; gói
không thuộc loại PT 1-1 không có dòng trong GOIPT.
Bảng tầm ảnh hưởng:
          Quan hệ                Thêm              Xóa                    Sửa
GOIDICHVU                          +                –                  +(LoaiGoi)
GOIPT                              +                +                 +(SoBuoiPT)
Ghi chú: Thêm một gói PT 1-1 vào GOIDICHVU phải thêm dòng GOIPT tương ứng trong cùng giao
dịch.


RB11 – Danh mục sản phẩm
Bối cảnh: SANPHAM.
Nội dung: MaSP duy nhất; TenSP và LoaiSP không trống; GiaBan không âm.
Biểu diễn: ∀t ∈ SANPHAM: t.TenSP ≠ NULL ∧ t.LoaiSP ≠ NULL ∧ t.GiaBan ≥ 0
Bảng tầm ảnh hưởng:
          Quan hệ                Thêm              Xóa                    Sửa
SANPHAM                            +                –           +(TenSP, LoaiSP, GiaBan)


RB12 – Ngừng kinh doanh thay vì xóa
Bối cảnh: GOIDICHVU, SANPHAM, CHITIETBANHANG.
Nội dung: Gói dịch vụ hoặc sản phẩm không còn bán thì chuyển TrangThaiKD thành Ngừng kinh
doanh, không xóa khỏi danh mục. Khi lập dòng chi tiết bán hàng, chỉ được chọn gói/sản phẩm Đang
kinh doanh.
Bảng tầm ảnh hưởng:
          Quan hệ                Thêm              Xóa                    Sửa
GOIDICHVU                          –                +                       –
SANPHAM                            –                +                       –
CHITIETBANHANG                     +                –                +(MaSP, MaGoi)


RB13 – Tồn kho không âm
Bối cảnh: TONKHO.
Nội dung: SoLuongTon không được âm.
Biểu diễn: ∀t ∈ TONKHO: t.SoLuongTon ≥ 0
Bảng tầm ảnh hưởng:
          Quan hệ                Thêm              Xóa                    Sửa
TONKHO                             +                –                +(SoLuongTon)




                                              26
```

## Trang PDF 27

```text
RB14 – Kiểm tra tồn khả dụng
Bối cảnh: TONKHO, CHITIETBANHANG, HOADON.
Nội dung: Với mỗi dòng chi tiết có MaSP, số lượng yêu cầu không vượt SoLuongTon của sản phẩm
đó tại chi nhánh lập hóa đơn (HOADON.MaCN). Điều kiện được kiểm tra khi thêm dòng và kiểm tra
lại khi xác nhận thanh toán.
Bảng tầm ảnh hưởng:
          Quan hệ               Thêm              Xóa                    Sửa
TONKHO                            –                +                +(SoLuongTon)
CHITIETBANHANG                    +                –           +(MaHD, MaSP, SoLuong)
HOADON                            –                –             +(MaCN, TrangThai)


RB15 – Trừ kho đúng một lần
Bối cảnh: TONKHO, HOADON, CHITIETBANHANG.
Nội dung: Khi hóa đơn chuyển sang Đã thanh toán và DaTruKho = 0, hệ thống trừ SoLuongTon tại
chi nhánh của hóa đơn đúng bằng SoLuong của từng dòng sản phẩm, sau đó đặt DaTruKho = 1. Hóa
đơn đã có DaTruKho = 1 không được trừ lần nữa; tồn sau khi trừ không âm.
Bảng tầm ảnh hưởng:
          Quan hệ               Thêm              Xóa                    Sửa
HOADON                            +                –        +(TrangThai, DaTruKho, MaCN)
TONKHO                            –                –                +(SoLuongTon)
CHITIETBANHANG                    +                +              +(MaSP, SoLuong)
Ghi chú: HOADON khi thêm phải có DaTruKho = 0. Dòng chi tiết của hóa đơn đã trừ kho không
được thêm, xóa hoặc sửa số lượng.


RB16 – Ngưỡng tồn và cảnh báo
Bối cảnh: TONKHO.
Nội dung: NguongTonToiThieu không âm. Khi SoLuongTon ≤ NguongTonToiThieu và
DaCanhBaoTonThap = 0, hệ thống gửi cảnh báo và đặt DaCanhBaoTonThap = 1 để không gửi lặp;
khi tồn tăng lên trên ngưỡng thì đặt lại DaCanhBaoTonThap = 0.
Bảng tầm ảnh hưởng:
          Quan hệ               Thêm              Xóa                    Sửa
                                                          +(SoLuongTon, NguongTonToiThieu,
TONKHO                            +                –
                                                                DaCanhBaoTonThap)




                                             27
```

## Trang PDF 28

```text
RB17 – Khóa và tham chiếu hóa đơn
Bối cảnh: HOADON, HOIVIEN, NHANVIEN, CHINHANH.
Nội dung: MaHD duy nhất; mỗi hóa đơn gắn với một hội viên, một nhân viên lập và một chi nhánh
phát sinh đang tồn tại trong hệ thống.
Bảng tầm ảnh hưởng:
           Quan hệ                 Thêm               Xóa                      Sửa
HOADON                               +                 –             +(MaHV, MaNV, MaCN)
HOIVIEN                              –                 +                       –(*)
NHANVIEN                             –                 +                       –(*)
CHINHANH                             –                 +                       –(*)


RB18 – Hình thức thanh toán hợp lệ
Bối cảnh: HOADON.
Nội dung: HinhThucTT thuộc {Tiền mặt, VNPay, Thẻ}; hóa đơn chỉ được xác nhận Đã thanh toán
khi đã có hình thức thanh toán và đã nhận đủ tiền hoặc kết quả hợp lệ từ cổng thanh toán; không thanh
toán trùng.
Bảng tầm ảnh hưởng:
           Quan hệ                 Thêm               Xóa                      Sửa
HOADON                               +                 –            +(HinhThucTT, TrangThai)


RB19 – Vòng đời trạng thái hóa đơn
Bối cảnh: HOADON, CHITIETBANHANG.
Nội dung: Hóa đơn mới có TrangThai = Chờ thanh toán. Chỉ cho phép chuyển Chờ thanh toán → Đã
thanh toán (khi thanh toán thành công và hóa đơn có ít nhất một dòng chi tiết) hoặc Chờ thanh toán →
Đã hủy; không chuyển ngược.
Bảng tầm ảnh hưởng:
           Quan hệ                 Thêm               Xóa                      Sửa
HOADON                               +                 –                   +(TrangThai)
CHITIETBANHANG                       –                 +                    +(MaHD)
Ghi chú: Xóa hoặc chuyển dòng chi tiết sang hóa đơn khác có thể làm một hóa đơn Đã thanh toán
không còn dòng chi tiết nào.




                                                 28
```

## Trang PDF 29

```text
RB20 – Bảo toàn hóa đơn đã thanh toán và giá lịch sử
Bối cảnh: HOADON, CHITIETBANHANG, GOIDICHVU, SANPHAM.
Nội dung: Hóa đơn Đã thanh toán không được xóa và không được sửa các thuộc tính giao dịch; các
dòng chi tiết của nó không được thêm, xóa hoặc sửa. DonGia là giá tại thời điểm bán; thay đổi giá
trong danh mục không cập nhật lại DonGia đã lưu.
Bảng tầm ảnh hưởng:
          Quan hệ                 Thêm              Xóa                     Sửa
                                                              +(MaHV, MaNV, MaCN, NgayLap,
HOADON                              –                +
                                                              GiamGia, HinhThucTT, TongTien)
                                                              +(MaHD, MaSP, MaGoi, SoLuong,
CHITIETBANHANG                      +                +
                                                                        DonGia)
GOIDICHVU                           –                –                       –
SANPHAM                             –                –                       –
Ghi chú: Sửa GiaTien/GiaBan trong danh mục không vi phạm vì không làm thay đổi DonGia đã lưu.


RB21 – Tổng tiền và giảm giá
Bối cảnh: HOADON, CHITIETBANHANG.
Nội dung: TongTien của hóa đơn bằng tổng thành tiền các dòng chi tiết trừ GiamGia; GiamGia không
âm và không vượt tổng thành tiền.
Biểu diễn: ∀h ∈ HOADON: S = Σ(c.SoLuong × c.DonGia), c ∈ CHITIETBANHANG, c.MaHD =
h.MaHD; 0 ≤ h.GiamGia ≤ S ∧ h.TongTien = S − h.GiamGia
Bảng tầm ảnh hưởng:
          Quan hệ                 Thêm              Xóa                     Sửa
HOADON                              +                –             +(GiamGia, TongTien)
CHITIETBANHANG                      +                +           +(MaHD, SoLuong, DonGia)


RB22 – Dòng chi tiết bán hàng
Bối cảnh: CHITIETBANHANG.
Nội dung: Mỗi dòng tham chiếu đúng một đối tượng: hoặc một sản phẩm, hoặc một gói dịch vụ
(MaSP và MaGoi có đúng một giá trị khác NULL). Số lượng nguyên dương; đơn giá không âm và
được lưu tại thời điểm bán.
Biểu diễn: ∀t ∈ CHITIETBANHANG: ((t.MaSP ≠ NULL ∧ t.MaGoi = NULL) ∨ (t.MaSP =
NULL ∧ t.MaGoi ≠ NULL)) ∧ t.SoLuong > 0 ∧ t.DonGia ≥ 0
Bảng tầm ảnh hưởng:
          Quan hệ                 Thêm              Xóa                     Sửa
CHITIETBANHANG                      +                –       +(MaSP, MaGoi, SoLuong, DonGia)




                                               29
```

## Trang PDF 30

```text
RB23 – Kích hoạt gói dịch vụ
Bối cảnh: DANGKYGOI, HOADON, GOIPT.
Nội dung: Đăng ký gói chỉ được kích hoạt khi hóa đơn MaHD đã ở trạng thái Đã thanh toán;
NgayHetHan sau NgayBD; với gói PT 1-1, SoBuoiConLai ban đầu bằng SoBuoiPT của gói.
Bảng tầm ảnh hưởng:
          Quan hệ                 Thêm               Xóa                     Sửa
                                                                  +(MaHD, MaGoi, NgayBD,
DANGKYGOI                           +                 –           NgayHetHan, SoBuoiConLai,
                                                                         TrangThai)
HOADON                              –                 +                  +(TrangThai)
GOIPT                               –                 –                        –
Ghi chú: GOIPT chỉ được đọc khi tạo đăng ký; sửa SoBuoiPT về sau không ảnh hưởng các đăng ký đã
tạo.


RB24 – Nối tiếp gói cùng loại còn hạn
Bối cảnh: DANGKYGOI, GOIDICHVU.
Nội dung: Nếu hội viên đang có gói cùng LoaiGoi còn hiệu lực, gói mới phải bắt đầu sau ngày hết hạn
của gói trước (NgayBD mới > NgayHetHan cũ), không để hai gói cùng loại chồng thời gian.
Bảng tầm ảnh hưởng:
          Quan hệ                 Thêm               Xóa                     Sửa
                                                                   +(MaHV, MaGoi, NgayBD,
DANGKYGOI                           +                 –
                                                                        NgayHetHan)
GOIDICHVU                           –                 –                   +(LoaiGoi)


RB25 – Miền trạng thái lịch hẹn
Bối cảnh: LICHHENPT.
Nội dung: TrangThai chỉ thuộc Đã đặt, Đã hoàn thành hoặc Hủy.
Biểu diễn: ∀t ∈ LICHHENPT: t.TrangThai ∈ {'Đã đặt', 'Đã hoàn thành', 'Hủy'}
Bảng tầm ảnh hưởng:
          Quan hệ                 Thêm               Xóa                     Sửa
LICHHENPT                           +                 –                  +(TrangThai)




                                                30
```

## Trang PDF 31

```text
RB26 – Điều kiện đặt lịch PT
Bối cảnh: LICHHENPT, DANGKYGOI, GOIDICHVU, HLV, CHINHANH.
Nội dung: Khi đặt lịch: đăng ký MaDKG phải thuộc gói PT 1-1, đang hoạt động, NgayBD ≤ ngày tập
≤ NgayHetHan và SoBuoiConLai > 0; MaPT là huấn luyện viên; chi nhánh đang hoạt động và giờ tập
nằm trong khung GioMo – GioDong của chi nhánh.
Bảng tầm ảnh hưởng:
          Quan hệ                Thêm               Xóa                     Sửa
                                                                  +(MaDKG, MaPT, MaCN,
LICHHENPT                           +                –
                                                                       NgayGioTap)
DANGKYGOI                           –                +             +(MaGoi, NgayHetHan)
GOIDICHVU                           –                –                   +(LoaiGoi)
HLV                                 –                +                      –(*)
CHINHANH                            –                +         +(GioMo, GioDong, TrangThai)


RB27 – Chi nhánh công tác PT tại thời điểm tập
Bối cảnh: LICHHENPT, HLV, CONGTAC.
Nội dung: Tại ngày tập, PT phải có một dòng CONGTAC ở đúng chi nhánh của lịch hẹn với NgayBD
≤ ngày tập và (NgayKT = NULL hoặc ngày tập ≤ NgayKT).
Bảng tầm ảnh hưởng:
          Quan hệ                Thêm               Xóa                     Sửa
LICHHENPT                           +                –          +(MaPT, MaCN, NgayGioTap)
HLV                                 –                +                      –(*)
CONGTAC                             –                +                  +(NgayKT)


RB28 – Ngăn trùng lịch PT
Bối cảnh: LICHHENPT.
Nội dung: Một PT không có hai lịch hẹn chưa hủy mà khoảng thời gian chồng lấn nhau (mỗi buổi kéo
dài theo thời lượng buổi PT do trung tâm quy định), kể cả khi hai yêu cầu đặt lịch đến đồng thời.
Bảng tầm ảnh hưởng:
          Quan hệ                Thêm               Xóa                     Sửa
LICHHENPT                           +                –        +(MaPT, NgayGioTap, TrangThai)




                                               31
```

## Trang PDF 32

```text
RB29 – Thay đổi và hủy lịch
Bối cảnh: LICHHENPT.
Nội dung: Chỉ lịch ở trạng thái Đã đặt mới được đổi giờ, đổi PT, đổi chi nhánh hoặc chuyển sang Hủy;
lịch Đã hoàn thành hoặc Hủy không được sửa. Hủy lịch thực hiện bằng cập nhật TrangThai, không xóa
dòng. Đổi lịch phải kiểm tra lại RB26 – RB28 như khi đặt mới.
Bảng tầm ảnh hưởng:
           Quan hệ                 Thêm               Xóa                       Sửa
                                                                   +(MaPT, MaCN, NgayGioTap,
 LICHHENPT                            –                +
                                                                           TrangThai)


RB30 – Hoàn thành và trừ buổi đúng một lần
Bối cảnh: LICHHENPT, DANGKYGOI.
Nội dung: Lịch hẹn mới luôn ở trạng thái Đã đặt. Chỉ chuyển Đã đặt → Đã hoàn thành khi buổi tập đã
diễn ra; mỗi lần chuyển làm SoBuoiConLai của đăng ký tương ứng giảm đúng 1 và không âm.
Bảng tầm ảnh hưởng:
           Quan hệ                 Thêm               Xóa                       Sửa
 LICHHENPT                            +                +               +(TrangThai, MaDKG)
 DANGKYGOI                            –                –                 +(SoBuoiConLai)


RB31 – Đánh giá buổi PT
Bối cảnh: LICHHENPT.
Nội dung: Chỉ buổi Đã hoàn thành mới có điểm đánh giá; điểm thuộc thang 1 – 5.
Biểu diễn: ∀t ∈ LICHHENPT: t.DiemDanhGia ≠ NULL ⇒ (t.TrangThai = 'Đã hoàn thành' ∧ 1 ≤
t.DiemDanhGia ≤ 5)
Bảng tầm ảnh hưởng:
           Quan hệ                 Thêm               Xóa                       Sửa
 LICHHENPT                            +                –            +(TrangThai, DiemDanhGia)


RB32 – Điều kiện Check-in
Bối cảnh: CHECKIN, DANGKYGOI, CHINHANH_TIENICH.
Nội dung: Lượt check-in chỉ được ghi khi hội viên có ít nhất một đăng ký Đang hoạt động với
NgayBD ≤ TGVao ≤ NgayHetHan, và chi nhánh MaCN đang cung cấp dịch vụ của gói đó. Yêu cầu tra
cứu quyền dưới 50 ms được xử lý ở mức thiết kế vật lý (chỉ mục).
Bảng tầm ảnh hưởng:
           Quan hệ                 Thêm               Xóa                       Sửa
 CHECKIN                              +                –             +(MaHV, MaCN, TGVao)
 DANGKYGOI                            –                –                         –
 CHINHANH_TIENICH                     –                –                         –
Ghi chú: Điều kiện chỉ xét tại thời điểm check-in; thay đổi gói hoặc tiện ích về sau không làm sai các
lượt check-in đã ghi.
                                                 32
```

## Trang PDF 33

```text
RB33 – Ghi nhận Check-in hợp lệ
Bối cảnh: CHECKIN, HOIVIEN, CHINHANH.
Nội dung: Chỉ ghi lượt vào sau khi xác thực thẻ thành công; mỗi lượt lưu đầy đủ hội viên, chi nhánh,
thời gian vào và cửa kiểm soát, trong đó hội viên và chi nhánh phải tồn tại.
Bảng tầm ảnh hưởng:
          Quan hệ                  Thêm              Xóa                      Sửa
                                                                    +(MaHV, MaCN, TGVao,
CHECKIN                              +                –
                                                                        CuaKiemSoat)
HOIVIEN                              –                +                       –(*)
CHINHANH                             –                +                       –(*)


RB34 – Thời gian ra Check-out
Bối cảnh: CHECKIN.
Nội dung: Check-out cập nhật TGRa của chính lượt check-in tương ứng; TGRa để NULL khi chưa ra
và không được trước TGVao.
Biểu diễn: ∀t ∈ CHECKIN: t.TGRa = NULL ∨ t.TGRa ≥ t.TGVao
Bảng tầm ảnh hưởng:
          Quan hệ                  Thêm              Xóa                      Sửa
CHECKIN                              +                –                 +(TGVao, TGRa)


RB35 – Bất biến dữ liệu log gốc
Bối cảnh: CHECKIN.
Nội dung: Lượt check-in là dữ liệu log gốc: không được xóa, không được sửa MaHV, MaCN,
TGVao, CuaKiemSoat. Thao tác sửa duy nhất được phép là ghi TGRa một lần khi check-out (từ
NULL sang có giá trị).
Bảng tầm ảnh hưởng:
          Quan hệ                  Thêm              Xóa                      Sửa
                                                                    +(MaHV, MaCN, TGVao,
CHECKIN                              –                +
                                                                      CuaKiemSoat, TGRa)




                                                33
```

## Trang PDF 34

```text
RB36 – Thông tin nhân viên bắt buộc và hợp lệ
Bối cảnh: NHANVIEN, HLV, QUANLYCN, CONGTAC.
Nội dung: MaNV duy nhất; họ tên, số điện thoại, chức vụ không trống; chức vụ thuộc danh mục của
hệ thống; lương cơ bản không âm. Dòng trong HLV, QUANLYCN, CONGTAC phải tham chiếu
nhân viên có trong NHANVIEN; TyLeHoaHong của HLV từ 0 đến 100; chi nhánh trong
QUANLYCN và CONGTAC phải tồn tại.
Bảng tầm ảnh hưởng:
          Quan hệ                Thêm              Xóa                    Sửa
                                                                +(HoTen, SoDT, ChucVu,
NHANVIEN                           +                +
                                                                     LuongCoBan)
HLV                                +                –               +(TyLeHoaHong)
QUANLYCN                           +                –                   +(MaCN)
CONGTAC                            +                –                     –(*)


RB37 – Hợp lệ điều chuyển công tác
Bối cảnh: CONGTAC, NHANVIEN, CHINHANH.
Nội dung: Nhân viên và chi nhánh của dòng công tác phải tồn tại; NgayKT = NULL hoặc NgayKT ≥
NgayBD. Điều chuyển thực hiện bằng cách ghi NgayKT cho dòng cũ và thêm dòng mới; không ghi đè
hoặc xóa lịch sử công tác.
Biểu diễn: ∀t ∈ CONGTAC: t.NgayKT = NULL ∨ t.NgayKT ≥ t.NgayBD
Bảng tầm ảnh hưởng:
          Quan hệ                Thêm              Xóa                    Sửa
CONGTAC                            +                +                  +(NgayKT)
NHANVIEN                           –                +                     –(*)
CHINHANH                           –                +                     –(*)


RB38 – Không chồng lấn phân công chính
Bối cảnh: CONGTAC.
Nội dung: Với cùng một nhân viên, các dòng có LoaiPhanCong = Chính không có khoảng [NgayBD,
NgayKT] giao nhau (NgayKT = NULL được xem là đến hiện tại); dòng Kiêm nhiệm được phép trùng
thời gian với phân công chính.
Bảng tầm ảnh hưởng:
          Quan hệ                Thêm              Xóa                    Sửa
CONGTAC                            +                –           +(NgayKT, LoaiPhanCong)




                                              34
```
