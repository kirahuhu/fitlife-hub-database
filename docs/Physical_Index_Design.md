# Physical Index Design — FitLife Hub

> Dự án: FitLife Hub – Advanced Database Project  
> Môn học: CSC1202 – Cơ sở dữ liệu nâng cao  
> Mã số đồ án: 2627.ADB.01  
> DBMS: Microsoft SQL Server 2022 Developer  
> Trạng thái: **FINALIZED** – Sẵn sàng cho giai đoạn code SQL triển khai  

---

## 1. TỔNG QUAN INDEX

- **Tổng số index:** 48 (bao gồm 6 index CHECKIN)
- **Phân loại:**
  - 16 Primary Key (15 CLUSTERED + 1 NONCLUSTERED CHECKIN)
  - 5 Unique Constraint (4 nonclustered + 1 partitioned unique CHECKIN)
  - 27 Nonclustered Index (business query support)
  - 1 Clustered Index non-PK (CHECKIN TGVao)
- **Partitioned Index:** 2 (IX_CHECKIN_TGVao clustered, IX_CHECKIN_UQ_MaHV_TGVao unique) – aligned
- **Filtered Index:** 5 (IX_CHECKIN_ChuaRa, IX_LICHHENPT_PT, IX_HOADON_TrangThai, IX_GOIDICHVU_TrangThai, IX_DANGKYGOI_TrangThai)
- **Covering Index (INCLUDE):** 23 index có INCLUDE columns

---

## 2. DANH MỤC ĐẦY ĐỦ 48 INDEX

