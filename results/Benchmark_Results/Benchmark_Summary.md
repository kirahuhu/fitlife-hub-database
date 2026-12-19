# Kết quả benchmark - 2026-12-18 23:22

Database `FitLifeHub_Benchmark` | 5 lần chạy ấm / truy vấn (trung vị) + 1 lần lạnh (DROPCLEANBUFFERS).

| ID | Biến thể | Truy vấn | Logical reads | Elapsed ấm (ms) | CPU ấm (ms) | Elapsed lạnh (ms) | Dòng đã đọc | Toán tử truy cập | Partition đã đọc |
|---|---|---|---:|---:|---:|---:|---:|---|---|
| BM-01 | CO_INDEX | Tra cứu HV theo SĐT | 6 | 0 | 0 | 1 | 2 | Index Seek HOIVIEN.UK_HOIVIEN_SoDT; Clustered Index Seek HOIVIEN.PK_HOIVIEN |  |
| BM-01 | KHONG_INDEX | Tra cứu HV theo SĐT | 2333 | 6 | 15 | 13 | 100000 | Clustered Index Scan HOIVIEN.PK_HOIVIEN |  |
| BM-02 | CO_INDEX | fn_KiemTraQuyenCheckIn (RB32) | 7 | 0 | 0 | 1 | 3 | Index Seek DANGKYGOI.IX_DANGKYGOI_HV; Clustered Index Seek GOIDICHVU.PK_GOIDICHVU; Clustered Index Seek CHINHANH_TIENICH.PK_CHINHANH_TIENICH |  |
| BM-02 | KHONG_INDEX | fn_KiemTraQuyenCheckIn (RB32) | 931 | 4 | 0 | 11 | 80002 | Clustered Index Scan DANGKYGOI.PK_DANGKYGOI; Clustered Index Seek GOIDICHVU.PK_GOIDICHVU; Clustered Index Seek CHINHANH_TIENICH.PK_CHINHANH_TIENICH |  |
| BM-03 | CO_INDEX | Lịch sử check-in 1 HV | 35 | 0 | 0 | 4 | 10 | Index Seek CHECKIN.IX_CHECKIN_HV | CHECKIN=14 [1-14] |
| BM-03 | KHONG_INDEX | Lịch sử check-in 1 HV | 6273 | 12 | 124 | 23 | song song | Index Scan CHECKIN.IX_CHECKIN_CNVao | CHECKIN=14 [1-14] |
| BM-04 | CO_INDEX | HV chưa check-out tại CN001 (filtered index) | 6273 | 10 | 46 | 12 | song song | Index Scan CHECKIN.IX_CHECKIN_CNVao | CHECKIN=14 [1-14] |
| BM-04 | KHONG_INDEX | HV chưa check-out tại CN001 (filtered index) | 560 | 3 | 0 | 30 | 83340 | Index Seek CHECKIN.IX_CHECKIN_CNVao | CHECKIN=14 [1-14] |
| BM-05 | CO_INDEX | Lượt check-in/ngày CN001 tháng 11 | 48 | 1 | 0 | 3 | 7126 | Index Seek CHECKIN.IX_CHECKIN_CNVao | CHECKIN=1 [12-12] |
| BM-05 | KHONG_INDEX | Lượt check-in/ngày CN001 tháng 11 | 397 | 7 | 0 | 9 | 85470 | Index Scan CHECKIN.IX_CHECKIN_HV | CHECKIN=1 [12-12] |
| BM-06 | CO_INDEX | Doanh thu theo CN tháng 11 | 127 | 3 | 0 | 7 | 10236 | Index Seek HOADON.IX_HOADON_NgayLap |  |
| BM-06 | KHONG_INDEX | Doanh thu theo CN tháng 11 | 3043 | 10 | 16 | 24 | 120000 | Clustered Index Scan HOADON.PK_HOADON |  |
| BM-07 | CO_INDEX | Lịch sử hóa đơn 1 HV | 3 | 0 | 0 | 0 | 1 | Index Seek HOADON.IX_HOADON_HV |  |
| BM-07 | KHONG_INDEX | Lịch sử hóa đơn 1 HV | 3043 | 7 | 0 | 21 | 120000 | Clustered Index Scan HOADON.PK_HOADON |  |
| BM-08 | CO_INDEX | Chi tiết hóa đơn 1 HV (join) | 6 | 0 | 0 | 1 | 2 | Index Seek HOADON.IX_HOADON_HV; Index Seek CHITIETBANHANG.IX_CTBH_HD |  |
| BM-08 | KHONG_INDEX | Chi tiết hóa đơn 1 HV (join) | 1805 | 25 | 31 | 32 | 240001 | Index Seek HOADON.IX_HOADON_HV; Clustered Index Scan CHITIETBANHANG.PK_CHITIETBANHANG |  |
| BM-09 | CO_INDEX | Lịch PT NV0001 tuần 14-20/12 | 4 | 0 | 0 | 0 | 84 | Index Seek LICHHENPT.IX_LICHHENPT_PT |  |
| BM-09 | KHONG_INDEX | Lịch PT NV0001 tuần 14-20/12 | 593 | 3 | 0 | 5 | 78546 | Index Scan LICHHENPT.IX_LICHHENPT_CN |  |
| BM-10 | CO_INDEX | Top 10 sản phẩm tháng 11 (join 3 bảng) | 1182 | 78 | 78 | 86 | 170261 | Index Seek HOADON.IX_HOADON_NgayLap; Index Scan SANPHAM.IX_SANPHAM_Loai; Index Scan CHITIETBANHANG.IX_CTBH_SP; Index Seek CHITIETBANHANG.IX_CTBH_SP |  |
| BM-10 | KHONG_INDEX | Top 10 sản phẩm tháng 11 (join 3 bảng) | 2916 | 39 | 47 | 52 | 360010 | Index Scan HOADON.IX_HOADON_HV; Clustered Index Scan CHITIETBANHANG.PK_CHITIETBANHANG; Clustered Index Seek SANPHAM.PK_SANPHAM |  |
| BM-11 | HIEN_TAI | HV chưa check-out tại CN001 - index thiết kế hiện tại | 6112 | 9 | 62 | 15 | song song | Index Scan CHECKIN.IX_CHECKIN_CNVao | CHECKIN=14 [1-14] |
| BM-11 | DE_XUAT | HV chưa check-out tại CN001 - index đề xuất (INCLUDE TGRa) | 3 | 0 | 0 | 0 | 22 | Index Seek CHECKIN.IX_CHECKIN_ChuaRa_DeXuat | CHECKIN=14 [1-14] |
| BP-01 | PARTITION | Tổng hợp 1 tháng (11/2026) | 397 | 18 | 16 | 20 | 85470 | Index Scan CHECKIN.IX_CHECKIN_HV | CHECKIN=1 [12-12] |
| BP-01 | KHONG_PARTITION | Tổng hợp 1 tháng (11/2026) | 644 | 17 | 16 | 19 | 85470 | Clustered Index Seek CHECKIN_KhongPartition.IX_CHECKIN_TGVao |  |
| BP-02 | PARTITION | Lượt check-in theo CN tháng 11 | 397 | 17 | 16 | 19 | 85470 | Index Scan CHECKIN.IX_CHECKIN_HV | CHECKIN=1 [12-12] |
| BP-02 | KHONG_PARTITION | Lượt check-in theo CN tháng 11 | 644 | 16 | 16 | 18 | 85470 | Clustered Index Seek CHECKIN_KhongPartition.IX_CHECKIN_TGVao |  |
| BP-03 | PARTITION | Top 10 HV quý 4 | 1986 | 23 | 141 | 40 | song song | Index Scan CHECKIN.IX_CHECKIN_UQ_MaHV_TGVao | CHECKIN=3 [11-13] (static) |
| BP-03 | KHONG_PARTITION | Top 10 HV quý 4 | 1748 | 20 | 125 | 25 | song song | Clustered Index Seek CHECKIN_KhongPartition.IX_CHECKIN_TGVao |  |
| BP-04 | PARTITION | Lịch sử 1 HV, không lọc thời gian | 35 | 0 | 0 | 3 | 10 | Index Seek CHECKIN.IX_CHECKIN_HV | CHECKIN=14 [1-14] |
| BP-04 | KHONG_PARTITION | Lịch sử 1 HV, không lọc thời gian | 3 | 0 | 0 | 0 | 10 | Index Seek CHECKIN_KhongPartition.IX_CHECKIN_HV |  |
| BP-05 | PARTITION | Lịch sử 1 HV trong tháng 11 | 5 | 0 | 0 | 1 | 1 | Index Seek CHECKIN.IX_CHECKIN_HV | CHECKIN=2 [12-13] |
| BP-05 | KHONG_PARTITION | Lịch sử 1 HV trong tháng 11 | 3 | 0 | 0 | 0 | 1 | Index Seek CHECKIN_KhongPartition.IX_CHECKIN_HV |  |
| BP-06 | PARTITION | Lọc bằng YEAR()/MONTH() (không sargable) | 4643 | 43 | 190 | 46 | song song | Index Scan CHECKIN.IX_CHECKIN_HV | CHECKIN=14 [1-14] |
| BP-06 | KHONG_PARTITION | Lọc bằng YEAR()/MONTH() (không sargable) | 4676 | 27 | 250 | 30 | song song | Index Scan CHECKIN_KhongPartition.IX_CHECKIN_HV |  |
| AN-01 | DO_LAI | Q4 cũ: lượt check-in theo chi nhánh (toàn bảng) | 4643 | 15 | 63 | 20 | song song | Index Scan CHECKIN.IX_CHECKIN_HV |  |
| AN-02 | DO_LAI | Q10 cũ: doanh thu chi tiết theo CN/ngày (join 3 bảng) | 2128 | 31 | 205 | 40 | song song | Index Scan HOADON.IX_HOADON_NgayLap; Index Scan SANPHAM.IX_SANPHAM_Loai; Index Seek CHITIETBANHANG.IX_CTBH_SP |  |

