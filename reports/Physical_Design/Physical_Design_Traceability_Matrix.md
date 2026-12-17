# Traceability Matrix — FitLife Hub Mức Vật lý

| Yêu cầu/đề cương | Vấn đề hiệu năng | Kịch bản | Bảng | Index/Partition | Procedure/Function/Trigger/View | Test | Bằng chứng/trạng thái |
|---|---|---|---|---|---|---|---|
| Tra cứu HV theo MaHV/SoDT/CCCD | Tra cứu HV | S1 | HOIVIEN | UK_HOIVIEN_SoDT/CCCD/MaThe, PK | — | Test query/function | Metadata/seed; benchmark chưa chạy |
| Tra cứu danh mục gói/SP | Tra cứu danh mục | S2 | GOIDICHVU/GOIPT/SANPHAM | IX_*_Loai/TrangThai, PK | — | Test query | Seed 12/4/25 |
| Lập hóa đơn nhiều chi tiết | Q5 | S3 | HOADON/CHITIETBANHANG/SANPHAM/GOIDICHVU | IX_HOADON_HV/NgayLap/TrangThai, IX_CTBH_HD/SP/SP | sp_LapHoaDon | Test_sp_LapHoaDon 15 PASS | Deployed/executed |
| Thanh toán, trừ kho, kích hoạt gói, Loyalty | Q6 | S4 | HOADON/CHITIETBANHANG/TONKHO/DANGKYGOI/HOIVIEN | IX_HOADON_TrangThai, IX_TONKHO_SoLuong/MaCN | sp_ThanhToanHoaDon | Test_sp_ThanhToanHoaDon 8 PASS | Deployed/executed |
| Đặt lịch PT, chống overlap | Q2/S7 | S5 | LICHHENPT/DANGKYGOI/HLV/CHINHANH | IX_LICHHENPT_PT/DKG/CN | sp_DatLichPT, trg_LICHHENPT_KhongTrungLich | Test_sp_DatLichPT 7 PASS | Deployed/executed; concurrency 2 session chưa chạy |
| Check-in/check-out, quyền cổng | Q8/V1 | S6 | HOIVIEN/DANGKYGOI/GOIDICHVU/CHECKIN | IX_CHECKIN_HV/CNVao/TGVao/UQ, PK_CHECKIN | fn_KiemTraQuyenCheckIn, sp_CheckIn, sp_CheckOut | Test_CheckIn_Functions_Trigger PASS | Deployed/executed |
| Lịch sử check-in theo HV/CN/thời gian | Q8/Q10 | S7 | CHECKIN | IX_CHECKIN_HV/CNVao/TGVao, partition PS_CheckIn_ByMonth | vw_Checkin_Stats, sp_CheckOut | Test + metadata | Partition metadata verified; benchmark 300k blocked |
| Tồn kho/cảnh báo tồn thấp | Q9 | S8 | TONKHO/SANPHAM | IX_TONKHO_MaCN/SoLuong, PK_TONKHO | (chưa có SP kho riêng) | Test query/metadata | Index verified; benchmark chưa chạy |
| Doanh thu theo CN/tháng | Q10/V3 | S9 | HOADON/CHITIETBANHANG/CHINHANH | IX_HOADON_NgayLap/TrangThai, IX_CTBH_HD | vw_HoaDon_ThanhToan, (chưa có SP báo cáo) | Test query/metadata | View deployed; benchmark chưa chạy |
| Hiệu suất PT/hoa hồng theo lịch sử công tác | Q10/V5 | S10 | LICHHENPT/CONGTAC/HLV/NHANVIEN | IX_CONGTAC_CN_Ngay/NV_Ngay, IX_LICHHENPT_PT | fn_LayChiNhanhTheoThoiDiem, vw_LichSuCongTac | Test function/metadata | Function/view deployed; báo cáo hoa hồng chưa chạy |
| Partition CHECKIN / elimination | Q8/Q10/V3 | S7/S9 | CHECKIN | PF/PS_CheckIn_ByMonth, IX_CHECKIN_TGVao/UQ | — | Metadata/validate | Partition 13 boundary/14 partition verified; 300k benchmark blocked |
| Index trước/sau | V1-V8 | S1-S10 | Nhiều | 48 index hiện có + perf schema | — | Benchmark (planned) | perf data generation blocked; no numbers |

Ghi chú: Các dòng "benchmark chưa chạy" không có số liệu giả. Việc thêm procedure báo cáo/SP kho riêng và chạy 10 kịch bản/load test là việc còn lại.