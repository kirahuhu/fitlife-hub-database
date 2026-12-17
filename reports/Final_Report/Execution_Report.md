# Báo cáo thực thi & xác minh Phase 1 — FitLife Hub

- Cơ sở dữ liệu: `FitLifeHub` (SQL Server 2022 Developer, 16.0.1230.4, `localhost\MSSQL2022`, Windows Auth, sysadmin).
- Công cụ chạy: `sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i <file>`.
- Phạm vi: chạy luồng thường 1–7 (`00` → `06_Data`), không chạy `99_Reset_DevOnly.sql` và `Maintenance_Partition_CheckIn.sql`.

## Kết quả 10 điểm

| # | Công việc | Kết quả thực tế |
|---|-----------|----------------|
| 1 | `00_CreateDatabase.sql` | EXIT 0 — tạo DB `FitLifeHub` (guarded `IF NOT EXISTS`, không DROP). |
| 2 | `01_Partitioning_CheckIn.sql` | EXIT 0 — `PF_CheckIn_ByMonth` (RANGE RIGHT, `DATETIME2` trên `TGVao`, 13 boundary `2026-01-01…2027-01-01`, fanout 14) và `PS_CheckIn_ByMonth` (`ALL TO [PRIMARY]`); xác minh qua `sys.destination_data_spaces`; sai cấu hình → `THROW` 50001–50007. Đã dọn object scratch. |
| 3 | `02_CreateTables.sql` | EXIT 0 — 16 bảng (94 rows affected), `CREATE TABLE` guarded + kiểm tra cột trụ cột (cột/kiểu/độ dài/precision-scale/NULL/IDENTITY/key), lệch → `THROW` 50100–50102. |
| 4 | `03_Constraints.sql` | EXIT 0 — 15 PK `CLUSTERED` (ngoài CHECKIN) + `PK_CHECKIN` `NONCLUSTERED`; UNIQUE (SoDT/CCCD/MaThe, `QUANLYCN.MaCN`, `(MaHV,TGVao)` trên CHECKIN); 23 FK; 46 CHECK (gồm RB01/RB02/RB07, XOR, các CHECK bổ sung); 12 DEFAULT. Fail-fast, không drop. |
| 5 | `04_Indexes.sql` | EXIT 0 — tạo bộ index theo §11.1 (48 index tổng); thêm `SET QUOTED_IDENTIFIER/ANSI_NULLS ON` để sửa Msg 1934 với filtered index. `IX_TONKHO_SoLuong` là index thường (không filtered) vì predicate 2 cột không hợp lệ trong filtered index — cần benchmark. |
| 6 | `05_VerifySchema.sql` | EXIT 0 (sau khi sửa E4 dùng `kc.type_desc`; `kc.type` ở bản SQL này trả chuỗi `PK`/`UQ` gây Msg 245). Đầu ra: A 25 cột khóa (21 ràng buộc), B 1 row PF, C 15 destination row (thừa 1 so với 14 partition thật), D1 48 index, D2 131 cột index, E1 46 CHECK, E2 12 DEFAULT, E3 23 FK, E4 PK 16 / UNIQUE 5. |
| 7 | `06_Data/01_SeedReferenceData.sql` | Đã thực thi trên SQL Server 2022 (`DESKTOP-FR69C9G\MSSQL2022`, DB `FitLifeHub`, Windows Auth). Lần đầu: `Msg 1934` (QUOTED_IDENTIFIER OFF) + rollback thành công (11 bảng vẫn 0 dòng). Sau khi thêm `SET QUOTED_IDENTIFIER ON` / `SET ANSI_NULLS ON`: EXIT 0, ~0.517 giây. Chạy lại: ~0.297 giây, vẫn 583 dòng, không trùng. 17 kiểm tra SoLoi=0; 0 orphan FK; RB10/RB38 hợp lệ; TONKHO không âm; không UNIQUE/PK disabled hoặc CHECK/FK untrusted/disabled. Chi tiết ở mục bổ sung dưới. |
| 8 | Các điểm chờ xác nhận / defer | 4 bảng bổ sung (`PHONGTAP`, `LOYALTY_HISTORY`, `LICHSU_KHO`, `LUONG_HISTORY`) chưa tạo; `UNIQUE(MaHD,MaHV)` + FK ghép `DANGKYGOI`–`HOADON` chưa triển khai; không phân vùng `HOADON`/`DANGKYGOI`/`LICHHENPT`; không tạo SP/Function/Trigger/View/Query (Phase 1). |
| 9 | Khác biệt CHECKIN indexes | `IX_CHECKIN_HV`, `IX_CHECKIN_CNVao`, `IX_CHECKIN_ChuaRa` được tạo nhưng trong môi trường này SQL Server 2022 tự đặt `Partitioned/Aligned` (data_space 65601 / `PS_CheckIn_ByMonth`) dù spec §11.1 yêu cầu `Nonaligned`/nonpartitioned; không force nonpartitioned được qua `CREATE INDEX ... ON dbo.CHECKIN` (đã kiểm chứng). `IX_CHECKIN_TGVao` và `IX_CHECKIN_UQ_MaHV_TGVao` khớp spec (partitioned/aligned); `PK_CHECKIN` nonpartitioned (DS 1). Không sửa spec/docs gốc; ghi nhận là khác biệt môi trường. |
| 10 | An toàn & kết luận | Không chạy `99_Reset_DevOnly.sql` / `Maintenance_Partition_CheckIn.sql` trong luồng thường; `00`–`05` chỉ có `CREATE` + `SELECT` verify (không DROP/ALTER/INSERT/DELETE/TRUNCATE). Toàn bộ `00`–`05` EXIT 0. Việc còn lại: benchmark `IX_TONKHO_SoLuong`, chờ xác nhận 4 bảng + ràng buộc ghép, và (nếu cần) xử lý 3 index deviation. |