| # | Index Name | Table | Type | Unique | Key Columns | Included Columns | Filter | Partition | Alignment | Workload | Frequency | Rationale | Trade-off |
|---|------------|-------|------|--------|-------------|------------------|--------|-----------|-----------|----------|-----------|-----------|-----------|
| 1 | PK_CHECKIN | CHECKIN | Nonclustered | Có | MaCheckIn | | | Không | Nonaligned | Tra cứu theo mã check-in | Cao | PK, duy nhất MaCheckIn | Chi phí ghi INSERT |
| 2 | CI_CHECKIN_TGVao | CHECKIN | Clustered | Không | TGVao | | | Có | Aligned | Truy vấn check-in theo thời gian | Cao | Lưu dữ liệu theo TGVao, partition elimination | Chi phí ghi khi dữ liệu lớn |
| 3 | IX_CHECKIN_UQ_MaHV_TGVao | CHECKIN | Nonclustered | Có | MaHV, TGVao | | | Có | Aligned | Tra cứu lượt check-in của HV, đảm bảo duy nhất cặp | Trung bình | Khóa ứng viên (MaHV, TGVao) | Chi phí duy trì INSERT/UPDATE |
| 4 | IX_CHECKIN_HV | CHECKIN | Nonclustered | Không | MaHV | MaCN, TGVao, TGRa | | Không | **Nonaligned** (đề xuất) | Tra cứu lịch sử check-in của một hội viên | Trung bình | Covering query lịch sử HV | Lưu trữ bổ sung INCLUDE |
| 5 | IX_CHECKIN_CNVao | CHECKIN | Nonclustered | Không | MaCN, TGVao | MaHV, TGRa, CuaKiemSoat | | Không | **Nonaligned** (đề xuất) | Tra cứu lượt check-in theo chi nhánh và thời gian | Cao | Báo cáo lượt ra vào theo CN | Chi phí ghi INSERT |
| 6 | IX_CHECKIN_ChuaRa | CHECKIN | Nonclustered | Không | MaCN, TGVao | MaHV, CuaKiemSoat | TGRa IS NULL | Không | **Nonaligned** (đề xuất) | Tra cứu hội viên đang trong phòng (chưa check-out) | Cao | Filtered index, chỉ chứa dữ liệu hiện hành | Chỉ hiệu quả khi tỷ lệ chưa ra thấp |
| 7 | PK_HOIVIEN | HOIVIEN | Clustered | Có | MaHV | | | Không | Nonaligned | Tra cứu hội viên theo mã | Cao | PK | - |
| 8 | UK_HOIVIEN_SoDT | HOIVIEN | Nonclustered | Có | SoDT | MaHV, HoTen, HangTV | | Không | Nonaligned | Tra cứu hội viên theo SĐT | Cao | Check-in xác thực qua SĐT/MaThe | - |
| 9 | UK_HOIVIEN_CCCD | HOIVIEN | Nonclustered | Có | CCCD | MaHV | | Không | Nonaligned | Tra cứu hội viên theo CCCD | Trung bình | Đăng ký, xác thực | - |
| 10 | UK_HOIVIEN_MaThe | HOIVIEN | Nonclustered | Có | MaThe | MaHV | | Không | Nonaligned | Tra cứu hội viên theo mã thẻ | Cao | Check-in quét thẻ/RFID | - |
| 11 | IX_HOIVIEN_HangTV | HOIVIEN | Nonclustered | Không | HangTV | MaHV, DiemLoyalty, ChiTieuNam | | Không | Nonaligned | Xét hạng, tra cứu theo hạng | Trung bình | RB04, RB06 | Chi phí cập nhật khi ChiTieuNam thay đổi |
| 12 | PK_HOADON | HOADON | Clustered | Có | MaHD | | | Không | Nonaligned | Tra cứu hóa đơn theo mã | Cao | PK | - |
| 13 | IX_HOADON_HV | HOADON | Nonclustered | Không | MaHV | NgayLap, TongTien, TrangThai | | Không | Nonaligned | Tra cứu hóa đơn của một hội viên | Trung bình | Lịch sử mua hàng | - |
| 14 | IX_HOADON_NgayLap | HOADON | Nonclustered | Không | NgayLap | MaHD, TongTien, TrangThai, MaCN | | Không | Nonaligned | Báo cáo doanh thu theo thời gian | Trung bình | Quy trình 10 (Q10) | - |
| 15 | IX_HOADON_TrangThai | HOADON | Nonclustered | Không | TrangThai | MaHD, NgayLap | TrangThai = N'Đã thanh toán' | Không | Nonaligned | Lọc hóa đơn đã thanh toán | Trung bình | RB05, RB23 | Filtered index, chỉ chứa dữ liệu đã TT |
| 16 | PK_CHITIETBANHANG | CHITIETBANHANG | Clustered | Có | MaCTBH | | | Không | Nonaligned | Tra cứu chi tiết theo mã | Trung bình | PK | - |
| 17 | IX_CTBH_HD | CHITIETBANHANG | Nonclustered | Không | MaHD | MaSP, MaGoi, SoLuong, DonGia | | Không | Nonaligned | Tra cứu chi tiết của hóa đơn | Cao | RB21 tính TongTien | Covering index cho tính tổng tiền |
| 18 | IX_CTBH_SP | CHITIETBANHANG | Nonclustered | Không | MaSP | MaHD, SoLuong, DonGia | | Không | Nonaligned | Báo cáo sản phẩm bán chạy | Trung bình | Quy trình 10 (Q10) | - |
| 19 | IX_CTBH_Goi | CHITIETBANHANG | Nonclustered | Không | MaGoi | MaHD, SoLuong, DonGia | | Không | Nonaligned | Báo cáo gói dịch vụ bán chạy | Trung bình | Quy trình 10 (Q10) | - |
| 20 | PK_SANPHAM | SANPHAM | Clustered | Có | MaSP | | | Không | Nonaligned | Tra cứu sản phẩm theo mã | Trung bình | PK | - |
| 21 | IX_SANPHAM_Loai | SANPHAM | Nonclustered | Không | LoaiSP | TenSP, GiaBan, TrangThaiKD | | Không | Nonaligned | Tra cứu sản phẩm theo loại | Trung bình | Danh mục sản phẩm | - |
| 22 | PK_TONKHO | TONKHO | Clustered | Có | MaCN, MaSP | | | Không | Nonaligned | Tra cứu tồn theo CN và SP | Trung bình | PK ghép | - |
| 23 | IX_TONKHO_SoLuong | TONKHO | Nonclustered | Không | SoLuongTon | NguongTonToiThieu | — | Không | Nonaligned | Cảnh báo tồn thấp | Trung bình | RB16 | **Index thường (không filtered)** – predicate 2 cột không hợp lệ trong filtered index; cần benchmark |
| 24 | IX_TONKHO_MaCN | TONKHO | Nonclustered | Không | MaCN | MaSP, SoLuongTon | | Không | Nonaligned | Tra cứu tồn theo chi nhánh | Trung bình | Quy trình 9 (Q9) | - |
| 25 | PK_CHINHANH | CHINHANH | Clustered | Có | MaCN | | | Không | Nonaligned | Tra cứu chi nhánh theo mã | Trung bình | PK | - |
| 26 | PK_GOIDICHVU | GOIDICHVU | Clustered | Có | MaGoi | | | Không | Nonaligned | Tra cứu gói theo mã | Cao | PK, RB09 | - |
| 27 | IX_GOIDICHVU_Loai | GOIDICHVU | Nonclustered | Không | LoaiGoi | TenGoi, GiaTien, TrangThaiKD | | Không | Nonaligned | Tra cứu gói theo loại | Trung bình | Danh mục gói | - |
| 28 | IX_GOIDICHVU_TrangThai | GOIDICHVU | Nonclustered | Không | TrangThaiKD | MaGoi, TenGoi | TrangThaiKD = N'Đang kinh doanh' | Không | Nonaligned | Chỉ lấy gói đang kinh doanh | Cao | RB12 | Filtered index |
| 29 | PK_GOIPT | GOIPT | Clustered | Có | MaGoi | | | Không | Nonaligned | Tra cứu gói PT theo mã | Trung bình | PK, RB10 | - |
| 30 | PK_NHANVIEN | NHANVIEN | Clustered | Có | MaNV | | | Không | Nonaligned | Tra cứu nhân viên theo mã | Trung bình | PK | - |
| 31 | UK_NHANVIEN_SoDT | NHANVIEN | Nonclustered | Có | SoDT | MaNV, HoTen, ChucVu | | Không | Nonaligned | Tra cứu NV theo SĐT | Trung bình | RB36 | - |
| 32 | IX_NHANVIEN_ChucVu | NHANVIEN | Nonclustered | Không | ChucVu | MaNV, HoTen, LuongCoBan | | Không | Nonaligned | Tra cứu NV theo chức vụ | Trung bình | Quản lý nhân sự | - |
| 33 | PK_HLV | HLV | Clustered | Có | MaNV | | | Không | Nonaligned | Tra cứu HLV theo mã | Trung bình | PK | - |
| 34 | IX_HLV_ChuyenMon | HLV | Nonclustered | Không | ChuyenMon | MaNV, TyLeHoaHong | | Không | Nonaligned | Tra cứu HLV theo chuyên môn | Thấp | Danh mục HLV | - |
| 35 | PK_QUANLYCN | QUANLYCN | Clustered | Có | MaNV | | | Không | Nonaligned | Tra cứu quản lý theo mã NV | Trung bình | PK, MaCN UNIQUE | - |
| 36 | UK_QUANLYCN_MaCN | QUANLYCN | Nonclustered | Có | MaCN | MaNV | | Không | Nonaligned | Tra cứu quản lý theo chi nhánh | Trung bình | Đảm bảo 1-1 | - |
| 37 | PK_CONGTAC | CONGTAC | Clustered | Có | MaNV, MaCN, NgayBD | | | Không | Nonaligned | Tra cứu công tác theo khóa ghép | Trung bình | PK ghép | - |
| 38 | IX_CONGTAC_NV_Ngay | CONGTAC | Nonclustered | Không | MaNV, NgayBD | MaCN, NgayKT, LoaiPhanCong | | Không | Nonaligned | Tra cứu lịch sử công tác của NV | Trung bình | RB37, tính lương | - |
| 39 | IX_CONGTAC_CN_Ngay | CONGTAC | Nonclustered | Không | MaCN, NgayBD | MaNV, NgayKT, LoaiPhanCong | | Không | Nonaligned | Tra cứu công tác theo CN và thời gian | Trung bình | RB37, RB38 | - |
| 40 | IX_LICHHENPT_DKG | LICHHENPT | Nonclustered | Không | MaDKG | MaPT, MaCN, NgayGioTap, TrangThai | | Không | Nonaligned | Tra cứu lịch hẹn theo đăng ký | Trung bình | RB23, RB26 | - |
| 41 | IX_LICHHENPT_PT | LICHHENPT | Nonclustered | Không | MaPT, NgayGioTap | MaCN, TrangThai | TrangThai <> N'Hủy' | Không | Nonaligned | Tra cứu lịch PT, ngăn chặn trùng lịch | Cao | RB28 | Filtered index, trừ lịch đã hủy |
| 42 | IX_LICHHENPT_CN | LICHHENPT | Nonclustered | Không | MaCN, NgayGioTap | MaPT, TrangThai | | Không | Nonaligned | Tra cứu lịch hẹn theo chi nhánh | Trung bình | Quy trình 7 (Q7) | - |
| 43 | IX_DANGKYGOI_HV | DANGKYGOI | Nonclustered | Không | MaHV | MaGoi, NgayBD, NgayHetHan, TrangThai, SoBuoiConLai | | Không | Nonaligned | Tra cứu gói đã đăng ký của HV | Cao | RB23, RB24, RB26 | - |
| 44 | IX_DANGKYGOI_Goi | DANGKYGOI | Nonclustered | Không | MaGoi, NgayBD, NgayHetHan | MaHV, TrangThai, SoBuoiConLai | | Không | Nonaligned | Tra cứu đăng ký theo gói và thời gian | Trung bình | RB24 | - |
| 45 | IX_DANGKYGOI_TrangThai | DANGKYGOI | Nonclustered | Không | TrangThai | MaHV, MaGoi | TrangThai = N'Đang hoạt động' | Không | Nonaligned | Chỉ lấy đăng ký đang hoạt động | Cao | RB23, RB32 | Filtered index |

