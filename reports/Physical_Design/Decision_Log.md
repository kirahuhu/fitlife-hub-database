# Decision Log — FitLife Hub Mức Vật lý

## Đã chốt / giữ nguyên
- 16 bảng, RB01–RB38, PK/FK/CHECK/DEFAULT/index hiện có không bị xóa/đổi ý nghĩa.
- CHECKIN partition: `PF_CheckIn_ByMonth`/`PS_CheckIn_ByMonth`, RANGE RIGHT, 13 boundary/14 partition, PRIMARY; không đổi PK thành composite, không thêm MaCheckIn vào clustered key, không Partition Switching/MERGE/DROP.
- `IX_TONKHO_SoLuong` là index thường (không filtered) theo constraint 2 cột.
- `sp_LapHoaDon` không thanh toán/trừ kho/kích hoạt gói/cộng điểm; MaHD = HD + 8 chữ số, sequence, `CONVERT` trước nối, `XACT_STATE()` CATCH.
- 4 bảng bổ trợ (`PHONGTAP`, `LOYALTY_HISTORY`, `LICHSU_KHO`, `LUONG_HISTORY`) **không** thêm vào schema chính thức; cần nhóm xác nhận nếu cần.

## Giả định / quyết định mới
1. **Thời lượng PT**: `LICHHENPT` không có cột thời lượng/kết thúc. `sp_DatLichPT` nhận `@ThoiLuongPhut` (mặc định 60) và trigger giả định 60 phút. Cần nhóm xác nhận thời lượng chuẩn; nếu có cột duration thì sửa SP/trigger.
2. **Loyalty/HangTV**: 1 điểm/100.000đ, làm tròn xuống; `sp_ThanhToanHoaDon` cập nhật `DiemLoyalty`/`ChiTieuNam` nhưng **không đổi `HangTV`** vì tài liệu chưa có ngưỡng Silver/Gold/Platinum. Cần bảng/tham số cấu hình và quy trình tính hạng.
3. **MaDKG/MaLH**: dùng `Seq_MaDKG`/`Seq_MaLH` mới (công cụ, không phải bảng nghiệp vụ), prefix `DG`/`LH` + 8 chữ số. Sequence có thể gap khi rollback.
4. **Wrapper lỗi transaction**: 51015 (SP lập HD), 52010 (thanh toán), 53010 (đặt PT), 54010/55010 (check-in/out) cho doomed/no savepoint/rollback thất bại; giữ thông điệp lỗi gốc. Luồng bình thường re-throw lỗi gốc.
5. **XACT_ABORT**: các SP dùng `SET XACT_ABORT OFF` để `THROW` kiểm soát không làm doomed transaction; khôi phục `ON` trước COMMIT khi SP sở hữu. CATCH không bật ON trong quá trình xử lý (tránh doom lại).
6. **Test harness**: invalid cases dùng direct `EXEC` để tránh lỗi 3915 (ROLLBACK trong INSERT-EXEC); Case 10/4 payment gán biến thay vì biểu thức trong EXEC; Case 14 dùng CHECK temp (FK không enforcement trên temp) để tạo doomed thật; test check-in Case 8 tách batch/rollback doom, Case 4 chuyển Batch 2.
7. **HV0001**: seed đang `Ngưng hoạt động`; SP lập HD chỉ kiểm tra tồn tại theo RB17, không kiểm tra trạng thái hoạt động. Nếu nghiệp vụ yêu cầu chỉ HD cho HV đang hoạt động, cần thêm rule/test và quyết định.
8. **Perf schema**: `perf` là schema test, không phải bảng nghiệp vụ; cleanup chỉ đụng `perf`. Generation 300k/70k bị blocked/timeout trong phiên; không có số benchmark giả. Cần chạy lại `01`→`03` trong môi trường đủ tài nguyên/nếu `GENERATE_SERIES`/Numbers insert không hang.
9. **Trigger PT**: giả định 60 phút; SP là lớp chính xác theo `@ThoiLuongPhut` + applock; trigger là guard cho DML trực tiếp. Concurrency hai session thật chưa chạy.
10. **Views**: không Indexed View; view thông thường, chưa đo kế hoạch. Không thêm bảng tổng hợp chính thức.

## Cần nhóm xác nhận
- Ngưỡng hạng Loyalty; thời lượng PT; phạm vi lưu lịch sử kho/lương/loyalty; dữ liệu sức chứa phòng; việc có thêm `UNIQUE(MaHD, MaHV)`/FK ghép DANGKYGOI–HOADON (đã từng đề xuất, chưa duyệt); xử lý 3 index CHECKIN deviation nếu cần; perf data/benchmark environment.