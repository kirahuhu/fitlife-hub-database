# FitLife Hub Database Project

**CSC12002 – Cơ sở dữ liệu nâng cao** · **Mã đồ án:** 2627.ADB.01 · **Nhóm:** 02  
**Trường:** Đại học Khoa học Tự nhiên – ĐHQG TP.HCM  
**Giảng viên hướng dẫn:** TS. Vũ Thị Mỹ Hằng, ThS. Tiết Gia Hồng

---

## 1. Tổng quan dự án

**FitLife Hub** là hệ thống quản lý chuỗi 12 chi nhánh phòng tập. Dự án xây dựng cơ sở dữ liệu quan hệ trên Microsoft SQL Server và ứng dụng web để minh họa, kiểm tra một số nghiệp vụ chính.

Các nghiệp vụ tiêu biểu:

- Quản lý chi nhánh, tiện ích, nhân viên và lịch sử công tác.
- Quản lý hội viên, đăng ký gói, hạng thành viên và điểm Loyalty.
- Quản lý sản phẩm, tồn kho, lập hóa đơn và thanh toán.
- Đặt lịch huấn luyện viên cá nhân (PT), check-in/check-out.
- Thống kê doanh thu, hiệu suất PT và hoạt động kinh doanh.

### Các vấn đề thiết kế trọng tâm

1. Tối ưu check-in giờ cao điểm (mục tiêu thiết kế dưới 50 ms).
2. Ngăn đặt trùng lịch PT khi có nhiều giao dịch đồng thời.
3. Kiểm soát tăng trưởng dữ liệu và hiệu năng truy vấn báo cáo.
4. Cập nhật hạng hội viên và điểm Loyalty nhất quán.
5. Tính hoa hồng PT dựa trên lịch sử công tác chính xác.

---

## 2. Công nghệ sử dụng

| Thành phần | Công nghệ |
|---|---|
| Hệ quản trị CSDL | Microsoft SQL Server 2022 Developer |
| Ngôn ngữ CSDL | T-SQL, Unicode (`NVARCHAR`) |
| Ứng dụng web | Node.js, Express.js |
| Kết nối web – SQL Server | `mssql` |
| Cấu hình ứng dụng | `dotenv` |
| Công cụ | SSMS, VS Code, `sqlcmd`, Git, GitHub |

**Yêu cầu đề nghị:** Windows 10/11, SQL Server 2022 (hoặc phiên bản tương thích đã kiểm thử), SSMS, Node.js 20 LTS trở lên và Git.

---

## 3. Kiến trúc cơ sở dữ liệu

### 3.1. Mô hình dữ liệu

Cơ sở dữ liệu gồm **16 bảng chính**, chia thành 4 nhóm nghiệp vụ:

| Nhóm | Các bảng |
|---|---|
| Hội viên | `HOIVIEN`, `DANGKYGOI`, `CHECKIN`, `LICHHENPT` |
| Bán hàng | `HOADON`, `CHITIETBANHANG`, `SANPHAM`, `TONKHO` |
| Chi nhánh & danh mục | `CHINHANH`, `CHINHANH_TIENICH`, `GOIDICHVU`, `GOIPT` |
| Nhân sự | `NHANVIEN`, `HLV`, `QUANLYCN`, `CONGTAC` |

Thiết kế theo dõi **38 ràng buộc nghiệp vụ (RB01–RB38)**, bao phủ định danh hội viên, hạng thành viên, tồn kho, hóa đơn, lịch PT, check-in/out và nhân sự.

### 3.2. Các đối tượng CSDL chính

| Loại | Số lượng | Thành phần tiêu biểu |
|---|---:|---|
| Stored Procedure | 5 | `sp_LapHoaDon`, `sp_ThanhToanHoaDon`, `sp_DatLichPT`, `sp_CheckIn`, `sp_CheckOut` |
| Function (inline TVF) | 2 | `fn_KiemTraQuyenCheckIn`, `fn_LayChiNhanhTheoThoiDiem` |
| Trigger | 1 | `trg_LICHHENPT_KhongTrungLich` |
| View | 4 | `vw_HoVien_GoiHieuLich`, `vw_HoaDon_ThanhToan`, `vw_Checkin_Stats`, `vw_LichSuCongTac` |
| Sequence | 3 | `Seq_MaHD`, `Seq_MaDKG`, `Seq_MaLH` |
| Table-Valued Parameter | 1 | `TTp_ChiTietHoaDon` |

### 3.3. Index và phân vùng

