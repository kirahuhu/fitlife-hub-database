# FitLife Hub: cơ sở dữ liệu quản lý chuỗi phòng tập

Đồ án môn CSC12002 (Cơ sở dữ liệu nâng cao), mã đồ án 2627.ADB.01, Nhóm 02, Trường ĐH Khoa học Tự nhiên, ĐHQG TP.HCM.

Giảng viên hướng dẫn: TS. Vũ Thị Mỹ Hằng, ThS. Tiết Gia Hồng.

Hệ thống quản lý 12 chi nhánh phòng tập: hội viên, gói tập, hóa đơn, lịch PT, check-in, tồn kho, nhân sự và báo cáo. Đồ án gồm cơ sở dữ liệu SQL Server và một trang web gọi các thủ tục trong cơ sở dữ liệu đó.

**Để chạy đồ án, làm lần lượt 4 bước:** [cài phần mềm](#1-cài-phần-mềm) → [dựng database](#2-dựng-database) → [cho phép web kết nối](#3-cho-phép-web-kết-nối-sql-server) → [chạy web](#4-chạy-web).

Nếu chỉ xem phần cơ sở dữ liệu thì dừng ở bước 2.

**Năm vấn đề thiết kế chính**

1. Check-in giờ cao điểm: nhiều người quẹt thẻ cùng lúc mà không nghẽn.
2. Đặt lịch PT: không để hai người đặt trùng giờ của một huấn luyện viên.
3. Báo cáo toàn chuỗi: vẫn nhanh khi có hàng triệu lượt check-in.
4. Hạng hội viên và điểm Loyalty: cập nhật ngay khi thanh toán.
5. Hoa hồng PT: tính đúng chi nhánh khi huấn luyện viên chuyển nơi làm việc.

**Cơ sở dữ liệu** gồm 16 bảng nghiệp vụ, theo 38 ràng buộc nghiệp vụ (RB01 đến RB38):

| Nhóm | Bảng |
|---|---|
| Hội viên | `HOIVIEN`, `DANGKYGOI`, `CHECKIN`, `LICHHENPT` |
| Bán hàng | `HOADON`, `CHITIETBANHANG`, `SANPHAM`, `TONKHO` |
| Chi nhánh và danh mục | `CHINHANH`, `CHINHANH_TIENICH`, `GOIDICHVU`, `GOIPT` |
| Nhân sự | `NHANVIEN`, `HLV`, `QUANLYCN`, `CONGTAC` |

Ngoài ra có bảng `TONGHOP_CHECKIN_GIO` lưu sẵn số lượt check-in theo giờ để báo cáo chạy nhanh.

---

## 1. Cài phần mềm

| Phần mềm | Phiên bản | Dùng để |
|---|---|---|
| SQL Server (Developer hoặc Express) | 2022 trở lên, bản nhóm dùng là 2025 | Chạy database |
| SQL Server Management Studio (SSMS) | 19 trở lên | Xem dữ liệu, chạy câu lệnh |
| sqlcmd | Bản đi kèm SQL Server hoặc SSMS | Dựng database |
| Node.js | 18 trở lên | Chạy web |

Mở PowerShell và kiểm tra:

```powershell
sqlcmd -?
node -v
```

Nếu báo không tìm thấy lệnh ngay sau khi cài, đóng PowerShell rồi mở lại.

**Tên server:** các lệnh bên dưới dùng `localhost`, tức SQL Server cài mặc định. Nếu cài bản Express thì thay `localhost` bằng `.\SQLEXPRESS`.

Nên đặt thư mục đồ án ở đường dẫn không có dấu cách, ví dụ `D:\fitlife-hub-database`.

## 2. Dựng database

Mở PowerShell **tại thư mục gốc của đồ án** (thư mục chứa file `deploy_on.sql`), rồi chạy:

```powershell
sqlcmd -S localhost -E -C -I -b -f 65001 -i deploy_on.sql
```

Lệnh này tạo database `FitLifeHub` gồm bảng, ràng buộc, phân vùng, chỉ mục, thủ tục, trigger, phân quyền và dữ liệu mẫu. Chạy xong, màn hình có dòng `DEPLOYMENT COMPLETE`.

Kiểm tra nhanh, kết quả phải là 12 chi nhánh và 40 hội viên:

```powershell
sqlcmd -S localhost -E -C -d FitLifeHub -Q "SELECT (SELECT COUNT(*) FROM CHINHANH) AS ChiNhanh, (SELECT COUNT(*) FROM HOIVIEN) AS HoiVien"
```

**Lưu ý**
- Không bỏ `-I`. Thiếu tùy chọn này, lệnh ghi vào các bảng có chỉ mục lọc sẽ báo lỗi 1934.
- File này chỉ chạy một lần trên máy chưa có `FitLifeHub`. Muốn dựng lại từ đầu thì xóa database cũ bằng lệnh dưới, sau đó chạy lại `deploy_on.sql`. **Lệnh này xóa toàn bộ dữ liệu trong `FitLifeHub`.**

```powershell
sqlcmd -S localhost -E -C -b -f 65001 -i sql/99_Reset_DevOnly.sql
```

## 3. Cho phép web kết nối SQL Server

Web kết nối qua cổng 1433 bằng một tài khoản SQL riêng tên `fitlife_app`. Phần này chỉ làm một lần trên mỗi máy.

**3.1. Bật cổng 1433**

1. Bấm `Win + R`, gõ `SQLServerManager17.msc` rồi Enter. Với SQL Server 2022 thì gõ `SQLServerManager16.msc`.
2. Mở **SQL Server Network Configuration → Protocols for MSSQLSERVER** (bản Express là `Protocols for SQLEXPRESS`). Chọn dòng **không** có chữ `(32bit)`.
3. Chuột phải **TCP/IP**, chọn **Enable**.
4. Nhấp đúp **TCP/IP**, qua tab **IP Addresses**, kéo xuống mục **IPAll**.
5. Xóa trống ô **TCP Dynamic Ports**, nhập `1433` vào ô **TCP Port**, bấm **OK**. Nếu máy đã có sẵn giá trị này thì để nguyên.

**3.2. Tạo tài khoản cho web**

Mở SSMS, kết nối bằng Windows Authentication, bấm **New Query**, dán đoạn sau rồi bấm F5:

```sql
USE master;
-- Cho phép đăng nhập bằng cả tài khoản Windows và tài khoản SQL
EXEC xp_instance_regwrite N'HKEY_LOCAL_MACHINE',
     N'Software\Microsoft\MSSQLServer\MSSQLServer', N'LoginMode', REG_DWORD, 2;
IF SUSER_ID(N'fitlife_app') IS NULL
    CREATE LOGIN fitlife_app WITH PASSWORD = N'FitLife@2026!', CHECK_POLICY = OFF;
GO
USE FitLifeHub;
IF DATABASE_PRINCIPAL_ID(N'fitlife_app') IS NULL
    CREATE USER fitlife_app FOR LOGIN fitlife_app;
ALTER ROLE r_WebApp ADD MEMBER fitlife_app;
```

Tài khoản này được đọc mọi bảng nhưng không được ghi trực tiếp vào bảng. Mọi thao tác ghi của web đều đi qua thủ tục. Mật khẩu trên chỉ dùng để chạy thử trên máy cá nhân.

**3.3. Khởi động lại SQL Server**

Trong cửa sổ ở bước 3.1, chọn **SQL Server Services**, chuột phải **SQL Server (MSSQLSERVER)**, chọn **Restart**. Cổng và kiểu đăng nhập mới chỉ có hiệu lực sau bước này.

**3.4. Kiểm tra**

```powershell
sqlcmd -S tcp:localhost,1433 -U fitlife_app -P "FitLife@2026!" -C -d FitLifeHub -Q "SELECT COUNT(*) AS HoiVien FROM HOIVIEN"
```

Ra số hội viên là được.

## 4. Chạy web

Tại thư mục gốc của đồ án:

```powershell
cd app
npm install
Copy-Item .env.example .env
notepad .env
```

Trong Notepad, sửa dòng `DB_PASSWORD` thành như sau, rồi lưu lại:

```
DB_PASSWORD=FitLife@2026!
```

Kiểm tra kết nối rồi chạy web:

```powershell
npm run test:db
npm start
```

- `test:db` in `OK` kèm tên server là đã kết nối được. Hai dòng sau có mã lỗi `54001` và `51001` là đúng, vì chương trình cố ý thử hai trường hợp bị từ chối.
- Mở trình duyệt tại **http://localhost:3000**. Muốn tắt web thì bấm `Ctrl + C` trong PowerShell.

### Thử nhanh các chức năng

Database mới dựng chưa có hóa đơn và lượt check-in, nên hãy thử theo thứ tự này:

| Thứ tự | Trang trên web | Việc cần thử | Thủ tục được gọi |
|---|---|---|---|
| 1 | Quản lý hội viên | Tìm, thêm, sửa hoặc ngừng hội viên | `sp_ThemHoiVien`, `sp_CapNhatHoiVien`, `sp_NgungHoiVien` |
| 2 | Hóa đơn & Thanh toán | Lập hóa đơn gói Gym và một gói PT 1-1 cho `HV0003`, chi nhánh `CN001`, rồi thanh toán | `sp_LapHoaDon`, `sp_ThanhToanHoaDon` |
| 3 | Check-in / Check-out | Cho `HV0003` vào `CN001`, sau đó cho ra | `sp_CheckIn`, `sp_CheckOut` |
| 4 | Lịch PT & Báo cáo PT | Đặt lịch cho `HV0003` với PT `NV0001` tại `CN001`, thử đặt trùng giờ để thấy bị từ chối. Nút Hoàn tập chỉ dùng được khi đã tới giờ tập | `sp_DatLichPT`, `sp_HuyLichPT`, `sp_XacNhanHoanTap` |
| 5 | Điều chuyển nhân sự | Chuyển một nhân viên sang chi nhánh khác, xem lịch sử công tác | `sp_DieuChuyenNV` |
| 6 | Thống kê hệ thống | Xem doanh thu, lượt vào theo giờ, hạng hội viên, tồn kho thấp | Truy vấn và thủ tục báo cáo |

`HV0001` và `HV0002` đang ở trạng thái "Ngưng hoạt động", nên hãy dùng từ `HV0003` trở đi.

## 5. Đo hiệu năng

Lệnh dưới tạo database riêng `FitLifeHub_Benchmark` với 1.000.000 lượt check-in, 120.000 hóa đơn và 100.000 hội viên, rồi đo các truy vấn khi có và không có chỉ mục, phân vùng.

```powershell
cd sql/07_Benchmarks
powershell -ExecutionPolicy Bypass -File Run_Benchmark.ps1 -Setup
```

- Kết quả đo: `results/Benchmark_Results/`
- Kế hoạch thực thi, mở bằng SSMS: `results/Execution_Plans/`
- Ảnh chụp: `results/Screenshots/`

Đo xong có thể xóa database này:

```powershell
sqlcmd -S localhost -E -C -I -b -f 65001 -i 99_Drop_BenchDB.sql
```

## 6. Kiểm thử

**Test chức năng.** Chạy khi database vừa dựng, chưa có hóa đơn hay lượt check-in. Dữ liệu được hoàn lại sau mỗi test.

```powershell
cd tests/Functional
Get-ChildItem Test_*.sql | ForEach-Object {
    sqlcmd -S localhost -E -C -I -b -f 65001 -i $_.Name
    "$($_.Name): ma thoat $LASTEXITCODE"
}
```

Mã thoát `0` là đạt.

**Test đồng thời.** Chạy từ thư mục gốc. Test này **ghi dữ liệu thật** vào `FitLifeHub`, nên hãy sao lưu trước hoặc dựng lại database sau khi chạy.

```powershell
powershell -ExecutionPolicy Bypass -File tests/Concurrency/Auto/Run_Concurrency.ps1 -N 20
```

## 7. Lỗi hay gặp

| Biểu hiện | Nguyên nhân | Cách sửa |
|---|---|---|
| Web báo `ESOCKET` hoặc `Failed to connect to localhost:1433` | Chưa bật cổng 1433 hoặc chưa khởi động lại SQL Server | Làm lại bước 3.1 và 3.3 |
| `Login failed for user 'fitlife_app'` | Sai mật khẩu trong `.env`, hoặc chưa khởi động lại sau khi đổi kiểu đăng nhập | Kiểm tra `app/.env`, làm lại bước 3.2 và 3.3 |
| Đăng nhập được trước đó, nay báo không mở được database `FitLifeHub` | Database đã được dựng lại hoặc khôi phục, nên mất tài khoản web | Chạy lại đoạn SQL ở bước 3.2 |
| `Thieu DB_USER hoac DB_PASSWORD` | Chưa tạo file `.env` | Làm lại bước 4 |
| `EADDRINUSE` khi chạy `npm start` | Cổng 3000 đang được chương trình khác dùng | Đổi `PORT` trong `app/.env` |
| Lỗi 1934 khi chạy sqlcmd | Thiếu tùy chọn `-I` | Thêm `-I` vào lệnh |
| `deploy_on.sql` báo ràng buộc đã tồn tại | Đã dựng database trước đó | Xóa database cũ như bước 2 rồi chạy lại |
| Check-in báo lỗi 54001 | Hội viên không có gói dùng được tại chi nhánh | Lập và thanh toán hóa đơn gói tập trước |

## 8. Cấu trúc thư mục

```
deploy_on.sql      Dựng toàn bộ database bằng một lệnh
app/               Web (Node.js, Express)
sql/
  00_Database, 01_Tables, 02_Constraints      Database, bảng, ràng buộc
  03_Indexes_Partitions                       Phân vùng và chỉ mục
  04_Procedures_Functions_Triggers            Thủ tục, hàm, trigger, view
  06_Data                                     Dữ liệu mẫu
  06_Query_Scenarios                          10 kịch bản sử dụng
  07_Benchmarks                               Đo hiệu năng
  08_Security                                 Vai trò và phân quyền
  09_Maintenance                              Job hằng đêm, script nâng cấp
tests/             Test chức năng, ràng buộc, đồng thời, tải, phân quyền
reports/           Báo cáo cuối (PDF, DOCX) và bảng quản lý tiến độ (Excel)
results/           Số liệu đo, kế hoạch thực thi, ảnh chụp
```

## 9. Thành viên nhóm

| MSSV | Họ tên | Nhóm bảng thiết kế | Phần thực hiện |
|---|---|---|---|
| 24127116 | Phạm Lâm Quyền (nhóm trưởng) | Bán hàng | Thiết kế và viết SQL nền tảng |
| 24127339 | Trần Nhật Đăng | Chi nhánh và danh mục | Hoàn thiện SQL, kiểm thử, đo hiệu năng |
| 24127354 | Phan Ngọc Duy | Nhân sự | Web |
| 24127064 | Lương Minh Khôi | Hội viên | Báo cáo, trang lịch PT |
