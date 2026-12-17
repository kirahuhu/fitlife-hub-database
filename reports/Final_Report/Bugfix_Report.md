# Báo cáo sửa lỗi SQL — 2026-12-17

Phạm vi: chỉ sửa code SQL cho khớp với bảng nghiệp vụ RB01–RB38 (ThietKeMucLogic). **Không** thay đổi RB, lược đồ 16 bảng hay tài liệu gốc trong `docs/`.

Môi trường kiểm chứng: SQL Server 2025 Developer (17.0.1000.7), database `FitLifeHub` deploy mới từ đầu theo đúng thứ tự trong README (18 bước, tất cả EXIT 0).

## 1. Các lỗi đã sửa

| # | File | Lỗi | Ảnh hưởng | Cách sửa | RB |
|---|------|-----|-----------|----------|----|
| 1 | `05_sp_ThanhToanHoaDon.sql` | `NgayHetHan = DATEADD(MONTH, ThoiHan, NgayBD)` trong khi `ThoiHan` tính theo **ngày** (30/90/180/365) | Gói Gym 30 ngày thành 30 tháng (2,5 năm); gói 365 ngày thành 30 năm | `DATEADD(DAY, ...)` | RB09, RB23 |
| 2 | `05_sp_ThanhToanHoaDon.sql` | Chưa xử lý nối tiếp gói cùng loại | Hai gói cùng loại chồng thời gian | Gói mới bắt đầu = `NgayHetHan` gói cũ còn hạn cùng `LoaiGoi` + 1 ngày | RB24 |
| 3 | `14_trg_HOADON_ThanhToan.sql` (tùy chọn) | Cùng lỗi MONTH như #1 | Như #1 | `DATEADD(DAY, ...)` | RB23 |
| 4 | `16_trg_HOADON_DaTruKho.sql` (tùy chọn) | Trigger tự trừ kho khi `DaTruKho` 0→1, trong khi SP đã trừ kho trước đó | **Trừ kho 2 lần** nếu deploy cùng SP (vi phạm chính RB15) | Viết lại thành lớp bảo vệ, không cập nhật TONKHO: chặn reset `DaTruKho`, chặn `DaTruKho=1` khi chưa thanh toán, chặn chuyển trạng thái ngược (RB19), chặn sửa hóa đơn đã thanh toán (RB20) | RB15, RB19, RB20 |
| 5 | `17_trg_CHECKIN_BatDau.sql` (tùy chọn) | So `TienIch = LoaiGoi`; miền TienIch là `'PT'`, miền LoaiGoi là `'PT 1-1'` | Mọi hội viên gói PT 1-1 bị từ chối check-in | Ánh xạ `'PT 1-1'` → `'PT'` | RB32 |
| 6 | `10_sp_CheckIn.sql` | Dùng `SCOPE_IDENTITY()` | Trả `MaCheckIn = NULL` khi có INSTEAD OF trigger 17 | Lấy theo khóa ứng viên `(MaHV, TGVao)` | RB33 |
| 7 | `18_trg_CHECKIN_KhongSuaLog.sql` (tùy chọn) | `IF EXISTS (SELECT 1 FROM deleted)` để nhận diện DELETE, nhưng với UPDATE bảng `deleted` cũng có dòng | **Chặn mọi check-out** | DELETE = có `deleted` và không có `inserted`; bổ sung chặn sửa `TGRa` lần 2 | RB34, RB35 |
| 8 | `09_functions.sql` — `fn_KiemTraQuyenCheckIn` | Không có tham số chi nhánh | Hội viên được vào chi nhánh không cung cấp dịch vụ của gói (RB32 ghi COMPLETE nhưng chưa làm) | Thêm `@MaCN`; kiểm tra `CHINHANH_TIENICH` đang cung cấp; viết lại bằng 1 `OUTER APPLY TOP(1)` thay 4 subquery lặp | RB32 |
| 9 | `06_sp_DatLichPT.sql` | Không kiểm tra CONGTAC (RB27 ghi COMPLETE nhưng chưa làm); không kiểm tra trạng thái chi nhánh; chỉ kiểm tra giờ bắt đầu | Đặt được lịch cho PT không công tác tại chi nhánh; đặt lịch ở chi nhánh tạm ngưng; buổi tập kéo dài quá giờ đóng cửa | Thêm lỗi 53011 (CN không hoạt động), 53012 (PT không có CONGTAC tại CN vào ngày tập); kiểm tra cả giờ kết thúc buổi ≤ `GioDong` | RB26, RB27 |

