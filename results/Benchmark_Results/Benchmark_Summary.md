# Kết quả benchmark - 2026-12-23 21:03

Database `FitLifeHub_Benchmark` | 5 lần chạy ấm / truy vấn (trung vị) + 1 lần lạnh (DROPCLEANBUFFERS).

| ID | Biến thể | Truy vấn | Logical reads | Elapsed ấm (ms) | CPU ấm (ms) | Elapsed lạnh (ms) | Dòng đã đọc | Toán tử truy cập | Partition đã đọc |
|---|---|---|---:|---:|---:|---:|---:|---|---|
| BM-01 | CO_INDEX | Tra cứu HV theo SĐT | 6 | 0 | 0 | 1 | 2 | Index Seek HOIVIEN.UK_HOIVIEN_SoDT; Clustered Index Seek HOIVIEN.PK_HOIVIEN |  |
| BM-01 | KHONG_INDEX | Tra cứu HV theo SĐT | 2333 | 6 | 0 | 11 | 100000 | Clustered Index Scan HOIVIEN.PK_HOIVIEN |  |
| BM-02 | CO_INDEX | fn_KiemTraQuyenCheckIn (RB32) | 7 | 0 | 0 | 1 | 3 | Index Seek DANGKYGOI.IX_DANGKYGOI_HV; Clustered Index Seek GOIDICHVU.PK_GOIDICHVU; Clustered Index Seek CHINHANH_TIENICH.PK_CHINHANH_TIENICH |  |
| BM-02 | KHONG_INDEX | fn_KiemTraQuyenCheckIn (RB32) | 931 | 5 | 0 | 7 | 80002 | Clustered Index Scan DANGKYGOI.PK_DANGKYGOI; Clustered Index Seek GOIDICHVU.PK_GOIDICHVU; Clustered Index Seek CHINHANH_TIENICH.PK_CHINHANH_TIENICH |  |
| BM-03 | CO_INDEX | Lịch sử check-in 1 HV | 35 | 0 | 0 | 7 | 10 | Index Seek CHECKIN.IX_CHECKIN_HV | CHECKIN=14 [1-14] |
| BM-03 | KHONG_INDEX | Lịch sử check-in 1 HV | 6273 | 13 | 63 | 22 | song song | Index Scan CHECKIN.IX_CHECKIN_CNVao | CHECKIN=14 [1-14] |
| BM-04 | CO_INDEX | HV chưa check-out tại CN001 (filtered index) | 3 | 0 | 0 | 0 | 22 | Index Seek CHECKIN.IX_CHECKIN_ChuaRa | CHECKIN=14 [1-14] |
| BM-04 | KHONG_INDEX | HV chưa check-out tại CN001 (filtered index) | 560 | 3 | 0 | 23 | 83340 | Index Seek CHECKIN.IX_CHECKIN_CNVao | CHECKIN=14 [1-14] |
| BM-05 | CO_INDEX | Lượt check-in/ngày CN001 tháng 11 | 48 | 2 | 0 | 4 | 7126 | Index Seek CHECKIN.IX_CHECKIN_CNVao | CHECKIN=1 [12-12] |
| BM-05 | KHONG_INDEX | Lượt check-in/ngày CN001 tháng 11 | 397 | 7 | 0 | 9 | 85470 | Index Scan CHECKIN.IX_CHECKIN_HV | CHECKIN=1 [12-12] |
| BM-06 | CO_INDEX | Doanh thu theo CN tháng 11 | 125 | 3 | 0 | 7 | 10236 | Index Seek HOADON.IX_HOADON_NgayLap |  |
| BM-06 | KHONG_INDEX | Doanh thu theo CN tháng 11 | 3157 | 11 | 15 | 23 | 120000 | Clustered Index Scan HOADON.PK_HOADON |  |
| BM-07 | CO_INDEX | Lịch sử hóa đơn 1 HV | 3 | 0 | 0 | 1 | 1 | Index Seek HOADON.IX_HOADON_HV |  |
| BM-07 | KHONG_INDEX | Lịch sử hóa đơn 1 HV | 3157 | 8 | 15 | 19 | 120000 | Clustered Index Scan HOADON.PK_HOADON |  |
| BM-08 | CO_INDEX | Chi tiết hóa đơn 1 HV (join) | 6 | 0 | 0 | 1 | 2 | Index Seek HOADON.IX_HOADON_HV; Index Seek CHITIETBANHANG.IX_CTBH_HD |  |
| BM-08 | KHONG_INDEX | Chi tiết hóa đơn 1 HV (join) | 1805 | 24 | 16 | 36 | 240001 | Index Seek HOADON.IX_HOADON_HV; Clustered Index Scan CHITIETBANHANG.PK_CHITIETBANHANG |  |
| BM-09 | CO_INDEX | Lịch PT NV0001 tuần 14-20/12 | 4 | 0 | 0 | 0 | 84 | Index Seek LICHHENPT.IX_LICHHENPT_PT |  |
| BM-09 | KHONG_INDEX | Lịch PT NV0001 tuần 14-20/12 | 593 | 4 | 0 | 5 | 78546 | Index Scan LICHHENPT.IX_LICHHENPT_CN |  |
| BM-10 | CO_INDEX | Top 10 sản phẩm tháng 11 (join 3 bảng) | 1182 | 77 | 78 | 88 | 170261 | Index Seek HOADON.IX_HOADON_NgayLap; Index Scan SANPHAM.IX_SANPHAM_Loai; Index Scan CHITIETBANHANG.IX_CTBH_SP; Index Seek CHITIETBANHANG.IX_CTBH_SP |  |
| BM-10 | KHONG_INDEX | Top 10 sản phẩm tháng 11 (join 3 bảng) | 2916 | 37 | 32 | 52 | 360010 | Index Scan HOADON.IX_HOADON_HV; Clustered Index Scan CHITIETBANHANG.PK_CHITIETBANHANG; Clustered Index Seek SANPHAM.PK_SANPHAM |  |
| BM-11 | HIEN_TAI | HV chưa check-out tại CN001 - index hiện tại (INCLUDE TGRa) | 3 | 0 | 0 | 0 | 22 | Index Seek CHECKIN.IX_CHECKIN_ChuaRa | CHECKIN=14 [1-14] |
| BM-11 | THIET_KE_CU | HV chưa check-out tại CN001 - index cũ (thiếu TGRa) | 6112 | 10 | 63 | 14 | song song | Index Scan CHECKIN.IX_CHECKIN_CNVao | CHECKIN=14 [1-14] |
| BP-01 | PARTITION | Tổng hợp 1 tháng (11/2026) | 397 | 19 | 16 | 20 | 85470 | Index Scan CHECKIN.IX_CHECKIN_HV | CHECKIN=1 [12-12] |
| BP-01 | KHONG_PARTITION | Tổng hợp 1 tháng (11/2026) | 644 | 16 | 16 | 18 | 85470 | Clustered Index Seek CHECKIN_KhongPartition.IX_CHECKIN_TGVao |  |
| BP-02 | PARTITION | Lượt check-in theo CN tháng 11 | 397 | 17 | 16 | 18 | 85470 | Index Scan CHECKIN.IX_CHECKIN_HV | CHECKIN=1 [12-12] |
| BP-02 | KHONG_PARTITION | Lượt check-in theo CN tháng 11 | 644 | 16 | 16 | 18 | 85470 | Clustered Index Seek CHECKIN_KhongPartition.IX_CHECKIN_TGVao |  |
| BP-03 | PARTITION | Top 10 HV quý 4 | 1986 | 21 | 109 | 30 | song song | Index Scan CHECKIN.IX_CHECKIN_UQ_MaHV_TGVao | CHECKIN=3 [11-13] (static) |
| BP-03 | KHONG_PARTITION | Top 10 HV quý 4 | 1746 | 20 | 124 | 24 | song song | Clustered Index Seek CHECKIN_KhongPartition.IX_CHECKIN_TGVao |  |
| BP-04 | PARTITION | Lịch sử 1 HV, không lọc thời gian | 35 | 0 | 0 | 4 | 10 | Index Seek CHECKIN.IX_CHECKIN_HV | CHECKIN=14 [1-14] |
| BP-04 | KHONG_PARTITION | Lịch sử 1 HV, không lọc thời gian | 3 | 0 | 0 | 0 | 10 | Index Seek CHECKIN_KhongPartition.IX_CHECKIN_HV |  |
| BP-05 | PARTITION | Lịch sử 1 HV trong tháng 11 | 5 | 0 | 0 | 1 | 1 | Index Seek CHECKIN.IX_CHECKIN_HV | CHECKIN=2 [12-13] |
| BP-05 | KHONG_PARTITION | Lịch sử 1 HV trong tháng 11 | 3 | 0 | 0 | 0 | 1 | Index Seek CHECKIN_KhongPartition.IX_CHECKIN_HV |  |
| BP-06 | PARTITION | Lọc bằng YEAR()/MONTH() (không sargable) | 4643 | 45 | 170 | 46 | song song | Index Scan CHECKIN.IX_CHECKIN_HV | CHECKIN=14 [1-14] |
| BP-06 | KHONG_PARTITION | Lọc bằng YEAR()/MONTH() (không sargable) | 4675 | 27 | 203 | 32 | song song | Index Scan CHECKIN_KhongPartition.IX_CHECKIN_HV |  |
| AN-01 | DO_LAI | Q4 cũ: lượt check-in theo chi nhánh (toàn bảng) | 4643 | 16 | 108 | 21 | song song | Index Scan CHECKIN.IX_CHECKIN_HV |  |
| AN-02 | DO_LAI | Q10 cũ: doanh thu chi tiết theo CN/ngày (join 3 bảng) | 2128 | 32 | 234 | 46 | song song | Index Scan HOADON.IX_HOADON_NgayLap; Index Scan SANPHAM.IX_SANPHAM_Loai; Index Seek CHITIETBANHANG.IX_CTBH_SP |  |

