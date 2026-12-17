# ThietKeMucQuanNiem

> Bản chuyển đổi từ `ThietKeMucQuanNiem.pdf` sang Markdown.
> Số trang PDF gốc: 22.
> Nội dung văn bản được giữ theo từng trang; các ngắt trang được đánh dấu để tiện đối chiếu.

## Hình sơ đồ ERD – Trang 3 PDF gốc

Sơ đồ ERD là hình nhúng trong PDF nên không được chuyển thành văn bản thuần. Hình gốc đã được trích xuất và giữ nguyên tại đường dẫn dưới đây:

![Sơ đồ ERD trang 3](ThietKeMucQuanNiem_assets/ERD_Trang_03.png)

## Trang PDF 1

```text
​                                                                                              2026-11-14




                     VIETNAM NATIONAL UNIVERSITY, HO CHI MINH CITY

                                       UNIVERSITY OF SCIENCE

                            FACULTY OF INFORMATION TECHNOLOGY




                                       ĐỒ ÁN THỰC HÀNH

     ĐỀ TÀI: HỆ THỐNG QUẢN TRỊ CHUỖI PHÒNG TẬP FITLIFE HUB


                                  Course: Cơ sở dữ liệu nâng cao, 24C02



    Thành viên:​ ​      ​     ​        ​       ​     ​               Giáo viên hướng dẫn:

    24127064 - Lương Minh Khôi​        ​       ​     ​     ​         TS. Vũ Thị Mỹ Hằng

    24127116 - Phạm Lâm Quyền​         ​       ​     ​     ​              ThS. Tiết Gia Hồng

    24127339 - Trần Nhật Đăng

    24127354 - Phan Ngọc Duy



                                           TP. Hồ Chí Minh – 2026




                                                     1
```

## Trang PDF 2

```text
​                                                                                   2026-11-14




    I. MÔ HÌNH ERD​                                                                    3
    II. MÔ TẢ CHI TIẾT QUY TRÌNH NGHIỆP VỤ​                                            6
        1. Quy trình Quản lý Chi nhánh và Tiện ích​                                    6
        2. Quy trình Quản lý Nhân sự và Điều chuyển Công tác​                          7
        3. Quy trình Quản lý và Đăng ký Hội viên​                                      8
        4. Quy trình Quản lý Danh mục Gói dịch vụ và Sản phẩm bán lẻ​                  8
        5. Quy trình Đăng ký Gói dịch vụ, Mua Sản phẩm và Lập Hóa đơn​                 9
        6. Quy trình Thanh toán Hóa đơn, Kích hoạt Gói dịch vụ và Tích điểm Loyalty​ 10
        7. Quy trình Đặt lịch và Thực hiện Buổi tập Huấn luyện viên Cá nhân (PT 1-1)​ 11
        8. Quy trình Check-in / Check-out và Kiểm soát Cửa quay Tự động​              12
        9. Quy trình Quản lý Kho và Tồn kho Sản phẩm Bán lẻ​                          13
        10. Quy trình Thống kê và Báo cáo Quản trị​                                   14
    III. BẢNG PHÂN TÍCH TẦN SUẤT VÀ RÀNG BUỘC CHỨC NĂNG​                              15




                                             2
```

## Trang PDF 3

```text
​                                                                                       2026-11-14




    I. MÔ HÌNH ERD




    Các ràng buộc:
      Mã      Thực thể                      Nội dung ràng buộc

                          Mã hội viên phải duy nhất; họ tên và số điện thoại không
      RB01    HoiVien
                                              được để trống.

                         Số điện thoại/CCCD không được trùng theo chính sách định
      RB02    HoiVien    danh của hệ thống, không cập nhật số điện thoại hoặc CCCD
                                   thành giá trị đã thuộc về hội viên khác.

      RB03    HoiVien          Hạng hội viên chỉ có Silver, Gold và Platinum.

                         Số dư điểm và hạng phải lấy từ hồ sơ hiện hành, dữ liệu tổng
      RB04    HoiVien
                                hợp phải nhất quán với dữ liệu giao dịch gốc.

                          1 điểm tương ứng 100.000 VNĐ chi tiêu (tính trên số tiền
      RB05    HoiVien     thực tế hội viên thanh toán), không cộng điểm hai lần cho
                                                 một hóa đơn




                                              3
```

## Trang PDF 4

```text
​                                                                                          2026-11-14




                            Cập nhật tổng chi tiêu từ giao dịch hợp lệ mà không quét lại
    RB06       HoiVien       toàn bộ hóa đơn mỗi lần thanh toán, xét hạng theo kỳ 12
                                                tháng đã thống nhất.

                            Mã chi nhánh phải duy nhất; không để trống tên, địa chỉ và
    RB07      ChiNhanh
                                   số điện thoại; giờ mở/đóng cửa phải hợp lệ.

                             Dịch vụ phải được gắn với đúng chi nhánh; không tạo liên
    RB08      ChiNhanh       kết trùng giữa cùng một dịch vụ và chi nhánh, ngừng cung
                                       cấp không làm mất lịch sử đã phát sinh.

                             Mã gói phải duy nhất, giá không âm, loại gói và thời hạn
    RB09     GoiDichVu
                                                   phải hợp lệ.

            GoiDichVu /     Gói PT 1-1 bắt buộc có số buổi PT lớn hơn 0, các gói không
    RB10
              GoiPT               thuộc loại PT không cần khai báo số buổi PT.

                            Mã sản phẩm phải duy nhất; tên, loại và giá bán phải hợp lệ,
    RB11      SanPham
                                            giá bán không được âm.

                            Khi ngừng kinh doanh, chuyển trạng thái sang Ngừng kinh
            GoiDichVu /
    RB12                    doanh thay vì xóa dữ liệu; chỉ cho phép chọn gói, sản phẩm
             SanPham
                                                đang kinh doanh.

    RB13       TonKho                    Số lượng tồn kho không được âm.

                          Số lượng yêu cầu không được vượt tồn khả dụng tại đúng
              TonKho /
    RB14                  chi nhánh giao dịch, cần kiểm tra lại khi xác nhận để tránh
           ChiTietBanHang
                                    bán vượt tồn do giao dịch đồng thời.

                            Chỉ trừ kho một lần cho hóa đơn đã thanh toán, trừ tại đúng
    RB15       TonKho        chi nhánh phát sinh giao dịch; số lượng tồn sau cập nhật
                                                 không được âm.

                           Ngưỡng tồn tối thiểu phải được cấu hình (ví dụ: không quá 5
    RB16       TonKho        sản phẩm), phát cảnh báo khi tồn kho đạt hoặc thấp hơn
                                 ngưỡng; tránh gửi lặp cảnh báo không cần thiết.

                             Mã hóa đơn phải duy nhất; hóa đơn phải gắn với hội viên,
    RB17       HoaDon
                                 nhân viên lập và chi nhánh phát sinh giao dịch.

                            Hình thức thanh toán thuộc Tiền mặt, VNPay hoặc Thẻ, chỉ
    RB18       HoaDon       xác nhận khi nhận được tiền hoặc kết quả giao dịch hợp lệ,
                                         không ghi nhận thanh toán trùng.




                                                 4
```

## Trang PDF 5