**Lưu ý quan trọng về 3 index CHECKIN (4, 5, 6):**
- Thiết kế §11.1 yêu cầu: **Nonaligned / nonpartitioned**
- Thực tế SQL Server 2022: Tự động đặt **Partitioned / Aligned** (data_space 65601 / PS_CheckIn_ByMonth)
- Không thể force nonpartitioned qua `CREATE INDEX ... ON dbo.CHECKIN` (đã kiểm chứng)
- Ghi nhận là khác biệt môi trường, **KHÔNG** sửa spec/docs gốc
- Xem Decision Log để quyết định có chấp nhận hay không

---

## 3. NHÓM INDEX THEO 5 VẤN ĐỀ HIỆU NĂNG

### Vấn đề 1: Check-in giờ cao điểm (>10.000 lượt đồng thời, tra cứu <50ms)
- **UK_HOIVIEN_MaThe**, **UK_HOIVIEN_SoDT**: Tra cứu HV nhanh khi check-in
- **IX_CHECKIN_CNVao**: Tra cứu lượt check-in theo CN và thời gian
- **IX_CHECKIN_ChuaRa**: Tra cứu HV đang trong phòng (filtered)
- **CI_CHECKIN_TGVao**: Lưu dữ liệu theo TGVao, partition elimination

### Vấn đề 2: Đặt lịch PT và ngăn chặn Overbooking
- **IX_LICHHENPT_PT**: Tra cứu lịch PT theo PT và thời gian, filtered trừ lịch đã hủy
- **IX_LICHHENPT_DKG**: Tra cứu lịch hẹn theo đăng ký gói

