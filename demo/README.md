# Demo 5 vấn đề

Thư mục này có một file cho mỗi vấn đề thiết kế. Cách chạy chi tiết ghi ở đầu mỗi file.

1. Mở `00_TaoDatabaseDemo.sql` bằng SSMS và bấm F5. File này tạo bản sao `FitLifeHub_Demo`, nên demo không ghi vào database chính.
2. Riêng vấn đề 3 cần dữ liệu lớn, phải tạo thêm `FitLifeHub_Benchmark` theo mục "Đo hiệu năng" trong README ở thư mục gốc.
3. Mở file của vấn đề muốn xem và làm theo bảng:

| File | Vấn đề | Cách chạy | Kết quả cần thấy |
|---|---|---|---|
| `VanDe1_GioCaoDiem.sql` | Nghẽn check-in giờ cao điểm | Mở file ở 4 cửa sổ SSMS, bấm F5 cả 4 trong 20 giây | 10.000 lượt thành công, không lỗi |
| `VanDe2_DatTrungPT.sql` | Trùng lịch PT | Mở ở 2 cửa sổ trở lên, bấm F5 trong 15 giây | Một cửa sổ đặt được, còn lại bị từ chối |
| `VanDe3_BaoCaoToanChuoi.sql` | Báo cáo chậm trên dữ liệu lớn | Bấm `Ctrl + M`, chạy từng bước, xem logical reads | Cách mới đọc ít trang hơn, số liệu giống nhau |
| `VanDe4_XetHangHoiVien.sql` | Tính lại hạng hội viên quá tải | Bấm F5 | Thanh toán xong, hạng đổi từ Silver sang Gold |
| `VanDe5_PTChuyenChiNhanh.sql` | Sai hoa hồng khi PT chuyển chi nhánh | Bấm F5 | Mỗi buổi dạy được tính đúng chi nhánh |

Có thể chạy từ một menu, bản này chạy vấn đề 1 với 100 kết nối cùng lúc:

```powershell
powershell -ExecutionPolicy Bypass -File demo/Demo_5_VanDe.ps1
```