```text
​                                                                                          2026-11-14




                            Hóa đơn mới ở trạng thái Chờ thanh toán, chuyển sang Đã
    RB19      HoaDon        thanh toán khi thanh toán thành công, không chuyển sang
                                     thanh toán nếu không có chi tiết hợp lệ.

                            Hóa đơn đã thanh toán không được sửa như hóa đơn nháp,
    RB20      HoaDon        giá đã dùng trong các hóa đơn trước đó được bảo toàn khi
                                           giá gói, sản phẩm thay đổi.

                             Tổng tiền phải được tính từ các dòng chi tiết, số tiền giảm
    RB21      HoaDon        không được âm hoặc vượt quá giá trị được giảm theo chính
                                                       sách.

                           Mỗi dòng phải tham chiếu gói hoặc sản phẩm hợp lệ, số
    RB22   ChiTietBanHang lượng sản phẩm phải là số nguyên dương, đơn giá tại thời
                                        điểm bán phải được lưu lại.

                            Chỉ kích hoạt sau khi thanh toán thành công, ngày hết hạn
    RB23     DangKyGoi     phải sau ngày bắt đầu, số buổi PT ban đầu phải khớp quyền
                                                    lợi của gói.

                             Khi mua nối tiếp một gói cùng loại còn hạn, ngày bắt đầu
    RB24     DangKyGoi      gói mới nối tiếp sau ngày kết thúc của gói trước theo chính
                                                   sách áp dụng.

    RB25     LichHenPT      Trạng thái lịch hẹn thuộc Đã đặt, Đã hoàn thành hoặc Hủy.

                             Khi đặt lịch, hội viên phải có gói PT còn hiệu lực và còn
    RB26     LichHenPT       buổi, PT và chi nhánh phải hợp lệ, thời gian đặt phải phù
                                                 hợp lịch làm việc.

            LichHenPT /      Chi nhánh mà PT được phân công phải được kiểm tra tại
    RB27
           HLV / CongTac    thời điểm diễn ra buổi tập (xác định theo lịch sử công tác).

                           Một PT không được có hai lịch hẹn chồng lấn thời gian, phải
    RB28     LichHenPT      ngăn trùng ngay cả khi nhiều yêu cầu đặt lịch xảy ra đồng
                                                      thời.

                           Chỉ thay đổi/hủy lịch ở trạng thái cho phép, sau khi hủy phải
    RB29     LichHenPT     giải phóng khung giờ, việc đổi lịch phải kiểm tra trùng như
                                                   đặt lịch mới.

                            Chỉ hoàn thành lịch đã đặt hợp lệ và đã diễn ra, số buổi PT
    RB30     LichHenPT
                                 chỉ được trừ một lần cho mỗi buổi hoàn thành.

                            Chỉ cho phép đánh giá buổi tập đã hoàn thành, điểm đánh
    RB31     LichHenPT
                             giá phải nằm trong thang điểm do hệ thống quy định.




                                                 5
```

## Trang PDF 6

```text
​                                                                                            2026-11-14




                               Hội viên phải có gói đã kích hoạt, còn hạn và có quyền sử
      RB32        CheckIn     dụng dịch vụ tại chi nhánh đang Check-in, thời gian tra cứu
                                           quyền vào cổng phải dưới 50ms.

                             Chỉ ghi nhận sau khi xác thực thành công, phải lưu đúng hội
      RB33        CheckIn
                                       viên, chi nhánh, thời gian vào và thiết bị

                              Phải có lượt Check-in tương ứng, thời gian ra không được
      RB34        CheckIn
                                                trước thời gian vào

      RB35        CheckIn    Dữ liệu log gốc không bị thay đổi khi tra cứu hoặc thống kê.

                              Mã nhân viên phải duy nhất, các thông tin bắt buộc (họ tên,
                             số điện thoại, chức vụ, chi nhánh công tác) phải hợp lệ, chức
      RB36       NhanVien
                             vụ thuộc PT, Lễ tân, Quản lý chi nhánh hoặc Nhân viên bán
                                         hàng; lương cơ bản không được âm.

                              Chi nhánh nguồn và đích phải tồn tại, ngày kết thúc không
      RB37        CongTac    được trước ngày bắt đầu, không ghi đè hoặc xóa lịch sử điều
                                                     chuyển cũ.

                             Các khoảng phân công chính của cùng một nhân viên không
      RB38        CongTac     được chồng lấn nếu không có phân công kiêm nhiệm được
                                                      duyệt.




    II. MÔ TẢ CHI TIẾT QUY TRÌNH NGHIỆP VỤ
    1. Quy trình Quản lý Chi nhánh và Tiện ích
    Quy trình này quản lý thông tin hoạt động của 12 chi nhánh FitLife Hub trên toàn hệ
    thống, bao gồm thông tin cơ bản, giờ hoạt động, danh mục dịch vụ và các tiện ích được
    cung cấp tại từng chi nhánh. Mỗi chi nhánh có thể có quy mô và danh sách dịch vụ khác
    nhau, phục vụ việc quản lý và vận hành thống nhất toàn chuỗi.

    Các bước thực hiện:

    - Thiết lập thông tin chi nhánh: Quản trị viên hệ thống hoặc Quản lý chi nhánh tạo
    thông tin chi nhánh mới gồm Mã chi nhánh, Tên chi nhánh, Địa chỉ, Số điện thoại và Giờ
    mở cửa – đóng cửa.

    - Thiết lập danh sách dịch vụ và tiện ích: Khai báo các dịch vụ có tại chi nhánh như
    Gym, Yoga, GroupX, Huấn luyện viên cá nhân (PT), Spa, Sauna và cửa hàng bán lẻ.

    - Cập nhật tiện ích theo chi nhánh: Khi chi nhánh bổ sung hoặc ngừng cung cấp một
    dịch vụ/tiện ích, hệ thống cập nhật danh sách tương ứng mà không ảnh hưởng đến các chi
    nhánh khác.

                                                   6
```

## Trang PDF 7

```text
​                                                                                         2026-11-14




    - Quản lý tình trạng hoạt động: Cập nhật thông tin khi chi nhánh thay đổi giờ hoạt động,
    địa chỉ hoặc trạng thái kinh doanh.

    - Cung cấp dữ liệu cho các nghiệp vụ khác: Thông tin chi nhánh được sử dụng trong
    Check-in, đặt lịch PT, lập hóa đơn, quản lý tồn kho và thống kê doanh thu.

    - Tác nhân thực hiện: Quản trị viên hệ thống (Admin), Quản lý chi nhánh.

    2. Quy trình Quản lý Nhân sự và Điều chuyển Công tác
    Quy trình này quản lý toàn bộ nhân sự thuộc hệ thống FitLife Hub, bao gồm Huấn luyện
    viên cá nhân (PT), Nhân viên lễ tân, Quản lý chi nhánh và Nhân viên bán hàng. Ngoài
    việc quản lý thông tin và mức lương, hệ thống cần lưu lại lịch sử điều chuyển công tác
    giữa các chi nhánh để xác định chính xác nơi làm việc của nhân viên tại từng thời điểm.

    Các bước thực hiện:

    - Tiếp nhận và tạo hồ sơ nhân viên: Quản lý nhập thông tin nhân viên gồm Mã nhân
    viên, Họ tên, Số điện thoại, Chức vụ, Chi nhánh công tác hiện tại và Lương cơ bản.

    - Phân công chi nhánh: Khi nhân viên được tuyển dụng hoặc phân công công tác, hệ
    thống ghi nhận chi nhánh làm việc hiện tại của nhân viên.

    - Thực hiện điều chuyển công tác: Khi nhân viên được chuyển từ chi nhánh A sang chi
    nhánh B hoặc được phân công hỗ trợ tại một chi nhánh khác, quản lý cập nhật thông tin
    điều chuyển.

    - Lưu lịch sử điều chuyển: Ghi nhận chi nhánh cũ, chi nhánh mới, Ngày bắt đầu và Ngày
    kết thúc công tác tại từng chi nhánh. Không ghi đè hoặc xóa lịch sử điều chuyển trước đó.

    - Cập nhật thông tin lương: Khi có thay đổi lương cơ bản, quản lý cập nhật mức lương
    mới; hệ thống có thể lưu lịch sử thay đổi lương để phục vụ đối chiếu.

    - Xác định chi nhánh công tác theo thời điểm: Khi tính hoa hồng cho PT, hệ thống tra
    cứu lịch sử điều chuyển để xác định PT thuộc chi nhánh nào tại thời điểm thực hiện buổi
    dạy.

    - Tổng hợp nhân sự: Ban giám đốc có thể tra cứu danh sách nhân viên, tình hình điều
    chuyển, mức lương và hoa hồng trên toàn hệ thống.

    Tác nhân thực hiện: Quản lý chi nhánh, Ban giám đốc, Quản trị viên hệ thống.




                                                7
```

## Trang PDF 8

