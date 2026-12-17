# Báo cáo kiểm thử — FitLife Hub Mức Vật lý

## 1. Môi trường
- SQL Server 2022 Developer 16.0.1230.4, `DESKTOP-FR69C9G\MSSQL2022`, DB `FitLifeHub`, Windows Auth, sysadmin.
- Công cụ: `sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i <file>`.
- Baseline trước test: 11 bảng tham chiếu 583 dòng; 5 bảng giao dịch 0.

## 2. Bộ test đã chạy

| File | Case | Kết quả | Ghi chú |
|---|---|---|---|
| `tests/Functional/Test_sp_LapHoaDon.sql` | 15 | PASS 15/15 | Valid 1–4; lỗi 5–10; transaction/XACT_STATE 11–14; định dạng/sequence 15. |
| `tests/Functional/Test_sp_ThanhToanHoaDon.sql` | 8 | PASS 8/8 | Thanh toán, idempotent, 52003/4/6, gói PT 1-1, savepoint/no-outer, cleanup. |
| `tests/Functional/Test_sp_DatLichPT.sql` | 7 | PASS 7/7 | Hợp lệ, overlap 53008, PT khác cùng giờ, ngoài giờ 53007, hết hạn 53002, không phải PT 1-1 53003, no-outer 53002. |
| `tests/Functional/Test_CheckIn_Functions_Trigger.sql` | 8 assertion | PASS | Case 8 trigger 56001; Case 4 nested 54001 savepoint; Case 5/6 no-outer 54001/55001; Case 1/3/7 assertions đạt; final baseline. |

## 3. Lỗi đã sửa trong quá trình chạy

1. `02_Seq_MaHD.sql`: `cycle_option` không tồn tại trong `sys.sequences` -> dùng `is_cycling`.
2. `03_sp_LapHoaDon.sql`: `THROW` với `LEFT(...)` gây lỗi cú pháp -> gán `SET @ErrorMessage = LEFT(...)` trước `THROW`.
3. `sp_LapHoaDon`: `SET XACT_ABORT ON` + `THROW` làm doomed transaction (XACT_STATE=-1) ngay cả lỗi validation bình thường -> đổi sang `XACT_ABORT OFF` trong SP, khôi phục `ON` trước COMMIT; CATCH không bật ON (tránh doom lại). Case 5/11/13/14 PASS.
4. Test `sp_LapHoaDon`: invalid cases dùng `INSERT...EXEC` -> SP rollback bị lỗi 3915 trong INSERT-EXEC -> đổi các case lỗi sang direct `EXEC`; Case 10 dùng biểu thức trong EXEC -> gán biến trước; Case 14 dùng FK temp (FK không enforcement trên temp table) -> đổi sang CHECK temp để tạo doomed thật; Case 8/4 của test check-in tách batch để xử lý doom/row visibility.
5. `05_sp_ThanhToanHoaDon`: `LEFT` trong THROW -> gán biến; Case 4/8 test dùng biểu thức trong EXEC -> biến; Case 8 tạo invoice commit riêng và dọn sau khi test; thêm `SET QUOTED_IDENTIFIER/ANSI_NULLS ON` để DELETE được.
6. `06_sp_DatLichPT`: `sp_getapplock @Resource = N'PT_' + @MaPT` là biểu thức trong EXEC -> biến `@LockResource`; `@Inserted`/OUTPUT gây lỗi compile -> quay lại `MAX(MaLH)`; test 7/7 PASS.
7. `13_views.sql`: `SDT` không tồn tại (HOIVIEN dùng `SoDT`) -> sửa; view deploy thành công.
8. Perf: `GENERATE_SERIES` không được nhận -> dùng `perf.Numbers` (300k); create/generate vẫn timeout/blocked trong phiên này (xem Benchmark_Report), không có dữ liệu benchmark được công bố.

## 4. Kết quả metadata sau deploy

- Objects: 5 SP, 2 inline TVF, 1 trigger, 4 view (đã kiểm tra `sys.objects`).
- 5 bảng giao dịch = 0 sau test (rollback/dọn).
- `Seq_MaHD`/`Seq_MaDKG`/`Seq_MaLH` tồn tại; sequence có thể tăng khi rollback (gap chấp nhận).
- Perf: schema/tables `perf` tồn tại nhưng 0 dòng; generation blocked (không coi là PASS).

## 5. Chưa chạy / Blocked
- Test concurrency hai session thật, load 10.000, benchmark 300k/70k, execution plan/benchmark số liệu, screenshot GUI.
- 10 kịch bản sử dụng đầy đủ: chưa chạy hết; đã có SPs/views/functions phục vụ.
- Nếu chạy lại: dùng `sqlcmd -b` theo Runbook; quan sát exit code và `FINAL PASS`.