## So sánh theo cặp

| ID | Biến thể 1 | Biến thể 2 | Logical reads 1 -> 2 | Đọc ít hơn | Elapsed lạnh 1 -> 2 (ms) | Client ấm 1 -> 2 (ms) |
|---|---|---|---|---|---|---|
| BM-01 | CO_INDEX | KHONG_INDEX | 6 -> 2333 | CO_INDEX ít hơn 388.8 lần | 1 -> 13 | 0.46 -> 6.98 |
| BM-02 | CO_INDEX | KHONG_INDEX | 7 -> 931 | CO_INDEX ít hơn 133.0 lần | 1 -> 11 | 0.43 -> 5.26 |
| BM-03 | CO_INDEX | KHONG_INDEX | 35 -> 6273 | CO_INDEX ít hơn 179.2 lần | 4 -> 23 | 0.53 -> 13.01 |
| BM-04 | CO_INDEX | KHONG_INDEX | 6273 -> 560 | KHONG_INDEX ít hơn 11.2 lần | 12 -> 30 | 11.02 -> 4.26 |
| BM-05 | CO_INDEX | KHONG_INDEX | 48 -> 397 | CO_INDEX ít hơn 8.3 lần | 3 -> 9 | 1.9 -> 7.65 |
| BM-06 | CO_INDEX | KHONG_INDEX | 127 -> 3043 | CO_INDEX ít hơn 24.0 lần | 7 -> 24 | 3.71 -> 11.24 |
| BM-07 | CO_INDEX | KHONG_INDEX | 3 -> 3043 | CO_INDEX ít hơn 1,014.3 lần | 0 -> 21 | 0.57 -> 8.16 |
| BM-08 | CO_INDEX | KHONG_INDEX | 6 -> 1805 | CO_INDEX ít hơn 300.8 lần | 1 -> 32 | 0.4 -> 25.78 |
| BM-09 | CO_INDEX | KHONG_INDEX | 4 -> 593 | CO_INDEX ít hơn 148.3 lần | 0 -> 5 | 0.49 -> 4.15 |
| BM-10 | CO_INDEX | KHONG_INDEX | 1182 -> 2916 | CO_INDEX ít hơn 2.5 lần | 86 -> 52 | 78.91 -> 39.85 |
| BM-11 | HIEN_TAI | DE_XUAT | 6112 -> 3 | DE_XUAT ít hơn 2,037.3 lần | 15 -> 0 | 10.43 -> 0.38 |
| BP-01 | PARTITION | KHONG_PARTITION | 397 -> 644 | PARTITION ít hơn 1.6 lần | 20 -> 19 | 19.36 -> 17.57 |
| BP-02 | PARTITION | KHONG_PARTITION | 397 -> 644 | PARTITION ít hơn 1.6 lần | 19 -> 18 | 18.07 -> 16.61 |
| BP-03 | PARTITION | KHONG_PARTITION | 1986 -> 1748 | KHONG_PARTITION ít hơn 1.1 lần | 40 -> 25 | 23.92 -> 20.99 |
| BP-04 | PARTITION | KHONG_PARTITION | 35 -> 3 | KHONG_PARTITION ít hơn 11.7 lần | 3 -> 0 | 0.45 -> 0.38 |
| BP-05 | PARTITION | KHONG_PARTITION | 5 -> 3 | KHONG_PARTITION ít hơn 1.7 lần | 1 -> 0 | 0.4 -> 0.28 |
| BP-06 | PARTITION | KHONG_PARTITION | 4643 -> 4676 | gần như nhau | 46 -> 30 | 44.13 -> 28.44 |