```text
​                                                                                             2026-11-14




    3. Quy trình Quản lý và Đăng ký Hội viên
    Quy trình này quản lý thông tin khách hàng và hồ sơ hội viên của FitLife Hub. Khách
    hàng đăng ký để trở thành hội viên, được cấp mã định danh riêng và có thể sử dụng mã
    QR hoặc thẻ RFID để xác thực khi sử dụng dịch vụ tại các chi nhánh.

    Các bước thực hiện:

    - Tiếp nhận thông tin đăng ký: Khách hàng cung cấp Họ tên, Số điện thoại, Email, Số
    CCCD, Giới tính và Ngày sinh cho nhân viên tại quầy hoặc thông qua hệ thống đăng ký.

    - Kiểm tra thông tin: Nhân viên tra cứu số điện thoại hoặc CCCD để kiểm tra khách hàng
    đã tồn tại trong hệ thống hay chưa, tránh tạo trùng hồ sơ.

    - Tạo hồ sơ hội viên: Nếu khách hàng chưa tồn tại, hệ thống tạo Mã hội viên duy nhất và
    lưu thông tin cá nhân, Ngày đăng ký.

    - Cấp mã định danh: Hội viên được liên kết với thẻ RFID hoặc mã QR để phục vụ việc
    nhận diện và Check-in tại các chi nhánh.

    - Quản lý thông tin hội viên: Khi hội viên thay đổi số điện thoại, email hoặc thông tin cá
    nhân khác, nhân viên cập nhật hồ sơ tương ứng.

    - Tra cứu lịch sử hội viên: Hệ thống cho phép tra cứu các gói dịch vụ đã mua, lịch sử tập
    luyện, lịch hẹn PT, hóa đơn và thông tin hạng thành viên.

    - Quản lý trạng thái hội viên: Theo dõi tình trạng hồ sơ và các thông tin liên quan đến
    quyền sử dụng dịch vụ.

    Tác nhân thực hiện: Khách hàng/Hội viên, Nhân viên lễ tân, Quản trị viên hệ thống.

    4. Quy trình Quản lý Danh mục Gói dịch vụ và Sản phẩm bán lẻ
    Quy trình này quản lý danh mục các gói dịch vụ tập luyện, chăm sóc sức khỏe và sản
    phẩm bán lẻ được kinh doanh trong hệ thống FitLife Hub. Quản lý hệ thống chịu trách
    nhiệm thiết lập thông tin, giá bán và trạng thái kinh doanh của từng gói dịch vụ hoặc sản
    phẩm.

    Các bước thực hiện:

    - Thiết lập danh mục gói dịch vụ: Quản lý tạo gói mới gồm Mã gói, Tên gói, Loại dịch
    vụ (Gym, Yoga, GroupX, PT 1-1, Spa/Sauna), Thời hạn sử dụng (3 tháng, 6 tháng, 12
    tháng hoặc vé lẻ tùy loại gói), Số buổi PT đi kèm và Giá niêm yết.

    - Kiểm tra thông tin gói: Nếu gói thuộc loại PT 1-1, hệ thống yêu cầu số buổi PT phải
    lớn hơn 0. Các gói không thuộc loại PT không cần khai báo số buổi PT.


                                                 8
```

## Trang PDF 9

```text
​                                                                                         2026-11-14




    - Thiết lập danh mục sản phẩm: Quản lý nhập thông tin sản phẩm bán lẻ như Mã sản
    phẩm, Tên sản phẩm, Loại sản phẩm (Whey protein, bình nước, thảm Yoga, phụ kiện tập
    luyện...), Giá bán.

    - Cập nhật giá và thông tin kinh doanh: Khi gói dịch vụ hoặc sản phẩm thay đổi giá, hệ
    thống cập nhật mức giá mới nhưng vẫn bảo toàn thông tin giá đã được sử dụng trong các
    hóa đơn trước đó.

    - Quản lý trạng thái kinh doanh: Khi một gói dịch vụ hoặc sản phẩm ngừng kinh doanh,
    hệ thống chuyển trạng thái sang Ngừng kinh doanh thay vì xóa dữ liệu để không ảnh
    hưởng đến lịch sử giao dịch.

    - Cung cấp danh mục cho nghiệp vụ bán hàng: Các gói dịch vụ và sản phẩm đang kinh
    doanh được hiển thị để nhân viên lựa chọn khi lập hóa đơn.

    Tác nhân thực hiện: Quản trị viên hệ thống, Quản lý chi nhánh.

    5. Quy trình Đăng ký Gói dịch vụ, Mua Sản phẩm và Lập Hóa đơn
    Quy trình này xử lý việc hội viên đăng ký mua các gói tập hoặc mua sản phẩm bán lẻ tại
    chi nhánh. Nhân viên tiếp nhận yêu cầu, lựa chọn các mặt hàng cần mua, kiểm tra điều
    kiện sử dụng và lập hóa đơn tạm tính trước khi chuyển sang bước thanh toán.

    Các bước thực hiện:

    - Xác định thông tin hội viên: Nhân viên tra cứu hội viên thông qua Số điện thoại, CCCD
    hoặc Mã hội viên. Nếu khách hàng chưa có hồ sơ, nhân viên thực hiện đăng ký theo Quy
    trình 3.

    - Lựa chọn gói dịch vụ: Hội viên có thể mua nhiều gói cùng lúc, bao gồm gói Gym/Yoga/
    GroupX theo tháng hoặc năm, gói PT 1-1 có số buổi đi kèm và vé Spa/Sauna lẻ.

    - Xác định thời hạn gói dịch vụ: Khi chọn gói tập, hệ thống xác định Ngày bắt đầu và
    Ngày hết hạn dự kiến dựa trên thời hạn của gói. Nếu hội viên mua nối tiếp một gói cùng
    loại còn hạn, hệ thống xác định ngày bắt đầu gói mới nối tiếp sau ngày kết thúc của gói
    trước theo chính sách áp dụng.

    - Lựa chọn sản phẩm bán lẻ: Hội viên có thể mua thêm Whey protein, bình nước, thảm
    Yoga và các phụ kiện tập luyện khác trên cùng hóa đơn.

    - Kiểm tra tồn kho: Đối với sản phẩm bán lẻ, hệ thống kiểm tra số lượng tồn kho tại chi
    nhánh đang giao dịch. Nếu số lượng yêu cầu vượt quá số lượng tồn kho khả dụng, hệ
    thống thông báo và từ chối giao dịch tương ứng.




                                                9
```

## Trang PDF 10

```text
​                                                                                          2026-11-14




    - Áp dụng ưu đãi: Hệ thống đọc hạng hội viên hiện tại (Silver, Gold, Platinum) để xác
    định mức giảm giá theo chính sách. Hội viên cũng có thể lựa chọn sử dụng điểm Loyalty
    để thanh toán một phần nếu đáp ứng điều kiện quy đổi.

    - Lập hóa đơn tạm tính: Nhân viên tạo hóa đơn gồm Mã hóa đơn, Ngày lập, Chi nhánh
    lập, Nhân viên lập, Hội viên mua, danh sách chi tiết các gói dịch vụ/sản phẩm, số lượng,
    đơn giá, tổng tiền trước giảm và số tiền giảm giá.

    - Chuyển sang trạng thái chờ thanh toán: Hệ thống lưu hóa đơn ở trạng thái Chờ thanh
    toán và chuyển sang Quy trình 6 để xác nhận thanh toán, kích hoạt dịch vụ và cập nhật các
    thông tin liên quan.

    Tác nhân thực hiện: Hội viên/Khách hàng, Nhân viên bán hàng, Nhân viên lễ tân.

    6. Quy trình Thanh toán Hóa đơn, Kích hoạt Gói dịch vụ và Tích điểm
    Loyalty
    Quy trình này xử lý việc xác nhận thanh toán hóa đơn, kích hoạt quyền sử dụng dịch vụ,
    cập nhật tồn kho và tích lũy điểm thưởng cho hội viên. Đồng thời, hệ thống cập nhật tổng
    chi tiêu và hạng hội viên mà không cần tính lại toàn bộ hóa đơn trong 12 tháng gần nhất
    mỗi khi thanh toán, giúp hạn chế tình trạng nghẽn giao dịch.

    Các bước thực hiện:

    - Thực hiện thanh toán: Hội viên lựa chọn hình thức thanh toán gồm Tiền mặt, VNPay
    hoặc Thẻ. Nhân viên xác nhận khoản tiền đã nhận hoặc hệ thống tiếp nhận kết quả thanh
    toán thành công từ cổng thanh toán.

    - Xác nhận hóa đơn: Khi thanh toán thành công, hệ thống chuyển trạng thái hóa đơn từ
    Chờ thanh toán sang Đã thanh toán và lưu hình thức thanh toán tương ứng.

    - Cập nhật giao dịch bán hàng: Hệ thống ghi nhận đầy đủ thông tin hóa đơn và chi tiết
    các gói dịch vụ/sản phẩm đã mua.

    - Cập nhật tồn kho: Đối với sản phẩm bán lẻ, số lượng tồn kho tại đúng chi nhánh phát
    sinh hóa đơn được tự động trừ theo số lượng đã bán. Việc cập nhật cần đảm bảo số lượng
    tồn kho không âm.

    - Kích hoạt gói dịch vụ: Hệ thống tạo bản ghi đăng ký gói của hội viên, lưu Ngày bắt
    đầu, Ngày hết hạn, Trạng thái sử dụng và Số buổi PT còn lại (nếu có). Các thông tin này
    được sử dụng để kiểm tra quyền sử dụng dịch vụ và đặt lịch PT.

    - Tích điểm Loyalty: Hệ thống tính điểm thưởng dựa trên số tiền thực tế hội viên thanh
    toán theo quy tắc 1 điểm cho mỗi 100.000 VNĐ chi tiêu. Điểm được cộng vào số dư hiện
    tại và ghi nhận lịch sử biến động điểm.

                                                10
```

