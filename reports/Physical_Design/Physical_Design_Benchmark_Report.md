# Báo cáo Benchmark — FitLife Hub Mức Vật lý

## 1. Trạng thái: Not measured / Blocked trong phiên này
- Schema `perf` và bảng `perf.CHECKIN`, `perf.CHECKIN_Partitioned`, `perf.HOADON`, `perf.CHITIETBANHANG`, `perf.HOIVIEN`, `perf.SANPHAM`, `perf.TONKHO`, `perf.Numbers` đã tạo.
- **Không có dữ liệu benchmark thực tế**: `02_Generate_PerfData.sql` bị timeout/blocked trong môi trường này (thứ nhất do `GENERATE_SERIES` không được nhận, sau đó dùng `perf.Numbers` nhưng create/generate vẫn timeout); tất cả bảng `perf` = 0 dòng. Không điền số thời gian/logical reads/improvement.
- Mục tiêu: CHECKIN 300.000 (partitioned + non-partitioned), HOADON 70.000, CHITIETBANHANG 140.000, HOIVIEN 1.000, SANPHAM 100, TONKHO 1.200.

## 2. Cách chạy (khi môi trường đủ ổn)
1. `sqlcmd -i 01_Create_PerfSchema.sql` (tạo schema/tables/Numbers 300k).
2. `sqlcmd -i 02_Generate_PerfData.sql` (sinh dữ liệu; nếu timeout, giảm ngưỡng hoặc chạy từng INSERT, kiểm tra `perf.Numbers`).
3. `sqlcmd -i 03_Validate_PerfData.sql` (số dòng, min/max, orphan, âm, phân vùng).
4. Chạy benchmark queries (xem `04_Benchmark_Queries.sql` nếu tạo; hiện dùng query mẫu dưới) với `SET STATISTICS IO, TIME ON`, capture execution plan (`SET STATISTICS XML ON`/Actual Plan), nhiều lần chạy, báo cáo median/p95.
5. `99_Cleanup_PerfData.sql` để drop schema perf.

## 3. Query mẫu (chưa chạy vì thiếu dữ liệu)
- Tra cứu HV: `SELECT * FROM perf.HOIVIEN WHERE MaHV = ...` / SoDT nếu có index.
- Quyền check-in: `fn_KiemTraQuyenCheckIn` (hoặc bản perf) với thời điểm.
- Check-in theo tháng/CN: `SELECT ... FROM perf.CHECKIN_Partitioned WHERE TGVao >= ... AND TGVao < ...` vs không điều kiện thời gian; so sánh logical reads/actual partitions.
- Doanh thu tháng: `SUM(TongTien)` từ perf.HOADON theo NgayLap/MaCN.
- Lịch PT: `SELECT ... FROM perf.LICHHENPT` (nếu có bảng perf lịch; hiện chưa tạo) / bảng chính nếu có data.
- Tồn kho: `SELECT ... FROM perf.TONKHO WHERE SoLuongTon <= ...`.

## 4. Giới hạn
- Chưa có data -> không kết luận Index/Partition có cải thiện hay không; không dùng NOLOCK; không DROP index chính thức để tạo baseline.
- Hai session/10.000 load chưa chạy; chỉ có test overlap sequential/tranh applock.
- Khi có data, phải lưu `results/Benchmark_Results/*.csv`, `.log`, `.sqlplan` và cập nhật báo cáo bằng số đo thật.

## 5. Kết luận tạm
Không kết luận hiệu năng. Thiết kế (index/partition/applock/function/trigger) đã triển khai/kiểm tra cấu trúc; hiệu lượng hóa cần dataset benchmark và load test.