**Đổi chữ ký hàm:** `fn_KiemTraQuyenCheckIn(@MaHV, @MaCN, @ThoiDiem)` (thêm `@MaCN` ở giữa; truyền `NULL` để bỏ qua kiểm tra chi nhánh). Đã cập nhật mọi nơi gọi: `10_sp_CheckIn.sql`, `Scenario_08`, `07_Benchmarks/04`, `05`, test check-in. **Web gọi hàm này phải truyền 3 tham số.**

## 2. Test đã cập nhật

- `Test_sp_ThanhToanHoaDon.sql` Case 6: assert ngày hết hạn theo `DAY` (test cũ viết khớp với lỗi MONTH).
- `Test_sp_DatLichPT.sql`: Case 3 đổi PT `NV0002` → `NV0013` (NV0002 công tác ở CN002 theo seed); thêm Case 3b (RB27 → 53012) và Case 3c (kết thúc sau giờ đóng cửa → 53007).
- `Test_CheckIn_Functions_Trigger.sql`: gọi hàm với `N'CN001'`.
- **Mới:** `tests/Functional/Test_Bugfix_20261217.sql` kiểm chứng B1–B6 (kể cả 3 trigger tùy chọn), chạy trong transaction và ROLLBACK toàn bộ.

## 3. Kết quả chạy thực tế

| Test | Kết quả |
|------|---------|
| Deploy 18 script (00 → 13_views) | EXIT 0 tất cả |
| `Test_sp_LapHoaDon.sql` | FINAL PASS 15/15 |
| `Test_sp_ThanhToanHoaDon.sql` | FINAL PASS 8/8 |
| `Test_sp_DatLichPT.sql` | FINAL PASS (7 case cũ + 3b, 3c) |
| `Test_CheckIn_Functions_Trigger.sql` | FINAL PASS |
| `Test_Bugfix_20261217.sql` | FINAL PASS B1, B2, B3, B4, B4b, B5, B6a, B6b, B6c |

Lệnh chạy (từ thư mục gốc repo; riêng `Test_Bugfix` chạy từ `tests/Functional` vì dùng `:r` đường dẫn tương đối):

```bash
sqlcmd -S localhost -E -C -b -f 65001 -i tests/Functional/Test_sp_LapHoaDon.sql
cd tests/Functional && sqlcmd -S localhost -E -C -b -f 65001 -i Test_Bugfix_20261217.sql
```

## 4. Lưu ý kỹ thuật

- Lỗi `THROW` bên trong trigger làm transaction thành *doomed* (XACT_STATE = -1) vì trong trigger XACT_ABORT mặc định ON. Case âm nào kiểm tra trigger phải là thao tác cuối của transaction.
- Trigger 14 **không** được deploy cùng `sp_ThanhToanHoaDon` (sẽ cộng điểm/chi tiêu 2 lần). Trigger 16, 17, 18 sau khi sửa deploy cùng SP được.
- Trigger 17 có điều kiện `TGVao ≤ now + 5 phút`: các test cũ dùng ngày tương lai (2026-12-20/31) sẽ lỗi 58005 nếu deploy trigger 17.
- `trg_LICHHENPT_KhongTrungLich` vẫn giả định 60 phút/buổi (chưa có cột thời lượng).

## 5. Còn tồn đọng (chưa sửa trong đợt này)

- RB06: chưa có ngưỡng Silver/Gold/Platinum nên `HangTV` chưa được xét lại (cần nhóm chốt ngưỡng).
- RB10 (trigger GOIPT, đang ở `optional_pending_approval/`), RB16 (cảnh báo tồn thấp), RB29/RB30/RB38 (SP 21/22/23 đã viết nhưng chưa deploy/test).
- Các tài liệu `docs/Physical_Design_Traceability_Matrix.md`, `FINAL_PROGRESS_REPORT.md`, `Physical_Design_Benchmark_Report.md` còn ghi trạng thái cũ, mâu thuẫn nhau; khi viết báo cáo cuối dùng báo cáo này làm nguồn đúng cho RB24/26/27/32/35.