## Trang PDF 11

```text
​                                                                                            2026-11-14




    - Cập nhật tổng chi tiêu: Thay vì chạy truy vấn SUM() trên toàn bộ hóa đơn trong 12
    tháng gần nhất sau mỗi giao dịch, hệ thống cộng dồn giá trị hóa đơn vừa thanh toán vào dữ
    liệu tổng hợp chi tiêu đã lưu sẵn theo hội viên và kỳ tính tương ứng.

    - Xét duyệt hạng hội viên: Hệ thống đối chiếu tổng chi tiêu trong 12 tháng gần nhất với
    ngưỡng quy định để xác định hạng Silver, Gold hoặc Platinum. Khi hội viên đạt hoặc
    không còn đáp ứng điều kiện của một hạng, hệ thống cập nhật hạng theo chính sách áp
    dụng.

    - Hoàn tất giao dịch: Sau khi các thông tin liên quan được cập nhật thành công, hóa đơn
    được xác nhận hoàn tất và sẵn sàng in hoặc gửi cho hội viên.

    Tác nhân thực hiện: Hội viên, Nhân viên bán hàng, Nhân viên lễ tân, Hệ thống tự động,
    Cổng thanh toán VNPay.

    7. Quy trình Đặt lịch và Thực hiện Buổi tập Huấn luyện viên Cá nhân
    (PT 1-1)
    Quy trình này quản lý việc hội viên đặt lịch tập với Huấn luyện viên cá nhân, từ kiểm tra
    lịch trống đến xác nhận, thực hiện và hoàn thành buổi tập. Hệ thống cần đảm bảo một PT
    không thể bị đặt trùng lịch trong cùng một khoảng thời gian, kể cả khi có nhiều hội viên
    thực hiện thao tác đặt lịch đồng thời.

    Các bước thực hiện:

    - Tiếp nhận yêu cầu đặt lịch: Hội viên lựa chọn gói PT đang sở hữu, Huấn luyện viên,
    ngày giờ tập và chi nhánh muốn thực hiện buổi tập.

    - Kiểm tra quyền sử dụng: Hệ thống xác nhận hội viên có gói PT còn hiệu lực và còn số
    buổi tập được phép sử dụng.

    - Kiểm tra lịch làm việc của PT: Hệ thống kiểm tra lịch đã đặt, lịch làm việc và chi
    nhánh mà PT được phân công tại thời điểm diễn ra buổi tập.

    - Kiểm tra trùng lịch: Hệ thống kiểm tra xem PT đã có lịch hẹn khác trong cùng khung
    giờ hay chưa. Nếu bị trùng, hệ thống từ chối đặt lịch và yêu cầu hội viên chọn khung giờ
    khác.

    - Xác nhận đặt lịch: Nếu lịch trống và các điều kiện hợp lệ, hệ thống lưu lịch hẹn gồm
    Mã lịch hẹn, Hội viên, PT phụ trách, Ngày giờ tập, Chi nhánh và Trạng thái Đã đặt.

    - Thực hiện buổi tập: Khi đến thời gian hẹn, hội viên và PT tiến hành buổi tập tại chi
    nhánh đã đăng ký.




                                                11
```

## Trang PDF 12

```text
​                                                                                          2026-11-14




    - Cập nhật kết quả buổi tập: Sau khi hoàn thành, nhân viên hoặc PT cập nhật trạng thái
    lịch hẹn thành Đã hoàn thành. Hệ thống ghi nhận số buổi PT đã sử dụng và cập nhật số
    buổi còn lại của hội viên.

    - Xử lý lịch hẹn bị hủy: Nếu hội viên hoặc PT hủy lịch, hệ thống chuyển trạng thái sang
    Hủy và cập nhật lại tình trạng lịch trống.

    - Ghi nhận đánh giá: Sau buổi tập, hội viên có thể đánh giá chất lượng buổi tập và PT để
    phục vụ thống kê hiệu suất làm việc.

    Tác nhân thực hiện: Hội viên, Huấn luyện viên cá nhân (PT), Nhân viên lễ tân, Hệ thống
    tự động.

    8. Quy trình Check-in / Check-out và Kiểm soát Cửa quay Tự động
    Quy trình này ghi nhận lượt ra vào của hội viên tại các chi nhánh FitLife Hub thông qua
    mã QR hoặc thẻ RFID. Hệ thống phải xác thực quyền sử dụng gói dịch vụ và lưu lại lịch
    sử Check-in/Check-out nhanh chóng, đặc biệt trong khung giờ cao điểm từ 17h00 đến
    20h00 khi có hơn 10.000 lượt truy cập đồng thời trên toàn hệ thống.

    Các bước thực hiện:

    - Nhận diện hội viên: Khi đến chi nhánh, hội viên quét mã QR hoặc thẻ RFID tại thiết bị
    kiểm soát cửa quay.

    - Tra cứu thông tin: Hệ thống sử dụng mã định danh để tìm kiếm hồ sơ hội viên và thông
    tin các gói dịch vụ đã đăng ký.

    - Xác thực quyền ra vào: Hệ thống kiểm tra gói dịch vụ có đang hoạt động hay không,
    còn thời hạn sử dụng hay không và hội viên có quyền sử dụng dịch vụ tương ứng tại chi
    nhánh đó hay không.

    - Phản hồi kết quả: Nếu thông tin hợp lệ, hệ thống cho phép cửa quay mở để hội viên vào
    tập. Nếu gói đã hết hạn, chưa kích hoạt hoặc không đủ điều kiện sử dụng, hệ thống từ chối
    và thông báo lý do.

    - Ghi nhận Check-in: Khi hội viên vào cửa, hệ thống tạo bản ghi Check-in gồm Mã
    Check-in, Mã hội viên, Mã chi nhánh, Thời gian vào và Cửa kiểm soát/Thiết bị thực hiện.

    - Ghi nhận Check-out: Khi hội viên rời khỏi chi nhánh, hệ thống cập nhật Thời gian ra
    vào bản ghi tương ứng để hoàn thiện lịch sử tập luyện.

    - Lưu trữ lịch sử: Các bản ghi được lưu lại để phục vụ tra cứu lịch sử tập luyện, thống kê
    lượt khách và tính tỷ lệ lấp đầy phòng tập theo khung giờ.



                                                12
```

## Trang PDF 13

