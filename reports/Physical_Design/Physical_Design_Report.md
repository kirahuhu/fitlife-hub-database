# Báo cáo Thiết kế Cơ sở dữ liệu Mức Vật lý — FitLife Hub

- Môn: CSC12002 — Cơ sở dữ liệu nâng cao; Mã đồ án: 2627.ADB.01.
- Database: `FitLifeHub` trên SQL Server 2022 Developer 16.0.1230.4 (`DESKTOP-FR69C9G\MSSQL2022`, Windows Auth, sysadmin).
- Phạm vi: 16 bảng chính thức, RB01–RB38, Index/Partition, Stored Procedure, Function, Trigger, View, kịch bản, dữ liệu benchmark, kiểm thử, tài liệu.
- Nguyên tắc: không xóa/đổi 16 bảng hoặc RB; không chạy `99_Reset_DevOnly.sql`; không xóa dữ liệu seed; benchmark cô lập trong schema `perf` (nếu chạy được).

## 1. Hiện trạng đã xác minh (metadata thực tế)

| Hạng mục | Số lượng/kết quả |
|---|---|
| Bảng | 16 |
| Primary Key | 16 (15 CLUSTERED, `PK_CHECKIN` NONCLUSTERED) |
| Foreign Key | 23 |
| Check Constraint | 46 |
| Default Constraint | 12 |
| Index người dùng | 48 |
| User Table Type | 1 (`TTp_ChiTietHoaDon`) sau deploy SP |
| Sequence | `Seq_MaHD`, `Seq_MaDKG`, `Seq_MaLH` |
| Stored Procedure | `sp_LapHoaDon`, `sp_ThanhToanHoaDon`, `sp_DatLichPT`, `sp_CheckIn`, `sp_CheckOut` |
| Function | `fn_KiemTraQuyenCheckIn`, `fn_LayChiNhanhTheoThoiDiem` (inline TVF) |
| Trigger | `trg_LICHHENPT_KhongTrungLich` |
| View | `vw_HoVien_GoiHieuLich`, `vw_HoaDon_ThanhToan`, `vw_Checkin_Stats`, `vw_LichSuCongTac` |

CHECKIN: `PF_CheckIn_ByMonth` (RANGE RIGHT, `DATETIME2` trên `TGVao`, 13 boundary 2026-01-01…2027-01-01, 14 partition), `PS_CheckIn_ByMonth` (PRIMARY). `IX_CHECKIN_TGVao` và `IX_CHECKIN_UQ_MaHV_TGVao` partitioned/aligned; `PK_CHECKIN` nonpartitioned. Ba index `IX_CHECKIN_HV`, `IX_CHECKIN_CNVao`, `IX_CHECKIN_ChuaRa` bị engine đặt Partitioned/Aligned (khác spec Nonaligned) — đã ghi nhận, không sửa spec.

Dữ liệu seed: 11 bảng tham chiếu = 583 dòng (CHINHANH 12, CHINHANH_TIENICH 60, NHANVIEN 50, HLV 18, QUANLYCN 12, CONGTAC 50, HOIVIEN 40, GOIDICHVU 12, GOIPT 4, SANPHAM 25, TONKHO 300). Năm bảng giao dịch `HOADON`, `CHITIETBANHANG`, `DANGKYGOI`, `CHECKIN`, `LICHHENPT` = 0 sau test (test rollback/dọn sạch).

## 2. Thiết kế vật lý tóm tắt

- 15 bảng dùng Clustered PK; CHECKIN dùng Nonclustered PK; không Heap ngoài ý muốn.
- Index phục vụ tra cứu hội viên (SoDT/CCCD/MaThe), hóa đơn (HV/NgayLap/TrangThai), chi tiết (HD/SP/Goi), đăng ký gói (HV/Goi/TrangThai), lịch PT (CN/DKG/PT), check-in (HV/CNVao/TGVao), tồn kho (MaCN/SoLuong), công tác (CN/Ngay, NV/Ngay).
- `IX_TONKHO_SoLuong` là index thường trên `(SoLuongTon) INCLUDE (NguongTonToiThieu)`, không filtered.
- Partition CHECKIN theo tháng, RANGE RIGHT, 14 partition; hỗ trợ Partition Elimination khi lọc `TGVao`.
- `sp_LapHoaDon`: TVP, không có DonGia (lấy giá từ SANPHAM/GOIDICHVU), MaHD = `HD` + 8 chữ số từ `Seq_MaHD` (CONVERT trước khi nối), transaction/savepoint theo `XACT_STATE()` (1/-1/0), 51001–51014, wrapper 51015 cho hướng dẫn doomed/rollback thất bại. Không thanh toán/trừ kho/kích hoạt gói/cộng điểm.
- `sp_ThanhToanHoaDon`: xác nhận hóa đơn Chờ thanh toán, idempotent (đã thanh toán thì không làm lại), kiểm tra hình thức TT/số tiền/tồn kho, trừ kho theo sản phẩm (chỉ khi `DaTruKho=0`), tạo `DANGKYGOI` cho từng gói (PT 1-1 có `SoBuoiConLai` từ GOIPT), cập nhật `DiemLoyalty`/`ChiTieuNam` (1 điểm/100.000đ, làm tròn xuống; **không đổi HangTV** vì thiếu ngưỡng chính thức), 52001–52007 + wrapper 52010. Không trừ kho/cộng điểm hai lần.
- `sp_DatLichPT`: đặt lịch PT 1-1, kiểm tra DKG/PT/chi nhánh/giờ/chồng lấn, `sp_getapplock` theo PT để chống race, MaLH từ `Seq_MaLH`, `@ThoiLuongPhut` mặc định 60 (giả định do schema không có cột thời lượng), 53001–53009 + wrapper 53010.
- `sp_CheckIn`/`sp_CheckOut`: kiểm tra quyền qua `fn_KiemTraQuyenCheckIn`, chặn check-in trùng chưa ra, check-out cập nhật check-in chưa ra mới nhất, `TGRa >= TGVao`, 54001/54002/55001–55003 + wrapper 54010/55010.
- `fn_LayChiNhanhTheoThoiDiem`: tra `CONGTAC` theo thời điểm, ưu tiên 'Chính', xử lý NgayBD/NgayKT.
- Trigger `trg_LICHHENPT_KhongTrungLich`: chặn INSERT/UPDATE chồng lấn (giả định 60 phút) cho DML trực tiếp; SP dùng applock/parameter là lớp chính xác.
- View: hội viên + gói đang hoạt động; hóa đơn + thanh toán; thống kê check-in theo CN/ngày/giờ; lịch sử công tác.