## Kết quả Seed Data thực tế (Phase 1)

Script: `06_Data/01_SeedReferenceData.sql` — đã thực thi trên SQL Server 2022 (`DESKTOP-FR69C9G\MSSQL2022`, DB `FitLifeHub`, Windows Authentication) sau khi được phê duyệt.

- Lần chạy đầu: `Msg 1934` (QUOTED_IDENTIFIER OFF) tại INSERT `NHANVIEN`; transaction rollback thành công, 11 bảng vẫn 0 dòng (đã kiểm tra).
- Sau khi thêm `SET QUOTED_IDENTIFIER ON` / `SET ANSI_NULLS ON` vào header: chạy thành công, EXIT 0, ~0.517 giây.
- Chạy lại (kiểm tra idempotent): EXIT 0, ~0.297 giây, vẫn 583 dòng, không tạo dữ liệu trùng.
- Tổng dữ liệu: 583 bản ghi. 17 kiểm tra dữ liệu: SoLoi = 0.
- Không orphan FK (23 đường liên kết đều 0 orphan).
- RB10 và RB38 hợp lệ; TONKHO không có số lượng âm.
- Không có UNIQUE/PK disabled hoặc CHECK/FK untrusted/disabled.

| Bảng | Số bản ghi |
|------|-----------:|
| CHINHANH | 12 |
| CHINHANH_TIENICH | 60 |
| NHANVIEN | 50 |
| HLV | 18 |
| QUANLYCN | 12 |
| CONGTAC | 50 |
| HOIVIEN | 40 |
| GOIDICHVU | 12 |
| GOIPT | 4 |
| SANPHAM | 25 |
| TONKHO | 300 |
| **Tổng** | **583** |

Năm bảng giao dịch chưa có Seed Data: `HOADON`, `CHITIETBANHANG`, `DANGKYGOI`, `CHECKIN`, `LICHHENPT` (đều 0 dòng).

## Trạng thái dự án

- Database Foundation (`00`–`05`): đã triển khai và xác minh.
- Seed Data (`06_Data`): đã triển khai 583 bản ghi.
- Stored Procedure: chưa triển khai.
- Function/Trigger: chưa triển khai.
- Dữ liệu kiểm thử lớn: chưa triển khai.
- Performance Benchmark: chưa thực hiện.

## Ghi chú kỹ thuật

- `sys.destination_data_spaces` trả 15 destination cho 14 partition thật (overcounting do `NEXT USED`/metadata); số partition thật = số boundary + 1.
- `05_VerifySchema.sql` E4 dùng `kc.type_desc` (chuỗi) để gộp rồi map nhãn ở ngoài, tránh lỗi ép `'PK'` → int.
- Ba index CHECKIN deviation là hệ quả của engine, không phải lỗi script; `04_Indexes.sql` vẫn pass (EXIT 0).

## Giai đoạn 2/3 — Objects nghiệp vụ và kiểm thử (thực tế)

Đã deploy (không xóa/đổi 16 bảng/RB):
- `01_TTp_ChiTietHoaDon.sql`, `02_Seq_MaHD.sql`, `03_sp_LapHoaDon.sql` (sửa: `is_cycling`, `CONVERT`/MaHD, XACT_STATE CATCH, XACT_ABORT OFF/ON, 51014/51015).
- `04_Sequences_Extra.sql` (Seq_MaDKG/MaLH), `05_sp_ThanhToanHoaDon.sql` (52001–52007/52010), `06_sp_DatLichPT.sql` (53001–53009/53010, applock theo PT), `09_functions.sql` (2 inline TVF), `10_sp_CheckIn.sql`, `11_sp_CheckOut.sql`, `12_trg_LICHHENPT_KhongTrungLich.sql`, `13_views.sql` (4 view).
- Metadata: 5 SP, 2 inline TVF, 1 trigger, 4 view tồn tại.

Test đã chạy (sqlcmd -b, EXIT 0):
- `Test_sp_LapHoaDon.sql`: 15/15 PASS; baseline 5 bảng giao dịch = 0.
- `Test_sp_ThanhToanHoaDon.sql`: 8/8 PASS; baseline 0.
- `Test_sp_DatLichPT.sql`: 7/7 PASS; baseline 0.
- `Test_CheckIn_Functions_Trigger.sql`: PASS (Case 8 trigger 56001, Case 4 nested 54001 savepoint, Case 5/6 no-outer 54001/55001; Case 1/3/7 assertions đạt; final baseline).

Lưu ý: test sửa XACT_ABORT/THROW doom, INSERT-EXEC 3915, biểu thức trong EXEC, temp FK vs CHECK, tách batch Case 8/4. Concurrency hai session thật, 10.000 user, benchmark số liệu, screenshot chưa chạy.

Perf: schema/bảng `perf` được tạo nhưng generation 300k/70k bị timeout/blocked trong phiên; `perf.*` = 0 dòng. Không có số benchmark/Execution Plan được công bố. Scripts `01`–`04`, `99` trong `sql\07_Benchmarks\`; xem Benchmark_Report/Runbook.