```text
​                                                                                          2026-11-14




    - Đảm bảo hiệu năng: Hệ thống cần tối ưu cấu trúc bảng, Index và phương án phân vùng
    dữ liệu log để đáp ứng yêu cầu tra cứu quyền vào cổng dưới 50ms và xử lý lượng lớn lượt
    Check-in đồng thời.

    Tác nhân thực hiện: Hội viên, Thiết bị kiểm soát cửa quay (QR/RFID), Hệ thống tự
    động.

    9. Quy trình Quản lý Kho và Tồn kho Sản phẩm Bán lẻ
    Quy trình này quản lý số lượng sản phẩm được lưu trữ tại từng chi nhánh, bao gồm nhập
    kho, xuất kho, điều chỉnh tồn kho và theo dõi số lượng hàng hóa. Hệ thống phải đảm bảo
    số lượng tồn kho chính xác theo từng chi nhánh, không âm và được cập nhật kịp thời khi
    phát sinh giao dịch bán hàng.

    Các bước thực hiện:

    - Tiếp nhận hàng hóa: Khi chi nhánh nhập thêm sản phẩm như Whey protein, bình nước,
    thảm Yoga hoặc phụ kiện tập luyện, nhân viên được phân quyền ghi nhận thông tin nhập
    kho.

    - Cập nhật tồn kho: Hệ thống ghi nhận Mã sản phẩm, Mã chi nhánh và số lượng sản
    phẩm được nhập, sau đó cập nhật số lượng tồn kho tương ứng.

    - Theo dõi tồn kho đa chi nhánh: Mỗi sản phẩm có thể được lưu trữ tại nhiều chi nhánh
    với số lượng khác nhau. Hệ thống quản lý số lượng tồn riêng biệt theo từng sản phẩm tại
    từng chi nhánh.

    - Xuất kho khi bán hàng: Khi hóa đơn bán sản phẩm được thanh toán thành công, hệ
    thống tự động giảm số lượng tồn kho tại chi nhánh phát sinh giao dịch. Việc trừ kho được
    thực hiện theo Quy trình 6 để tránh cập nhật trùng lặp.

    - Kiểm tra số lượng tồn: Trước khi xuất bán, hệ thống kiểm tra số lượng tồn khả dụng.
    Nếu số lượng bán lớn hơn số lượng tồn, giao dịch không được phép hoàn tất.

    - Điều chuyển hàng hóa: Khi cần bổ sung hàng cho một chi nhánh, hệ thống có thể ghi
    nhận việc điều chuyển sản phẩm từ chi nhánh này sang chi nhánh khác, đảm bảo số lượng
    xuất và nhập được đối chiếu.

    - Cảnh báo hàng tồn thấp: Khi số lượng tồn kho chạm ngưỡng tối thiểu được thiết lập
    (ví dụ: không quá 5 sản phẩm), hệ thống tạo cảnh báo để Quản lý chi nhánh chủ động
    nhập bổ sung.

    - Đối chiếu tồn kho: Quản lý chi nhánh kiểm tra số lượng thực tế và số lượng trên hệ
    thống, thực hiện điều chỉnh khi có chênh lệch theo quy trình được phân quyền.



                                               13
```

## Trang PDF 14

```text
​                                                                                             2026-11-14




    Tác nhân thực hiện: Quản lý chi nhánh, Nhân viên bán hàng hoặc nhân viên được phân
    quyền quản lý kho, Hệ thống tự động.

    10. Quy trình Thống kê và Báo cáo Quản trị
    Quy trình này tổng hợp dữ liệu từ tất cả các nghiệp vụ để cung cấp thông tin phục vụ quản
    lý và ra quyết định. Hệ thống hỗ trợ hai cấp báo cáo: cấp chi nhánh để theo dõi hoạt động
    kinh doanh hằng ngày và cấp công ty để đánh giá hiệu quả toàn chuỗi FitLife Hub.

    Các bước thực hiện:

    - Tiếp nhận yêu cầu báo cáo: Quản lý chi nhánh hoặc Ban giám đốc lựa chọn loại báo
    cáo, khoảng thời gian và phạm vi dữ liệu cần thống kê.

    - Thống kê doanh thu: Tổng hợp doanh thu theo ngày, tháng, quý, năm tại từng chi
    nhánh và toàn hệ thống; cho phép so sánh doanh thu giữa các chi nhánh.

    - Thống kê Check-in và công suất sử dụng: Tổng hợp số lượt hội viên Check-in theo
    ngày, khung giờ và chi nhánh; tính tỷ lệ lấp đầy phòng tập dựa trên số lượt sử dụng và sức
    chứa của từng khu vực/phòng tập.

    - Thống kê sản phẩm và gói dịch vụ: Xác định các gói dịch vụ mang lại doanh thu cao
    nhất trong 6 tháng gần nhất, sản phẩm bán chạy nhất và tình hình kinh doanh của từng chi
    nhánh.

    - Báo cáo tồn kho: Thống kê số lượng sản phẩm còn tồn tại từng chi nhánh, danh sách sản
    phẩm sắp hết hàng hoặc cần nhập bổ sung.

    - Tra cứu lịch sử hội viên: Cho phép tra cứu lịch sử tập luyện, lịch hẹn PT, hóa đơn và
    thông tin sử dụng dịch vụ của từng hội viên.

    - Thống kê hội viên: Tổng hợp tỷ lệ phân bổ hội viên theo 3 hạng Silver, Gold và
    Platinum; xác định hội viên sắp hết hạn gói tập hoặc đã lâu ngày không quay lại.

    - Đánh giá hiệu suất PT: Thống kê số buổi dạy của từng PT, số buổi hoàn thành, điểm
    đánh giá từ hội viên và doanh thu/hoa hồng theo từng chi nhánh.

    - Báo cáo nhân sự: Ban giám đốc tra cứu tình hình nhân sự toàn chuỗi, lịch sử điều
    chuyển, mức lương và hoa hồng của nhân viên/PT.

    - Tối ưu truy vấn báo cáo: Hệ thống sử dụng Index, Partition, View hoặc bảng tổng hợp
    dữ liệu để giảm thời gian truy vấn đối với các bảng có lượng dữ liệu lớn như lịch sử
    Check-in, hóa đơn và lịch sử tập luyện.

    Tác nhân thực hiện: Quản lý chi nhánh, Ban giám đốc, Quản trị viên hệ thống.


                                                14
```

## Trang PDF 15

```text
​                                                                                                           2026-11-14




    III. BẢNG PHÂN TÍCH TẦN SUẤT VÀ RÀNG BUỘC
    CHỨC NĂNG
    Bảng dưới đây thống kê các chức năng thuộc 10 quy trình nghiệp vụ, mô tả mục đích sử dụng, tần
    suất phát sinh ước tính, mức độ sử dụng và các ràng buộc cần tuân thủ.

    Quy ước mức độ:

    - Cao: Chức năng phát sinh liên tục, thường xuyên hoặc cần xử lý gần thời gian thực.

    - Trung bình: Chức năng phát sinh nhiều lần trong ngày nhưng không liên tục.

    - Thấp: Chức năng phát sinh theo nhu cầu quản lý hoặc định kỳ.

    Quy trình 1: Quản lý Chi nhánh và Tiện ích
       Chức                                  Tần suất          Mức
                     Mô tả chức năng                                          Ràng buộc chức năng
       năng                                  ước tính          độ
                  Xem thông tin, địa chỉ,
     Tra cứu                                                            Chỉ trả về chi nhánh tồn tại; thông
                  số điện thoại và giờ       10–50 lần/       Trung
     thông tin                                                          tin hiển thị phải thuộc phạm vi
                  hoạt động của các chi      ngày             bình
     chi nhánh                                                          quyền truy cập của người dùng.
                  nhánh.
                  Thêm mới, cập nhật                                    Mã chi nhánh phải duy nhất;
     Quản lý
                  thông tin hoặc thay đổi    1–5 lần/                   không để trống tên, địa chỉ và số
     thông tin                                                Thấp
                  trạng thái hoạt động       tháng                      điện thoại; giờ mở/đóng cửa phải
     chi nhánh
                  của chi nhánh.                                        hợp lệ.

                  Thêm, cập nhật hoặc                                   Dịch vụ phải được gắn với đúng chi
     Quản lý      ngừng cung cấp các                                    nhánh; không tạo liên kết trùng
                                             1–10 lần/
     dịch vụ và   dịch vụ Gym, Yoga,                          Thấp      giữa cùng một dịch vụ và chi
                                             tuần
     tiện ích     PT, Spa, Sauna tại                                    nhánh; ngừng cung cấp không làm
                  từng chi nhánh.                                       mất lịch sử đã phát sinh.

    Quy trình 2: Quản lý Nhân sự và Điều chuyển Công tác
       Chức                                 Tần suất         Mức
                    Mô tả chức năng                                          Ràng buộc chức năng
       năng                                 ước tính         độ

     Quản lý      Thêm mới, cập nhật                                  Mã nhân viên phải duy nhất; các
     hồ sơ        thông tin nhân viên,      1–5 lần/         Trung    thông tin bắt buộc như họ tên, số điện
     nhân         chức vụ, số điện thoại    ngày             bình     thoại, chức vụ và chi nhánh công tác
     viên         và chi nhánh công tác.                              phải hợp lệ.

                  Cập nhật mức lương                                  Lương cơ bản không được âm; thay
     Quản lý
                  cơ bản và thông tin       1–5 lần/                  đổi lương cần xác định đúng nhân
     lương                                                   Thấp
                  liên quan đến lương       tuần                      viên và lưu lại thông tin thay đổi để
     nhân viên
                  nhân viên.                                          đối chiếu khi cần.




                                                        15
```