## So sánh theo cặp

| ID | Biến thể 1 | Biến thể 2 | Logical reads 1 -> 2 | Đọc ít hơn | Elapsed lạnh 1 -> 2 (ms) | Client ấm 1 -> 2 (ms) |
|---|---|---|---|---|---|---|
| BM-01 | CO_INDEX | KHONG_INDEX | 6 -> 2333 | CO_INDEX ít hơn 388.8 lần | 1 -> 11 | 0.28 -> 7.33 |
| BM-02 | CO_INDEX | KHONG_INDEX | 7 -> 931 | CO_INDEX ít hơn 133.0 lần | 1 -> 7 | 0.33 -> 5.31 |
| BM-03 | CO_INDEX | KHONG_INDEX | 35 -> 6273 | CO_INDEX ít hơn 179.2 lần | 7 -> 22 | 0.4 -> 13.4 |
| BM-04 | CO_INDEX | KHONG_INDEX | 3 -> 560 | CO_INDEX ít hơn 186.7 lần | 0 -> 23 | 0.19 -> 4.2 |
| BM-05 | CO_INDEX | KHONG_INDEX | 48 -> 397 | CO_INDEX ít hơn 8.3 lần | 4 -> 9 | 2.45 -> 8.02 |
| BM-06 | CO_INDEX | KHONG_INDEX | 125 -> 3157 | CO_INDEX ít hơn 25.3 lần | 7 -> 23 | 3.73 -> 11.66 |
| BM-07 | CO_INDEX | KHONG_INDEX | 3 -> 3157 | CO_INDEX ít hơn 1,052.3 lần | 1 -> 19 | 0.36 -> 8.88 |
| BM-08 | CO_INDEX | KHONG_INDEX | 6 -> 1805 | CO_INDEX ít hơn 300.8 lần | 1 -> 36 | 0.34 -> 25.31 |
| BM-09 | CO_INDEX | KHONG_INDEX | 4 -> 593 | CO_INDEX ít hơn 148.3 lần | 0 -> 5 | 0.26 -> 4.44 |
| BM-10 | CO_INDEX | KHONG_INDEX | 1182 -> 2916 | CO_INDEX ít hơn 2.5 lần | 88 -> 52 | 78.28 -> 38.1 |
| BM-11 | HIEN_TAI | THIET_KE_CU | 3 -> 6112 | HIEN_TAI ít hơn 2,037.3 lần | 0 -> 14 | 0.19 -> 10.84 |
| BP-01 | PARTITION | KHONG_PARTITION | 397 -> 644 | PARTITION ít hơn 1.6 lần | 20 -> 18 | 19.83 -> 17.23 |
| BP-02 | PARTITION | KHONG_PARTITION | 397 -> 644 | PARTITION ít hơn 1.6 lần | 18 -> 18 | 18 -> 16.58 |
| BP-03 | PARTITION | KHONG_PARTITION | 1986 -> 1746 | KHONG_PARTITION ít hơn 1.1 lần | 30 -> 24 | 21.84 -> 20.79 |
| BP-04 | PARTITION | KHONG_PARTITION | 35 -> 3 | KHONG_PARTITION ít hơn 11.7 lần | 4 -> 0 | 0.26 -> 0.17 |
| BP-05 | PARTITION | KHONG_PARTITION | 5 -> 3 | KHONG_PARTITION ít hơn 1.7 lần | 1 -> 0 | 0.33 -> 0.28 |
| BP-06 | PARTITION | KHONG_PARTITION | 4643 -> 4675 | PARTITION ít hơn 1.0 lần | 46 -> 32 | 46.08 -> 28.38 |