### Vấn đề 3: Bùng nổ dữ liệu Log & Báo cáo doanh thu chậm
- **CI_CHECKIN_TGVao**: Partitioned theo TGVao, partition elimination
- **IX_HOADON_NgayLap**: Báo cáo doanh thu theo thời gian
- **IX_CTBH_HD**: Tính tổng tiền hóa đơn nhanh

### Vấn đề 4: Tính điểm Loyalty, tổng chi tiêu và xét hạng
- **IX_HOIVIEN_HangTV**: Tra cứu hạng hội viên
- **IX_HOADON_TrangThai**: Lọc hóa đơn đã thanh toán (filtered)
- **IX_CTBH_HD**: Tính TongTien từ chi tiết

### Vấn đề 5: Tra cứu lịch sử công tác để tính lương và hoa hồng PT
- **IX_CONGTAC_NV_Ngay**: Tra cứu lịch sử công tác của NV theo thời gian
- **IX_CONGTAC_CN_Ngay**: Tra cứu công tác theo CN và thời gian

---

## 4. ĐÁNH GIÁ CHI PHÍ INDEX

| Index | Read Benefit | Write Cost (INSERT/UPDATE/DELETE) | Partition Maintenance | Net Assessment |
|-------|--------------|-----------------------------------|----------------------|----------------|
| PK_CHECKIN | Tra cứu MaCheckIn O(log n) | Thấp (single column) | Không (nonaligned) | ✅ Bắt buộc |
| CI_CHECKIN_TGVao | Partition elimination, range scan | Trung bình (partitioned) | Split/merge rebuild | ✅ Bắt buộc (Phương án A) |
| IX_CHECKIN_UQ_MaHV_TGVao | Unique enforcement, seek | Trung bình (composite + partitioned) | Split/merge rebuild | ✅ Bắt buộc (candidate key) |
| IX_CHECKIN_HV | Covering seek by MaHV | Thấp (single key + include) | Không (nonaligned đề xuất) | ✅ Workload S2, S7 |
| IX_CHECKIN_CNVao | Seek by CN + time | Thấp (composite) | Không (nonaligned đề xuất) | ✅ Workload S1, S7 |
| IX_CHECKIN_ChuaRa | Filtered – tiny size khi ít HV chưa ra | Rất thấp (chỉ TGRa IS NULL) | Không (nonaligned đề xuất) | ✅ Workload S8 |
| IX_HOADON_TrangThai | Filtered – chỉ HD đã TT | Thấp | Không | ✅ RB05, RB23 |
| IX_GOIDICHVU_TrangThai | Filtered – chỉ gói Đang KD | Thấp | Không | ✅ RB12 |
| IX_DANGKYGOI_TrangThai | Filtered – chỉ DKG Đang HD | Thấp | Không | ✅ RB23, RB32 |
| IX_LICHHENPT_PT | Filtered – trừ lịch Hủy | Thấp | Không | ✅ RB28 |
| IX_TONKHO_SoLuong | Index thường (không filtered) | Trung bình | Không | ⚠️ **Cần benchmark** |