- Thiết kế gồm 48 index: 15 clustered primary key, 1 nonclustered primary key cho `CHECKIN`, 27 nonclustered và 5 filtered index.
- Bảng `CHECKIN` được partition theo `TGVao`, sử dụng `PF_CheckIn_ByMonth` và `PS_CheckIn_ByMonth` (RANGE RIGHT, 14 partition theo thiết kế).
- Các index trọng tâm của `CHECKIN` gồm khóa chính nonclustered, clustered index phân vùng theo thời gian và unique index theo hội viên/thời điểm vào.

---

## 4. Cấu trúc thư mục

```text
FitLifeHub_Database_Project/
├── app/                         # Ứng dụng web Node.js/Express
├── docs/                        # Đề cương và tài liệu thiết kế
├── sql/
│   ├── 00_Database/             # Tạo database
│   ├── 01_Tables/                # Tạo bảng
│   ├── 02_Constraints/           # PK, FK, CHECK, DEFAULT, UNIQUE
│   ├── 03_Indexes_Partitions/    # Index và partition
│   ├── 04_Procedures_Functions_Triggers/
│   ├── 06_Data/                  # Dữ liệu mẫu
│   ├── 06_Query_Scenarios/       # Các kịch bản truy vấn
│   ├── 07_Benchmarks/            # Bộ đo hiệu năng
│   └── 08_Tests/                 # Functional, concurrency, performance tests
├── reports/                      # Báo cáo thiết kế và thực thi
├── results/                      # Log, kết quả benchmark, execution plan, ảnh
├── resources/                    # Sơ đồ và dữ liệu tham khảo
└── README.md
```

Tên hoặc vị trí một số thư mục test có thể thay đổi theo phiên bản repository; hãy ưu tiên kiểm tra trực tiếp các thư mục `sql/08_Tests/` và `tests/` trước khi chạy test.

---

## 5. Hướng dẫn triển khai cơ sở dữ liệu

### 5.1. Chuẩn bị SQL Server

1. Cài đặt và khởi động SQL Server.
2. Mở SSMS, kết nối tới đúng SQL Server instance trên máy.
3. Tải hoặc clone toàn bộ repository về máy.
4. Mở các script trong thư mục `sql/` bằng SSMS hoặc chạy bằng `sqlcmd`.

### 5.2. Thứ tự triển khai lần đầu

Chạy các script theo thứ tự phụ thuộc dưới đây:

| Bước | Script | Mục đích |
|---:|---|---|
| 1 | `sql/00_Database/00_CreateDatabase.sql` | Tạo database `FitLifeHub` |
| 2 | `sql/03_Indexes_Partitions/01_Partitioning_CheckIn.sql` | Tạo cấu trúc partition cho `CHECKIN` |
| 3 | `sql/01_Tables/02_CreateTables.sql` | Tạo 16 bảng |
| 4 | `sql/02_Constraints/03_Constraints.sql` | Tạo các ràng buộc |
| 5 | `sql/03_Indexes_Partitions/04_Indexes.sql` | Tạo index |
| 6 | `sql/03_Indexes_Partitions/05_VerifySchema.sql` | Kiểm tra cấu trúc |
| 7 | `sql/06_Data/01_SeedReferenceData.sql` | Nạp dữ liệu tham chiếu/mẫu |
| 8 | Các script trong `sql/04_Procedures_Functions_Triggers/` | Tạo procedure, function, trigger, view và sequence |

Trong SSMS, chọn **New Query**, mở từng file và thực thi theo thứ tự trên. Đọc kết quả từng bước và xử lý lỗi trước khi chuyển sang bước tiếp theo.

**Có thể chạy bằng `sqlcmd`** (PowerShell). Thay `YOUR_SQL_SERVER` bằng tên server/instance trên máy đang triển khai:

```powershell
$server = "YOUR_SQL_SERVER"

sqlcmd -S $server -E -C -b -f 65001 -i "sql\00_Database\00_CreateDatabase.sql"
sqlcmd -S $server -E -C -b -f 65001 -i "sql\03_Indexes_Partitions\01_Partitioning_CheckIn.sql"
sqlcmd -S $server -E -C -b -f 65001 -i "sql\01_Tables\02_CreateTables.sql"
sqlcmd -S $server -E -C -b -f 65001 -i "sql\02_Constraints\03_Constraints.sql"
sqlcmd -S $server -E -C -b -f 65001 -i "sql\03_Indexes_Partitions\04_Indexes.sql"
sqlcmd -S $server -E -C -b -f 65001 -i "sql\03_Indexes_Partitions\05_VerifySchema.sql"
sqlcmd -S $server -E -C -b -f 65001 -i "sql\06_Data\01_SeedReferenceData.sql"
```

Lệnh trên sử dụng Windows Authentication (`-E`). Nếu môi trường dùng SQL Server Authentication, hãy chọn phương thức đăng nhập phù hợp và không ghi mật khẩu trực tiếp vào README hoặc Git.

### 5.3. Lưu ý khi triển khai