## 3. Năm vấn đề hiệu năng và cách xử lý

1. **Check-in cao điểm**: tra quyền qua index/TVF, ghi CHECKIN ngắn, không NOLOCK; mục tiêu <50ms cần benchmark với dữ liệu lớn (perf). Chưa có số đo thực tế trong phiên này.
2. **PT overbooking**: `sp_DatLichPT` dùng `sp_getapplock` theo MaPT + kiểm tra chồng lấn; trigger là lớp bảo vệ DML trực tiếp. Test sequential overlap 53008 PASS; test hai session đồng thời thật chưa chạy.
3. **Log/báo cáo**: partition CHECKIN theo tháng; benchmark partition elimination cần dữ liệu 300k trong `perf` — generation bị blocked/timeout trong phiên này, chưa có số đo.
4. **Loyalty**: cập nhật tăng dần theo hóa đơn/ hội viên trong `sp_ThanhToanHoaDon`, không quét toàn bộ; chống cộng hai lần bằng idempotency/TrangThai. HangTV chưa đổi (thiếu ngưỡng). Benchmark chưa chạy.
5. **Lịch sử công tác/hoa hồng PT**: `fn_LayChiNhanhTheoThoiDiem` dùng CONGTAC theo thời điểm, không dùng NHANVIEN.MaCN hiện tại; báo cáo hoa hồng cần procedure/benchmark — chưa tạo procedure báo cáo riêng trong phiên này.

## 4. Kết quả kiểm thử đã chạy

| Test | Kết quả | Ghi chú |
|---|---|---|
| `Test_sp_LapHoaDon.sql` | 15/15 PASS | Sửa XACT_ABORT/THROW doom, invalid cases dùng direct EXEC (tránh 3915), Case 10 biến, Case 14 dùng CHECK temp; baseline về 0. |
| `Test_sp_ThanhToanHoaDon.sql` | 8/8 PASS | Thanh toán, idempotent, 52003/52004/52006, gói PT 1-1, savepoint/no-outer, cleanup; baseline về 0. |
| `Test_sp_DatLichPT.sql` | 7/7 PASS | Hợp lệ, overlap 53008, PT khác cùng giờ OK, ngoài giờ 53007, hết hạn 53002, không phải PT 1-1 53003, no-outer 53002; baseline về 0. |
| `Test_CheckIn_Functions_Trigger.sql` | PASS (assertions) | Case 8 trigger 56001; Case 4 nested 54001 savepoint; Case 5/6 no-outer 54001/55001; final baseline. Case 1/3/7 assertions đạt trước Case 8; harness Case 8 rollback toàn batch, Case 4 chuyển Batch 2. |

Lưu ý: `sp_LapHoaDon`/payment/PT test đã chạy thật trên `FitLifeHub`; dữ liệu test không còn (transaction rollback/dọn). Concurrency hai session thật, 10.000 user, benchmark 300k/70k, screenshot **chưa chạy** (xem Benchmark_Report/Runbook).

## 5. Hạn chế / việc chưa hoàn thành

- Benchmark dữ liệu lớn (`perf` 300k CHECKIN/70k HOADON) **Not executed/Blocked**: script `01`/`02` bị timeout trong môi trường này; schema/tables `perf` tồn tại nhưng 0 dòng. Không có số benchmark nào được ghi là thật.
- Test concurrency hai session thật và load 10.000 chưa chạy; chỉ test overlap sequential/tranh khóa bằng applock trên mô hình.
- 10 kịch bản sử dụng: các truy vấn/thủ tục đã có, nhưng chưa chạy đầy đủ 10 kịch bản và lưu execution plan/benchmark.
- HangTV/ngưỡng phân hạng, thời lượng PT chuẩn, lịch sử lương/kho/loyalty còn thiếu: không tự thêm; xem Decision_Log.
- Screenshot GUI chưa tạo; đã lưu kết quả query/log (nếu có) và cần người dùng chụp màn hình.

## 6. Thứ tự triển khai/ chạy (tóm tắt)

1. `00`–`06_Data` (foundation/seed) — đã chạy trước đó.
2. `04_Procedures_Functions_Triggers/01` TVP, `02` Seq_MaHD, `03` sp_LapHoaDon, `04` sequences extra, `05` sp_ThanhToanHoaDon, `06` sp_DatLichPT, `09` functions, `10` sp_CheckIn, `11` sp_CheckOut, `12` trigger, `13` views.
3. Test: `Test_sp_LapHoaDon`, `Test_sp_ThanhToanHoaDon`, `Test_sp_DatLichPT`, `Test_CheckIn_Functions_Trigger`.
4. Benchmark: `07_Benchmarks/01`→`03` (perf schema/data), `04`+ benchmark queries/execution plans, `99` cleanup.
5. Verify/final, tài liệu, ảnh/log.

Chi tiết runbook: `Runbook_Physical_Design.md`.