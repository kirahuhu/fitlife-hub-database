# FitLife Hub – Phân công tuần cuối (17/12 → 27/12/2026)

Nhóm 02 · CSC12002 · Repo: `kirahuhu/fitlife-hub-database`

## Mốc thời gian (theo phancong.pdf)

| Ngày | Mốc |
|---|---|
| **T7 19/12** | Duy chốt công nghệ web, báo nhóm |
| **T3 22/12** | Đăng test xong toàn bộ SQL |
| **T4 23/12** | Quyền xong các RB còn treo |
| **T5 24/12** | Có ảnh benchmark + execution plan |
| **T6 25/12** | Web xong |
| **T7 26/12** | Báo cáo xong bản đầy đủ |
| **CN 27/12 (tối)** | Rà soát lần cuối → nộp Moodle |

## Đã làm xong (17/12)

Đã sửa 9 lỗi SQL và merge PR #1 vào `main`. Chi tiết xem `reports/Final_Report/Bugfix_Report.md`. Tóm tắt:
- Hạn gói tính theo **ngày** (`ThoiHan` = 30/90/180/365 ngày), trước đây tính nhầm theo tháng.
- RB24: mua thêm gói cùng loại khi gói cũ còn hạn thì gói mới **bắt đầu từ ngày hết hạn cũ + 1**.
- RB32: check-in kiểm tra chi nhánh có cung cấp tiện ích của gói không.
- RB27: đặt lịch PT kiểm tra PT có công tác tại chi nhánh đó, chi nhánh đang hoạt động, buổi tập kết thúc trước giờ đóng cửa.
- RB35: log check-in không được xóa, `TGRa` chỉ ghi một lần.
- Không trừ kho 2 lần khi thanh toán.

> ⚠️ **Ai làm web chú ý:** `fn_KiemTraQuyenCheckIn` giờ nhận **3 tham số** `(@MaHV, @MaCN, @ThoiDiem)` và trả về `HasRight, MaDKG, MaGoi, LyDo`.

**Mọi người `git pull` trước khi làm.** Làm trên nhánh riêng, mở PR vào `main`, không push thẳng.

## Cách dựng DB trên máy (ai cũng cần)

SQL Server 2022 trở lên. Chạy lần lượt (thư mục gốc repo):

```powershell
$files = @(
 "sql/00_Database/00_CreateDatabase.sql",
 "sql/03_Indexes_Partitions/01_Partitioning_CheckIn.sql",
 "sql/01_Tables/02_CreateTables.sql",
 "sql/02_Constraints/03_Constraints.sql",
 "sql/03_Indexes_Partitions/04_Indexes.sql",
 "sql/03_Indexes_Partitions/05_VerifySchema.sql",
 "sql/06_Data/01_SeedReferenceData.sql",
 "sql/04_Procedures_Functions_Triggers/01_TTp_ChiTietHoaDon.sql",
 "sql/04_Procedures_Functions_Triggers/02_Seq_MaHD.sql",
 "sql/04_Procedures_Functions_Triggers/03_sp_LapHoaDon.sql",
 "sql/04_Procedures_Functions_Triggers/04_Sequences_Extra.sql",
 "sql/04_Procedures_Functions_Triggers/05_sp_ThanhToanHoaDon.sql",
 "sql/04_Procedures_Functions_Triggers/06_sp_DatLichPT.sql",
 "sql/04_Procedures_Functions_Triggers/09_functions.sql",
 "sql/04_Procedures_Functions_Triggers/10_sp_CheckIn.sql",
 "sql/04_Procedures_Functions_Triggers/11_sp_CheckOut.sql",
 "sql/04_Procedures_Functions_Triggers/12_trg_LICHHENPT_KhongTrungLich.sql",
 "sql/04_Procedures_Functions_Triggers/13_views.sql"
)
foreach ($f in $files) { sqlcmd -S localhost -E -C -b -f 65001 -i $f; if ($LASTEXITCODE) { "LOI: $f"; break } }
```

Đổi `-S localhost` thành tên instance của bạn nếu khác (VD `.\SQLEXPRESS`). Đây đúng là 18 file và đúng thứ tự đã chạy thành công ngày 17/12.

> Các trigger 14–19 và SP 21–23 **chưa nằm trong luồng deploy** (đang chờ quyết định, xem Task 9). Không deploy trigger `14_trg_HOADON_ThanhToan.sql` chung với `sp_ThanhToanHoaDon` vì điểm loyalty sẽ bị cộng 2 lần.

---

## 1. Duy – Web (lead)

### Task 1 · Chốt công nghệ + khung kết nối SQL Server — **T7 19/12**
- [ ] Chọn stack (VD: Node/Express, ASP.NET hoặc Python/Flask), driver SQL Server, cách gọi stored procedure có tham số và TVP.
- [ ] Tạo thư mục `app/`, có README cách chạy và file cấu hình chuỗi kết nối mẫu (không commit mật khẩu).
- [ ] Gọi thử được 1 SP (VD `sp_CheckIn`) và hiện lỗi SQL (mã 5xxxx) ra màn hình.
- [ ] Nhắn nhóm cách clone + chạy web.

### Task 2 · Màn hình nghiệp vụ chính — **T6 25/12**
- [ ] Tra cứu hội viên (theo mã / SĐT / tên).
- [ ] Check-in / check-out: gọi `sp_CheckIn`, `sp_CheckOut`; hiển thị `LyDo` khi bị từ chối.
- [ ] Lập hóa đơn (`sp_LapHoaDon`, truyền TVP `TTp_ChiTietHoaDon`) → thanh toán (`sp_ThanhToanHoaDon`).
- [ ] Sau thanh toán hiển thị gói đã kích hoạt (ngày bắt đầu, ngày hết hạn) và điểm loyalty.