- `03_Constraints.sql` được thiết kế để chạy lần đầu; không chạy lặp nếu script không hỗ trợ tạo lại object.
- Các script programmable object sử dụng `CREATE OR ALTER` có thể được triển khai lại an toàn theo thiết kế.
- Script seed có cơ chế chống nạp trùng theo thiết kế; vẫn cần kiểm tra nội dung script trước khi chạy lại.
- Không chạy `99_Reset_DevOnly.sql` trên database có dữ liệu cần giữ lại.
- Các tác vụ benchmark sử dụng database riêng `FitLifeHub_Benchmark`, không phải database vận hành `FitLifeHub`.

### 5.4. Cấu hình tài khoản cho ứng dụng web

Ứng dụng web cần một SQL Server login được ánh xạ tới database user trong `FitLifeHub`. Cấu hình hiện dùng tên đăng nhập `fitlife_app`.

Đảm bảo tài khoản đã được tạo, được cấp quyền cần thiết trên các bảng/view và stored procedure mà ứng dụng sử dụng. Mật khẩu phải được cấu hình riêng trên từng máy; **không đưa mật khẩu thật vào README hoặc repository**.

---

## 6. Cài đặt và chạy ứng dụng web

Ứng dụng web nằm trong thư mục `app/`. Các bước dưới đây dành cho máy Windows đã cài Node.js và đã triển khai database theo Mục 5.

### 6.1. Cài đặt thư viện

Mở PowerShell tại thư mục gốc repository:

```powershell
cd app
npm install
```

### 6.2. Tạo cấu hình môi trường

Tạo file `.env` từ file mẫu:

```powershell
Copy-Item .env.example .env
```

Mở `app/.env` và điền thông tin kết nối SQL Server theo các biến được khai báo trong `.env.example`. Kiểm tra kỹ server/instance, database (`FitLifeHub`), username và password. Không chia sẻ hoặc commit file `.env`.

### 6.3. Kiểm tra kết nối database

Tại thư mục `app`, chạy:

```powershell
npm run test:db
```

Lệnh này chạy script `src/testConnection.js` để kiểm tra kết nối và các thao tác database được định nghĩa trong bài test. Chỉ tiếp tục khi kết quả kiểm tra thành công.

### 6.4. Khởi động website

```powershell
npm run dev
```

Khi terminal hiển thị thông báo tương tự:

```text
FitLife Hub Web dang chay tai http://localhost:3000
```

mở trình duyệt và truy cập:

**http://localhost:3000**

Giữ terminal đang chạy trong suốt thời gian sử dụng website. Nhấn `Ctrl + C` trong terminal để dừng server.

> Nếu website không kết nối được database, hãy kiểm tra SQL Server đang chạy, cấu hình trong `app/.env`, quyền của `fitlife_app` và việc triển khai các stored procedure/bảng mà ứng dụng gọi.

---

## 7. Kiểm thử

### 7.1. Functional test

Các bộ kiểm thử chức năng tập trung vào những nghiệp vụ chính:

- Lập hóa đơn và thanh toán hóa đơn.
- Đặt lịch PT.
- Check-in/check-out và các function/trigger liên quan.

Các file test được lưu trong `sql/08_Tests/` hoặc thư mục `tests/` tùy phiên bản repository. Mở file test tương ứng và kiểm tra nội dung trước khi thực thi. Một số test có thể thêm, sửa hoặc rollback dữ liệu; nên chạy trên database kiểm thử.

### 7.2. Concurrency test

Các kịch bản đồng thời được thiết kế để kiểm tra:

- Hai yêu cầu đặt cùng lịch PT.
- Gửi thanh toán hóa đơn lặp.
- Nhiều giao dịch cùng cập nhật tồn kho.
- Nhiều yêu cầu check-in xảy ra đồng thời.

Các test cần thiết lập nhiều session SQL Server và thực hiện đúng hướng dẫn trong từng file test.

### 7.3. Kiểm tra thao tác tạo hóa đơn từ website

1. Khởi động web và đăng nhập nếu hệ thống yêu cầu.
2. Tạo một hóa đơn bằng dữ liệu hội viên/sản phẩm hợp lệ.
3. Ghi nhận mã hóa đơn hiển thị trên website.
4. Kiểm tra `dbo.HOADON` và `dbo.CHITIETBANHANG` trong database `FitLifeHub`.
5. Đối chiếu mã hóa đơn, tổng tiền và chi tiết sản phẩm để xác nhận dữ liệu đã được lưu.

Ví dụ truy vấn kiểm tra:

```sql
USE FitLifeHub;
GO

SELECT TOP (20) *
FROM dbo.HOADON
ORDER BY MaHD DESC;

SELECT TOP (50) *
FROM dbo.CHITIETBANHANG
ORDER BY MaCTBH DESC;
```