## Trang PDF 16

```text
​                                                                                                            2026-11-14




                 Ghi nhận việc điều
                                                                       Chi nhánh nguồn và đích phải tồn tại;
     Điều        chuyển nhân viên giữa
                                            0–5 lần/                   ngày kết thúc không được trước ngày
     chuyển      các chi nhánh và lưu                        Thấp
                                            tuần                       bắt đầu; không ghi đè lịch sử điều
     nhân viên   lịch sử thời gian công
                                                                       chuyển cũ.
                 tác.
                 Xem lịch sử chi                                       Phải xác định được chi nhánh công
                 nhánh làm việc của                                    tác theo khoảng thời gian hiệu lực;
     Tra cứu
                 nhân viên tại từng         5–20 lần/        Trung     các khoảng phân công chính của
     lịch sử
                 thời điểm để xác định      ngày             bình      cùng nhân viên không được chồng
     công tác
                 hoa hồng và phân bổ                                   lấn nếu không có phân công kiêm
                 chi phí.                                              nhiệm được duyệt.
                 Tổng hợp số buổi dạy
     Thống kê    và xác định hoa hồng                                  Chỉ tính các buổi PT đã hoàn thành;
                                            1–5 lần/
     hoa hồng    PT theo chi nhánh                           Thấp      xác định chi nhánh theo lịch sử công
                                            ngày
     PT          thực tế tại thời điểm                                 tác tại thời điểm buổi dạy diễn ra.
                 giảng dạy.
    Quy trình 3: Quản lý và Đăng ký Hội viên
       Chức                               Tần suất           Mức
                  Mô tả chức năng                                            Ràng buộc chức năng
       năng                               ước tính           độ

                                                                     Mã hội viên phải duy nhất; họ tên và số
                 Tiếp nhận thông tin
     Đăng ký                              10–50 lần/     Trung       điện thoại không được để trống; số điện
                 khách hàng và tạo
     hội viên                             ngày           bình        thoại/CCCD không được trùng theo
                 hồ sơ hội viên mới.
                                                                     chính sách định danh của hệ thống.

                 Tìm kiếm hồ sơ hội                                  Tìm kiếm theo mã hội viên, số điện
     Tra cứu
                 viên thông qua mã        100–500                    thoại hoặc CCCD; chỉ trả về hồ sơ
     thông tin                                           Cao
                 hội viên, số điện        lần/ngày                   khớp và tuân thủ phân quyền truy cập
     hội viên
                 thoại hoặc CCCD.                                    thông tin cá nhân.

                                                                     Không cập nhật số điện thoại hoặc
     Cập nhật    Chỉnh sửa thông tin
                                          5–30 lần/      Trung       CCCD thành giá trị đã thuộc về hội
     thông tin   cá nhân hoặc trạng
                                          ngày           bình        viên khác; không làm mất lịch sử giao
     hội viên    thái hồ sơ hội viên.
                                                                     dịch và sử dụng dịch vụ.

                 Xem lịch sử mua                                     Lịch sử hóa đơn, gói dịch vụ, Check-in
     Tra cứu
                 gói, hóa đơn,            20–100         Trung       và lịch hẹn phải liên kết đúng một hội
     lịch sử
                 Check-in và lịch hẹn     lần/ngày       bình        viên; không hiển thị dữ liệu của hội
     hội viên
                 PT của hội viên.                                    viên khác.
    Quy trình 4: Quản lý Danh mục Gói dịch vụ và Sản phẩm bán lẻ
     Chức                                        Tần suất           Mức
                      Mô tả chức năng                                           Ràng buộc chức năng
     năng                                        ước tính           độ




                                                        16
```

## Trang PDF 17

```text
​                                                                                                        2026-11-14




                    Thêm mới, cập nhật giá,                            Mã gói phải duy nhất; giá không
     Quản lý
                    thời hạn, số buổi PT và   1–5 lần/                 âm; loại gói và thời hạn phải hợp
     danh mục                                                   Thấp
                    trạng thái kinh doanh     tuần                     lệ; gói PT 1-1 bắt buộc có số
     gói dịch vụ
                    của các gói.                                       buổi PT lớn hơn 0.

     Quản lý        Thêm mới, cập nhật tên,                            Mã sản phẩm phải duy nhất; tên,
                                              1–10 lần/
     danh mục       loại và giá bán của sản                     Thấp   loại và giá bán phải hợp lệ; giá
                                              tuần
     sản phẩm       phẩm bán lẻ.                                       bán không được âm.

                    Tìm kiếm, xem thông tin
     Tra cứu gói                                                       Chỉ cho phép chọn gói/sản phẩm
                    gói tập hoặc sản phẩm     100–500
     dịch vụ và                                                 Cao    đang kinh doanh; giá và thông tin
                    để phục vụ hoạt động      lần/ngày
     sản phẩm                                                          hiển thị phải là dữ liệu hiện hành.
                    bán hàng.
    Quy trình 5: Đăng ký Gói dịch vụ, Mua Sản phẩm và Lập Hóa đơn
       Chức                               Tần suất        Mức
                    Mô tả chức năng                                      Ràng buộc chức năng
       năng                               ước tính        độ

                   Lập hóa đơn cho hội
                                                                  Mã hóa đơn phải duy nhất; hóa đơn
     Tạo hóa       viên khi đăng ký gói   100–500
                                                          Cao     phải gắn với hội viên, nhân viên lập và
     đơn           tập hoặc mua sản       lần/ngày
                                                                  chi nhánh phát sinh giao dịch.
                   phẩm.

                   Thêm các gói dịch                              Mỗi dòng phải tham chiếu gói hoặc
     Thêm chi
                   vụ, sản phẩm, số       100–500                 sản phẩm hợp lệ; số lượng sản phẩm
     tiết hóa                                             Cao
                   lượng và đơn giá vào   lần/ngày                phải là số nguyên dương; đơn giá tại
     đơn
                   hóa đơn.                                       thời điểm bán phải được lưu lại.
                   Kiểm tra số lượng
     Kiểm tra                                                     Số lượng yêu cầu không được vượt tồn
                   sản phẩm khả dụng
     tồn kho                              50–300                  khả dụng tại đúng chi nhánh giao dịch;
                   tại chi nhánh trước                    Cao
     trước khi                            lần/ngày                cần kiểm tra lại khi xác nhận để tránh
                   khi xác nhận bán
     bán                                                          bán vượt tồn do giao dịch đồng thời.
                   hàng.
                   Tính thành tiền,                               Tổng tiền phải được tính từ các dòng
     Tính tổng
                   tổng hóa đơn và        100–500                 chi tiết; số tiền giảm không được âm
     tiền và                                              Cao
                   mức giảm giá theo      lần/ngày                hoặc vượt quá giá trị được giảm theo
     giảm giá
                   chính sách hội viên.                           chính sách.

                                                                  Hóa đơn mới ở trạng thái Chờ thanh
                   Lưu thông tin hóa
     Lưu hóa                                                      toán; không chuyển sang thanh toán
                   đơn tạm tính với       100–500
     đơn chờ                                              Cao     nếu không có chi tiết hợp lệ; hóa đơn
                   trạng thái Chờ thanh   lần/ngày
     thanh toán                                                   đã thanh toán không được sửa như
                   toán.
                                                                  hóa đơn nháp.

    Quy trình 6: Thanh toán Hóa đơn, Kích hoạt Gói dịch vụ và Tích điểm Loyalty
                                              Tần suất          Mức
     Chức năng         Mô tả chức năng                                      Ràng buộc chức năng
                                              ước tính          độ



                                                     17
```