---

## 5. NGUYÊN TẮC THIẾT KẾ INDEX (TỪ SPEC §8)

1. **Không tạo index trùng lặp** – Kiểm tra sys.indexes trước khi CREATE
2. **Không tạo index chỉ vì cột xuất hiện trong FK** – Chỉ tạo khi workload hỗ trợ
3. **Thứ tự cột Composite Index** – Cột selectivity cao đặt trước (MaCN trước TGVao trong IX_CHECKIN_CNVao)
4. **Covering Index** – Dùng INCLUDE cho các cột SELECT thường xuyên, tránh Key Lookup
5. **Filtered Index** – Ưu tiên khi predicate cố định lọc bỏ phần lớn dữ liệu (TrangThai, TGRa IS NULL)
6. **Phân tích chi phí WRITE** – Mỗi index tăng chi phí INSERT/UPDATE/DELETE; cân đối với read benefit
7. **Liên kết workload** – Mỗi index phải map đến ít nhất một truy vấn nghiệp vụ cụ thể

---

## 6. INDEX DEVIATION CẦN QUYẾT ĐỊNH

| Index | Spec §11.1 | Thực tế Engine | Khuyến nghị |
|-------|------------|----------------|-------------|
| IX_CHECKIN_HV | Nonaligned / nonpartitioned | Partitioned / Aligned | Chấp nhận engine behavior (không force được); ghi nhận deviation |
| IX_CHECKIN_CNVao | Nonaligned / nonpartitioned | Partitioned / Aligned | Chấp nhận engine behavior; ghi nhận deviation |
| IX_CHECKIN_ChuaRa | Nonaligned / nonpartitioned | Partitioned / Aligned | Chấp nhận engine behavior; ghi nhận deviation |

**Lý do:** SQL Server 2022 tự aligned nonclustered index trên bảng partitioned khi index không chứa cột partition nhưng được tạo trên partitioned table. Không có option `ON [PRIMARY]` để force nonpartitioned cho index trên partitioned table.

---

## 7. INDEX PENDING TEAM APPROVAL

| Index | Table | Lý do | Trạng thái |
|-------|-------|-------|------------|
| IX_TONKHO_SoLuong (filtered) | TONKHO | Predicate `SoLuongTon <= NguongTonToiThieu` (2 cột) không hợp lệ trong filtered index SQL Server. Hiện dùng index thường. Cần benchmark để xác nhận có đủ tốt không. | **PENDING BENCHMARK** |
| Partition HOADON (NgayLap) | HOADON | Đề xuất §9.4.1 – dữ liệu giao dịch hàng ngày, báo cáo doanh thu | **PENDING TEAM APPROVAL** |
| Partition DANGKYGOI (NgayBD/NguyetHan) | DANGKYGOI | Đề xuất §9.4.2 – lịch sử đăng ký gói | **PENDING TEAM APPROVAL** |
| Partition LICHHENPT (NgayGioTap) | LICHHENPT | Đề xuất §9.4.3 – lịch hẹn PT theo thời gian | **PENDING TEAM APPROVAL** |

---

## 8. LỊCH SỬ THAY ĐỔI

| Phiên bản | Ngày | Người tạo | Mô tả |
|-----------|------|-----------|-------|
| 1.0 | 2026-12-17 | AI Agent | Tạo từ Physical Design Specification §11, 04_Indexes.sql, và audit report |

---

**KẾT THÚC TÀI LIỆU – Physical Index Design**