Tên cột sắp xếp có thể khác nếu schema thực tế thay đổi; đối chiếu với Data Dictionary khi cần.

---

## 8. Benchmark hiệu năng

Benchmark được thiết kế để đo tác động của index, partition và bảo trì dữ liệu. **Chạy benchmark trên database riêng `FitLifeHub_Benchmark`**, không chạy thao tác benchmark phá hủy trên database chính.

Dữ liệu benchmark theo thiết kế bao gồm:

| Bảng | Quy mô mục tiêu |
|---|---:|
| `CHECKIN` | 1.000.000 dòng |
| `CHECKIN_KhongPartition` | 1.000.000 dòng |
| `CHITIETBANHANG` | 240.000 dòng |
| `HOADON` | 120.000 dòng |
| `HOIVIEN` | 100.000 dòng |
| `DANGKYGOI` | 80.000 dòng |

Các bộ benchmark bao gồm đo truy vấn có/không có index, có/không partition, kiểm tra partition elimination và thao tác bảo trì partition. Chi tiết lệnh chạy, kết quả đo và phân tích nằm trong:

- `sql/07_Benchmarks/`
- `reports/Physical_Design/`
- `results/Benchmark_Results/`
- `results/Execution_Plans/`

Chỉ chạy script tạo dữ liệu hoặc xóa database benchmark khi đã kiểm tra đúng tên database đích và hiểu tác động của script.

---

## 9. Tài liệu thiết kế và kết quả

Các tài liệu quan trọng nằm trong `docs/`:

| Tài liệu | Nội dung |
|---|---|
| `DeCuong_DoAn.md` | Đề cương đồ án |
| `ThietKeMucQuanNiem.md` | Thiết kế mức quan niệm |
| `ThietKeMucLogic.md` | Thiết kế mức logic |
| `Physical_Design_Specification.md` | Đặc tả thiết kế vật lý |
| `Physical_Data_Dictionary.md` | Từ điển dữ liệu |
| `Physical_Constraint_Design.md` | Thiết kế ràng buộc |
| `Physical_Index_Design.md` | Thiết kế index |
| `Physical_Partition_Design.md` | Thiết kế partition |
| `Programmability_Design.md` | Đặc tả các đối tượng programmable |
| `Transaction_Concurrency_Design.md` | Giao dịch và xử lý đồng thời |
| `Functional_Test_Strategy.md` | Chiến lược kiểm thử |
| `Concurrency_Test_Plan.md` | Kế hoạch kiểm thử đồng thời |
| `Performance_Benchmark_Plan.md` | Kế hoạch benchmark |

Báo cáo và bằng chứng triển khai được lưu trong `reports/` và `results/`.

---

## 10. Cộng tác GitHub

Dự án sử dụng Git để quản lý mã nguồn. Quy trình khuyến nghị:

1. Tạo branch cho chức năng hoặc lỗi cần xử lý.
2. Thực hiện thay đổi và kiểm thử cục bộ.
3. Commit với thông điệp ngắn, mô tả đúng nội dung, ví dụ: `feat(sp): add invoice procedure`.
4. Push branch lên GitHub và tạo Pull Request.
5. Review thay đổi trước khi merge vào branch tích hợp/chính.

Không commit file `.env`, mật khẩu, dữ liệu cá nhân hoặc thông tin kết nối nhạy cảm.

---

## 11. Thành viên nhóm

| MSSV | Họ tên | Vai trò / Phạm vi chính |
|---|---|---|
| 24127064 | Lương Minh Khôi | Hội viên: `HOIVIEN`, `DANGKYGOI`, `CHECKIN`, `LICHHENPT` |
| 24127116 | Phạm Lâm Quyền | Nhóm trưởng; bán hàng: `HOADON`, `CHITIETBANHANG`, `SANPHAM`, `TONKHO` |
| 24127339 | Trần Nhật Đăng | Chi nhánh và danh mục: `CHINHANH`, `CHINHANH_TIENICH`, `GOIDICHVU`, `GOIPT` |
| 24127354 | Phan Ngọc Duy | Nhân sự: `NHANVIEN`, `HLV`, `QUANLYCN`, `CONGTAC` |

---

## 12. Thông tin dự án

- **Học phần:** CSC12002 – Cơ sở dữ liệu nâng cao
- **Mã đồ án:** 2627.ADB.01
- **Nhóm:** 02
- **Đơn vị:** Trường Đại học Khoa học Tự nhiên – ĐHQG TP.HCM
- **Database chính:** `FitLifeHub`
- **Database benchmark:** `FitLifeHub_Benchmark`
- **Địa chỉ web mặc định (local):** http://localhost:3000