## Trang PDF 18

```text
​                                                                                                  2026-11-14




                                                                    Chỉ xác nhận khi nhận được tiền
                    Xác nhận thanh toán
                                                                    hoặc kết quả giao dịch hợp lệ;
     Xác nhận       bằng tiền mặt, VNPay       100–500
                                                            Cao     không ghi nhận thanh toán trùng;
     thanh toán     hoặc thẻ và cập nhật       lần/ngày
                                                                    hình thức thanh toán thuộc Tiền
                    trạng thái hóa đơn.
                                                                    mặt, VNPay hoặc Thẻ.

                    Tạo thông tin đăng ký
                                                                    Chỉ kích hoạt sau khi thanh toán
                    gói, ngày bắt đầu, ngày
     Kích hoạt                                 50–300               thành công; ngày hết hạn phải sau
                    hết hạn và số buổi PT                   Cao
     gói dịch vụ                               lần/ngày             ngày bắt đầu; số buổi PT ban đầu
                    còn lại sau khi thanh
                                                                    phải khớp quyền lợi của gói.
                    toán thành công.

                                                                    Chỉ trừ kho một lần cho hóa đơn
     Cập nhật       Tự động trừ số lượng                            đã thanh toán; trừ tại đúng chi
                                               20–200
     tồn kho sau    sản phẩm bán ra tại chi                 Cao     nhánh phát sinh giao dịch; số
                                               lần/ngày
     thanh toán     nhánh lập hóa đơn.                              lượng tồn sau cập nhật không
                                                                    được âm.
                                                                    Theo đề, 1 điểm tương ứng
                    Tính và cộng điểm
     Tích lũy                                                       100.000 VNĐ chi tiêu; không
                    thưởng dựa trên số tiền    100–500
     điểm                                                   Cao     cộng điểm hai lần cho một hóa
                    thực tế hội viên thanh     lần/ngày
     Loyalty                                                        đơn; mọi biến động điểm phải có
                    toán.
                                                                    lịch sử.
     Cập nhật                                               Cao     Cập nhật từ giao dịch hợp lệ mà
                    Cộng dồn chi tiêu, xét     100–500
     tổng chi                                                       không quét lại toàn bộ hóa đơn
                    hạng Silver, Gold,         lần/ngày
     tiêu                                                           mỗi
     và hạng hội    Platinum và cập nhật                            lần thanh toán; xét hạng theo kỳ
     viên           thông tin hội viên.                             12 tháng đã thống nhất; chỉ có
                                                                    Silver, Gold và Platinum.

     Tra cứu                                                        Số dư điểm và hạng phải lấy từ
                    Xem điểm thưởng hiện
     điểm và                                   20–100       Trung   hồ sơ hiện hành; lịch sử cộng/trừ
                    có, lịch sử biến động
     hạng hội                                  lần/ngày     bình    điểm phải đối chiếu được với
                    điểm và hạng hội viên.
     viên                                                           giao dịch phát sinh.
    Quy trình 7: Đặt lịch và Thực hiện Buổi tập Huấn luyện viên Cá nhân (PT 1-1)
       Chức                                    Tần suất     Mức
                      Mô tả chức năng                                    Ràng buộc chức năng
       năng                                    ước tính     độ
     Tra cứu       Kiểm tra lịch làm việc                           Chỉ hiển thị khung giờ PT có thể
     lịch trống    và các khung giờ còn        20–100       Trung   nhận lịch tại chi nhánh và không
     của           trống của PT tại chi        lần/ngày     bình    bị trùng với lịch đã đặt còn hiệu
     PT            nhánh.                                           lực.
                                                                    Hội viên phải có gói PT còn hiệu
                   Hội viên đăng ký lịch tập
     Đặt lịch                                  10–80 lần/   Trung   lực và còn buổi; PT và chi nhánh
                   với PT theo ngày giờ và
     PT                                        ngày         bình    phải hợp lệ; thời gian đặt phải
                   chi nhánh mong muốn.
                                                                    phù hợp lịch làm việc.



                                                    18
```

## Trang PDF 19

```text
​                                                                                                     2026-11-14




                   Kiểm tra và ngăn chặn                               Theo đề: Một PT không được
     Kiểm tra      trường hợp một PT có                                có hai lịch hẹn chồng lấn thời
                                                 10–80 lần/   Trung
     trùng lịch    nhiều lịch hẹn trùng thời                           gian; phải ngăn trùng ngay cả
                                                 ngày         bình
     PT            gian, kể cả khi đặt đồng                            khi nhiều yêu cầu đặt lịch xảy ra
                   thời.                                               đồng thời.
                                                                       Chỉ thay đổi/hủy lịch ở trạng thái
                   Cập nhật trạng thái lịch
     Hủy hoặc                                                          cho phép; sau khi hủy phải giải
                   hẹn khi hội viên hoặc PT      1–20 lần/    Trung
     thay đổi                                                          phóng khung giờ; việc đổi lịch
                   yêu cầu hủy hoặc thay         ngày         bình
     lịch hẹn                                                          phải kiểm tra trùng như đặt lịch
                   đổi thời gian.
                                                                       mới.
     Xác nhận      Cập nhật trạng thái hoàn                            Chỉ hoàn thành lịch đã đặt hợp
     hoàn          thành, trừ số buổi PT đã      10–80 lần/   Trung    lệ và đã diễn ra; số buổi PT chỉ
     thành         sử dụng và ghi nhận kết       ngày         bình     được trừ một lần cho mỗi buổi
     buổi tập      quả buổi tập.                                       hoàn thành.

                                                                       Chỉ cho phép đánh giá buổi tập
     Ghi nhận      Lưu điểm đánh giá và
                                                 1–30 lần/    Trung    đã hoàn thành; điểm đánh giá
     đánh giá      nhận xét của hội viên sau
                                                 ngày         bình     phải nằm trong thang điểm do hệ
     PT            buổi tập.
                                                                       thống quy định.
    Quy trình 8: Check-in / Check-out và Kiểm soát Cửa quay Tự động
      Chức                                     Tần suất ước    Mức
                   Mô tả chức năng                                          Ràng buộc chức năng
      năng                                         tính        độ
                  Tra cứu mã QR/                                        Theo đề: Thời gian tra cứu
                  RFID, kiểm tra thông     Khoảng 10.000                quyền vào cổng phải dưới
     Xác thực     tin hội viên, hạn sử     lượt/ngày; tăng              50ms. Hội viên phải có gói đã
                                                               Cao
     hội viên     dụng gói và quyền        mạnh từ 17h00–               kích hoạt, còn hạn và có quyền
                  vào cổng tại chi         20h00                        sử dụng dịch vụ tại chi nhánh
                  nhánh.                                                đang Check-in.
                  Lưu mã hội viên, chi                                  Chỉ ghi nhận sau khi xác thực
                  nhánh, thời gian vào                                  thành công; phải lưu đúng hội
     Ghi nhận                              Khoảng 10.000
                  và thiết bị kiểm soát                        Cao      viên, chi nhánh, thời gian vào
     Check-in                              lượt/ngày
                  sau khi xác thực thành                                và thiết bị; chống tạo bản ghi
                  công.                                                 trùng do quét/gửi lặp.

                                                                        Phải có lượt Check-in tương
                  Cập nhật thời gian ra
     Ghi nhận                              Khoảng tương                 ứng; thời gian ra không được
                  của hội viên vào bản
     Checkou                               đương số lượt       Cao      trước thời gian vào; không cập
                  ghi Check-in tương
     t                                     Check-in/ngày                nhật Checkout lặp nếu không có
                  ứng.
                                                                        điều chỉnh được cấp quyền.

                  Tìm kiếm lịch sử ra                                   Kết quả phải lọc đúng hội viên,
     Tra cứu
                  vào của hội viên theo                        Trung    chi nhánh và khoảng thời gian;
     lịch sử                               10–100 lần/ngày
                  ngày, thời gian hoặc                         bình     không làm thay đổi dữ liệu log
     Check-in
                  chi nhánh.                                            gốc.



                                                      19
```