**Xong khi:** chạy demo được UC check-in và UC mua gói + thanh toán từ đầu đến cuối trên DB sạch.

## 2. Khôi – Báo cáo (100%) + Web (30%)

### Task 3 · Web: đặt lịch PT + báo cáo — **T6 25/12** (Quyền, Đăng hỗ trợ)
- [ ] Đặt lịch PT qua `sp_DatLichPT`; hiện lỗi trùng lịch, PT không công tác ở chi nhánh, quá giờ đóng cửa.
- [ ] Demo chống overbooking: 2 tab cùng đặt 1 khung giờ của 1 PT thì chỉ 1 tab thành công.
- [ ] Báo cáo doanh thu theo chi nhánh/tháng và hiệu suất PT (dùng view trong `13_views.sql` / `Scenario_10_ThongKe_BaoCao.sql`).
- [ ] Theo khung Duy dựng ở Task 1.

### Task 4 · Báo cáo tổng kết — **T7 26/12**
- [ ] Gom thiết kế quan niệm, logic, vật lý từ `docs/` và `reports/`.
- [ ] Phần vật lý: index, partition CHECKIN, SP/trigger, xử lý đồng thời, **kèm ảnh và execution plan Đăng gửi** (có/không giải pháp).
- [ ] Mục lỗi đã sửa lấy từ `reports/Final_Report/Bugfix_Report.md`.
- [ ] Phần web: ảnh màn hình từ Duy.
- [ ] Bảng phân công + tự đánh giá.
- [ ] **Sửa chỗ mâu thuẫn trong tài liệu cũ:** `FINAL_PROGRESS_REPORT.md` ghi "chưa chạy", `Execution_Report.md` ghi "đã PASS"; Benchmark Report ghi "Not measured" nhưng `results/Benchmark/Benchmark_Raw.txt` đã có số đo. Báo cáo cuối dùng số liệu thật.

## 3. Đăng – Test + Benchmark

### Task 5 · Chạy toàn bộ test chức năng & ràng buộc — **T3 22/12**
- [ ] Dựng DB sạch theo mục "Cách dựng DB".
- [ ] `tests/Functional/*` (5 file): mong đợi `FINAL PASS`. Riêng `Test_Bugfix_20261217.sql` phải chạy **từ trong `tests/Functional`** vì có dùng `:r`.
- [ ] `tests/Constraints/Test_Constraints_BusinessRules.sql`.
- [ ] Lưu log vào `results/Logs/`; lỗi nào thì mở issue / nhắn nhóm.

### Task 6 · Chạy 10 kịch bản sử dụng — **T3 22/12**
- [ ] `sql/06_Query_Scenarios/Scenario_01..10`. Chụp kết quả cho báo cáo, ghi lỗi nếu có.

### Task 7 · Đồng thời + tải — **T3 22/12**
- [ ] `tests/Concurrency/*` (4 case: CheckIn, PT overbooking, Payment, Stock): mở 2 cửa sổ SSMS chạy song song theo hướng dẫn trong file, chụp màn hình cả 2 phiên.
- [ ] `tests/Performance/LoadTest_10k_CheckIn.sql`.

### Task 8 · Benchmark + execution plan — **T5 24/12** (Quyền hỗ trợ)
- [ ] `sql/07_Benchmarks/01 → 05`: tạo perf data (đủ yêu cầu ≥ 70k dòng), validate, chạy truy vấn.
- [ ] Mỗi giải pháp (index, partition CHECKIN) cần **ảnh execution plan + `SET STATISTICS IO/TIME`, có và không có giải pháp**.
- [ ] Lưu vào `results/Execution_Plans/` (`.sqlplan` + ảnh) và `results/Screenshots/`, gửi Khôi.
- [ ] Đo lại truy vấn từng bị bất thường (34872 ms elapsed, 47 ms CPU) trong `Benchmark_Raw.txt`.
- [ ] Chạy `99_Cleanup_PerfData.sql` khi xong.

## 4. Quyền – SQL

### Task 9 · Các RB còn treo — **T4 23/12**
- [x] **RB06:** ngưỡng điểm lên hạng thành viên chưa được định nghĩa. Lấy theo tài liệu nghiệp vụ, **không tự đặt nghiệp vụ mới**.
- [x] **RB29/RB30/RB38:** `21_sp_HuyLichPT`, `22_sp_XacNhanHoanTap`, `23_sp_DieuChuyenNV` chưa deploy và chưa có test. Cần deploy, viết test, thêm vào thứ tự deploy.
- [x] **RB16, RB10:** kiểm tra lại đã được ràng buộc đủ chưa.
- [x] Mỗi phần có test `FINAL PASS`, mở PR.

> Nguyên tắc chung: **không sửa bảng nghiệp vụ RB01–RB38 và tài liệu trong `docs/`**. Code sai thì sửa code cho khớp RB.

## 5. Cả nhóm

### Task 10 · Rà soát + nộp — **CN 27/12**
- [ ] T7–CN: mỗi người đọc chéo báo cáo, chạy thử web trên máy mình.
- [ ] Dựng DB sạch → chạy web demo 1 lượt.
- [ ] Đóng gói theo yêu cầu môn (code SQL, web, báo cáo PDF) → nộp Moodle tối CN.

---
Gặp lỗi thì nhắn nhóm kèm **tên file + mã lỗi + ảnh chụp**.
