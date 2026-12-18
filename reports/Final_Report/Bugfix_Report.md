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

---

# Đợt 2 — tối 2026-12-17: chạy toàn bộ test, kịch bản, đồng thời, tải

## 6. Lỗi sửa thêm trong đợt 2

| # | File | Lỗi | Bằng chứng | Cách sửa | RB |
|---|------|-----|------------|----------|----|
| 10 | `09_functions.sql` — `fn_KiemTraQuyenCheckIn` | `NgayHetHan > ngày check-in`: chặn mất **ngày cuối** của gói | RB32: `NgayBD ≤ TGVao ≤ NgayHetHan` | `NgayHetHan >= ...` | RB32 |
| 11 | `06_sp_DatLichPT.sql` | `NgayHetHan <= ngày tập` → từ chối đặt lịch trong ngày hết hạn | RB26: `≤ NgayHetHan` | `NgayHetHan < ngày tập` mới từ chối | RB26 |
| 12 | `17_trg_CHECKIN_BatDau.sql` (tùy chọn) | Như #10 | | `>=` | RB32 |
| 13 | `05_sp_ThanhToanHoaDon.sql` | Đọc hóa đơn không khóa; thiết kế (`Transaction_Concurrency_Design.md` §117–120) yêu cầu `UPDLOCK` | CC02: 10 phiên cùng thanh toán 1 HĐ → 9 phiên **lỗi 52007** thay vì trả về êm | `FROM dbo.HOADON WITH (UPDLOCK, ROWLOCK)`: phiên sau chờ rồi early return | RB15, RB19 |
| 14 | `05_sp_ThanhToanHoaDon.sql` | Kiểm tra tồn kho không khóa dòng TONKHO | CC03: tồn 5, 10 HĐ khác nhau mỗi HĐ cần 5 → 4 phiên lọt kiểm tra, bị **CHECK constraint (547)** chặn lúc trừ kho | `LEFT JOIN dbo.TONKHO t WITH (UPDLOCK, ROWLOCK)` → phiên sau nhận đúng **52006** | RB13, RB14, RB15 |
| 15 | `10_sp_CheckIn.sql` | Không khóa gì giữa bước kiểm tra "đang có lượt chưa ra" và INSERT | CC04 (30 phiên, code cũ): hội viên có **2** rồi **9** lượt check-in cùng mở | `sp_getapplock` theo `CHECKIN_<MaHV>` (giống `sp_DatLichPT`), lỗi mới 54003 khi timeout | RB32, RB33 |

## 7. Lỗi trong script test / kịch bản (đã sửa, không đổi nghiệp vụ)

- `tests/Constraints/Test_Constraints_BusinessRules.sql`: `THROW 50000, N'...' + @TestName, 1` sai cú pháp (THROW không nhận biểu thức) → gán vào biến trước.
- `sql/06_Query_Scenarios/Scenario_05..08`: chưa từng chạy thông. Dùng biến qua `GO`, truyền `SYSDATETIME()` thẳng vào tham số SP, truyền subquery vào TVP, ghi cứng `HD00000001..04`, `sp_CheckOut` gọi sai tham số, HV0001 trong seed là "Ngưng hoạt động", PT NV0002 không công tác CN001. Đã viết lại để tự chạy được từ đầu đến cuối (giữ nguyên các case, thêm case âm 6.4b, 7.6a–c, 8.6a–b). **Các script này ghi dữ liệu thật** → chạy trên DB dev, backup trước.
- `tests/Concurrency/*.sql` (4 file): chỉ là hướng dẫn chạy tay 2 cửa sổ SSMS, setup sai (DKG tạo 2 lần, `DATEADD(MONTH, 30)`), TC-CONC-03 thiết kế sai (2 phiên cùng 1 HĐ thì phiên B chỉ early return, không bao giờ ra 52006). Giữ nguyên file cũ, thêm bộ chạy tự động `tests/Concurrency/Auto/`.
- `tests/Performance/LoadTest_10k_CheckIn.sql`: `HV_LOAD_001` dài 11 ký tự > `CHAR(10)`; mỗi kết nối check-in 100 lần không check-out nên 99 lần bị 54002. Giữ file cũ, thêm bộ chạy tự động `tests/Performance/Auto/`.
- `Test_Bugfix_20261217.sql`: thêm B7 (dùng được gói trong ngày hết hạn, hôm sau bị từ chối).
- **Lưu ý khi chạy bằng sqlcmd:** phải thêm `-I` (bật QUOTED_IDENTIFIER), nếu không mọi INSERT/UPDATE vào bảng có filtered index lỗi 1934. SSMS bật sẵn nên không gặp.