## Trang PDF 20

```text
​                                                                                                  2026-11-14




                                                                      Chỉ tính lượt Check-in hợp lệ;
                 Tổng hợp số lượt hội
     Thống                                                            quy tắc đếm lượt phải thống
                 viên ra vào theo chi                        Trung
     kê lượt                               5–30 lần/ngày              nhất để tránh đếm trùng Check-
                 nhánh và khung giờ để                       bình
     ra vào                                                           in và
                 phục vụ quản lý.
                                                                      Check-out thành hai lượt vào.
    Quy trình 9: Quản lý Kho và Tồn kho Sản phẩm Bán lẻ
       Chức                                  Tần suất ước      Mức
                     Mô tả chức năng                                       Ràng buộc chức năng
       năng                                      tính          độ

                                                                       Sản phẩm và chi nhánh phải
                  Ghi nhận sản phẩm và
                                                                       tồn tại; số lượng nhập phải là
     Nhập kho     số lượng hàng hóa                          Trung
                                             5–30 lần/ngày             số nguyên dương; cần ghi nhận
     sản phẩm     được nhập vào kho của                      bình
                                                                       người thực hiện và thời điểm
                  từng chi nhánh.
                                                                       nhập.

                  Ghi nhận số lượng sản
                                                                       Số lượng xuất phải lớn hơn 0 và
     Xuất kho     phẩm xuất khỏi kho để      20–200 lần/
                                                             Cao       không vượt tồn khả dụng; tồn
     sản phẩm     bán hoặc phục vụ điều      ngày
                                                                       kho sau xuất không được âm.
                  chuyển.

                  Chuyển sản phẩm từ                                   Chi nhánh nguồn và đích phải
     Điều         kho chi nhánh này                                    khác nhau; số lượng điều
                                                             Trung
     chuyển       sang kho chi nhánh         1–10 lần/ngày             chuyển không vượt tồn kho
                                                             bình
     hàng hóa     khác và cập nhật số                                  nguồn; lượng xuất và nhập phải
                  lượng tương ứng.                                     khớp trong cùng giao dịch.
                                                                       Tồn kho phải được xác định
                  Kiểm tra số lượng tồn                                theo từng cặp sản phẩm–chi
     Tra cứu                                 20–100 lần/     Trung
                  của từng sản phẩm tại                                nhánh; không trả về số liệu
     tồn kho                                 ngày            bình
                  từng chi nhánh.                                      gộp gây nhầm lẫn giữa các chi
                                                                       nhánh.
                                                                       Ngưỡng tối thiểu phải được cấu
                  Tự động kiểm tra
     Cảnh báo                                Kiểm tra sau              hình; phát cảnh báo khi tồn kho
                  ngưỡng tồn kho tối                         Trung
     hàng tồn                                mỗi lần cập               đạt hoặc thấp hơn ngưỡng;
                  thiểu và gửi cảnh báo                      bình
     thấp                                    nhật tồn kho              tránh gửi lặp cảnh báo không
                  cho quản lý chi nhánh.
                                                                       cần thiết.
     Kiểm kê      Đối chiếu số lượng                                   Số lượng thực tế không được
     và điều      hàng thực tế với số                                  âm; mọi điều chỉnh phải ghi
                                             1–4 lần/tháng   Thấp
     chỉnh tồn    liệu trên hệ thống và                                nhận lý do, người thực hiện và
     kho          cập nhật chênh lệch.                                 thời điểm để truy vết.
    Quy trình 10: Thống kê và Báo cáo Quản trị
       Chức                                         Tần suất         Mức
                        Mô tả chức năng                                      Ràng buộc chức năng
       năng                                         ước tính         độ




                                                    20
```

## Trang PDF 21

```text
​                                                                                                  2026-11-14




                                                                           Chỉ tính hóa đơn thanh
                                                                           toán thành công; loại trừ
                   Tổng hợp doanh thu theo
    Báo cáo                                         5–30 lần/      Trung   hóa đơn chờ thanh toán/
                   ngày, tháng, quý, năm tại từng
    doanh thu                                       ngày           bình    hủy; doanh thu phải được
                   chi nhánh và toàn hệ thống.
                                                                           phân bổ cho đúng chi
                                                                           nhánh và kỳ báo cáo.

                                                                           Chỉ tính Check-in hợp lệ;
    Báo cáo                                                                muốn tính tỷ lệ lấp đầy
                   Thống kê lượt hội viên theo
    Check-in                                        5–30 lần/      Trung   phải có dữ liệu sức chứa
                   khung giờ, chi nhánh và tỷ lệ
    và tỷ lệ lấp                                    ngày           bình    tương ứng của phòng/khu
                   sử dụng sức chứa phòng tập.
    đầy                                                                    vực và cùng khoảng thời
                                                                           gian thống kê.

    Báo cáo                                                                Thống kê từ giao dịch hợp
    sản phẩm       Thống kê các gói dịch vụ và                             lệ đã thanh toán; phân biệt
                                                    1–10 lần/      Trung
    và gói         sản phẩm có số lượng bán                                số lượng bán và doanh
                                                    ngày           bình
    dịch vụ        hoặc doanh thu cao nhất.                                thu; không tính hóa đơn bị
    bán chạy                                                               hủy hoặc chưa thanh toán.
                                                                           Số lượng phải đối chiếu
                   Tổng hợp tình trạng hàng hóa,                           với tồn kho hiện tại theo
    Báo cáo        lượng tồn và danh sách sản       1–10 lần/      Trung   từng sản phẩm và từng chi
    tồn kho        phẩm cần bổ sung tại các chi     ngày           bình    nhánh; thời điểm dữ liệu
                   nhánh.                                                  báo cáo cần được xác định
                                                                           rõ.
                                                                           Phân loại đúng ba hạng
                   Thống kê số lượng hội viên,                             Silver, Gold, Platinum; hội
    Báo cáo        tỷ lệ Silver/Gold/Platinum,                             viên sắp hết hạn phải dựa
                                                    1–5 lần/ngày   Thấp
    hội viên       hội viên sắp hết hạn hoặc lâu                           trên gói còn hoạt động; lâu
                   ngày chưa quay lại.                                     ngày chưa quay lại dựa
                                                                           trên Check-in gần nhất.
                                                                           Chỉ tính buổi tập đã hoàn
                                                                           thành; đánh giá phải gắn
    Báo cáo        Tổng hợp số buổi dạy, điểm
                                                                           với PT và buổi tập hợp lệ;
    hiệu suất      đánh giá và hoa hồng của         1–5 lần/ngày   Thấp
                                                                           hoa hồng phải dùng chi
    PT             từng PT.
                                                                           nhánh công tác tại thời
                                                                           điểm dạy.
                                                                           Phân biệt chi nhánh hiện
                   Thống kê tình hình nhân sự,                             tại với lịch sử công tác;
    Báo cáo
                   lịch sử điều chuyển, lương và    1–5 lần/ngày   Thấp    chỉ người có quyền mới
    nhân sự
                   hoa hồng trên toàn hệ thống.                            được xem dữ liệu lương
                                                                           và hoa hồng.




                                                     21
```

## Trang PDF 22

```text
​                                                                                         2026-11-14




                                                                  Dữ liệu tổng hợp phải
                                             Sau các giao
               Cập nhật các bảng tổng hợp                         nhất quán với dữ liệu giao
    Cập nhật                                 dịch liên
               doanh thu, lượt Check-in và                        dịch gốc; cập nhật không
    dữ liệu                                  quan hoặc      Cao
               dữ liệu thống kê để phục vụ                        được bỏ sót hoặc cộng
    tổng hợp                                 theo lịch
               truy vấn báo cáo nhanh.                            trùng giao dịch; cần có cơ
                                             định kỳ
                                                                  chế đối soát khi lỗi.




                                              22
```