## 8. Kết quả chạy đợt 2 (DB dựng mới, SQL Server 2025 Developer)

| Nhóm | Test | Kết quả | Log |
|------|------|---------|-----|
| Chức năng | 5 file `tests/Functional/*` | FINAL PASS tất cả (LapHoaDon 15/15, ThanhToan 8/8, DatLichPT 7 case, CheckIn, Bugfix B1–B7) | `results/Logs/Test_*.log` |
| Ràng buộc | `Test_Constraints_BusinessRules.sql` | 22/22 PASS; đã đối chiếu mỗi lỗi 547 đúng tên constraint cần test | `results/Logs/Test_Constraints_BusinessRules.log` |
| Kịch bản | `Scenario_01..10` | 10/10 chạy thông, 11 case âm báo đúng mã lỗi, 0 UNEXPECTED | `results/Logs/Scenario_*.log` |
| Đồng thời | `Run_Concurrency.ps1` (20 phiên/case) | CC01–CC04 PASS sau khi sửa #13–15 | `results/Logs/Concurrency_TruocKhiSua.log`, `Concurrency_CC04_TruocKhiSua_lan1/2.log`, `Concurrency_SauKhiSua.log` |
| Tải | `Run_LoadTest.ps1` (100 phiên × 100 lượt) | 10.000/10.000 check-in; Avg 5,86 ms; P95 17,45 ms; P99 36,09 ms; 0 deadlock; ~8.500 lệnh/s | `results/Logs/LoadTest_10k_CheckIn.log` |

Chi tiết đồng thời (trước → sau khi sửa):

| Case | Mô tả | Trước khi sửa | Sau khi sửa |
|------|-------|---------------|-------------|
| CC01 | N phiên đặt cùng PT, cùng giờ | 1 OK, còn lại 53008 (đã đúng nhờ `sp_getapplock`) | Như cũ |
| CC02 | N phiên thanh toán cùng 1 HĐ | Dữ liệu đúng nhưng N−1 phiên lỗi 52007 | N phiên OK (1 thanh toán thật, còn lại early return); kho trừ 1, điểm cộng 1, 1 gói |
| CC03 | Tồn 5, N HĐ khác nhau mỗi HĐ cần 5 | 1 OK; 5 × 52006 + 4 × **547** | 1 OK; (N−1) × 52006; tồn = 0 |
| CC04 | N phiên check-in cùng HV | **2 và 9 lượt cùng mở** (30 phiên) | 1 OK; (N−1) × 54002 |

Cách chạy lại:

```powershell
# từ thư mục gốc repo; GHI DỮ LIỆU THẬT -> backup trước, restore sau
powershell -ExecutionPolicy Bypass -File tests/Concurrency/Auto/Run_Concurrency.ps1 -N 20
powershell -ExecutionPolicy Bypass -File tests/Performance/Auto/Run_LoadTest.ps1 -Workers 100 -Iter 100 -Cleanup
```

## 9. Còn lại sau đợt 2

- ~~Benchmark + execution plan có/không index & partition (Task 8, hạn 24/12).~~ Đã xong 18/12/2026, xem `reports/Physical_Design/Physical_Design_Benchmark_Report.md` (có 2 đề xuất sửa thiết kế: `IX_CHECKIN_ChuaRa` thiếu `TGRa`, `PK_CHECKIN` không aligned).
- RB06, RB10, RB16, RB29/RB30/RB38 như mục 5 (Task 9 của Quyền). Báo cáo hiệu suất PT trong `Scenario_10` đang rỗng vì chưa có buổi "Đã hoàn thành" (cần `sp_XacNhanHoanTap`, RB30).
- Thời lượng buổi PT 60 phút vẫn là giả định (trigger + SP), cần nhóm xác nhận.
