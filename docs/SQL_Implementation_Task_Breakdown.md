# SQL Implementation Task Breakdown — FitLife Hub

> Dự án: FitLife Hub – Advanced Database Project  
> Môn học: CSC12002 – Cơ sở dữ liệu nâng cao  
> Mã số đồ án: 2627.ADB.01  
> DBMS: Microsoft SQL Server 2022 Developer  
> Trạng thái: **FINALIZED** – Sẵn sàng phân công cho 4 thành viên nhóm  

---

## 1. TỔNG QUAN PHÂN CÔNG

| Thành viên | MSSV | Vai trò chính | Mảng phụ trách (theo thiết kế logic) |
|------------|------|---------------|--------------------------------------|
| Lương Minh Khôi | 24127064 | Database Engineer | Hội viên: HOIVIEN, DANGKYGOI, CHECKIN, LICHHENPT (RB01-RB06, RB23-RB24, RB32-RB35) |
| Phạm Lâm Quyền | 24127116 | Team Lead + DB Engineer | Bán hàng: HOADON, CHITIETBANHANG, SANPHAM, TONKHO (RB11, RB13-RB22) |
| Trần Nhật Đăng | 24127339 | DB Engineer | Chi nhánh & Danh mục: CHINHANH, CHINHANH_TIENICH, GOIDICHVU, GOIPT (RB07-RB10, RB12) |
| Phan Ngọc Duy | 24127354 | DB Engineer | Nhân sự: NHANVIEN, HLV, QUANLYCN, CONGTAC (RB25-RB31, RB36-RB38) |

**Lưu ý:** Mỗi thành viên chịu trách nhiệm end-to-end cho mảng của mình: thiết kế chi tiết → viết SQL → test → document → review code của nhau.

---

## 2. TASK BREAKDOWN CHI TIẾT

### PHASE 1: FOUNDATION (Week 1-2) – Team Lead điều phối, all hands on deck

| Task ID | Task Name | Assignee | Dependencies | Deliverable | Acceptance Criteria |
|---------|-----------|----------|--------------|-------------|---------------------|
| F-01 | Tạo Database & Partition CHECKIN | Team Lead | - | `00_CreateDatabase.sql`, `01_Partitioning_CheckIn.sql` | `05_VerifySchema.sql` PF/PS CHECKIN PASS |
| F-02 | Tạo 16 bảng | All (chia mảng) | F-01 | `02_CreateTables.sql` | 16 tables created, schema match spec |
| F-03 | Tạo Constraints (PK/FK/UK/CHECK/DEFAULT) | All (chia mảng) | F-02 | `03_Constraints.sql` | 16 PK, 23 FK, 5 UK, 46 CHECK, 12 DEFAULT |
| F-04 | Tạo 48 Index (kể 6 CHECKIN) | All (chia mảng) | F-03 | `04_Indexes.sql` | 48 indexes created, aligned/partitioned đúng |
| F-05 | Verify Schema | Team Lead | F-04 | `05_VerifySchema.sql` | EXIT 0, all checks PASS |
| F-06 | Seed Reference Data (583 rows) | All (chia mảng) | F-05 | `01_SeedReferenceData.sql` | 11 tables = 583 rows, 0 orphan, RB10/RB38 valid |
| F-07 | Verify Seed & Baseline | Team Lead | F-06 | Test run + Log | 5 transaction tables = 0, Loyalty/TONKHO baseline OK |

### PHASE 2: PROGRAMMABLE OBJECTS (Week 3-5) – Theo mảng nghiệp vụ

#### Mảng Hội viên (Lương Minh Khôi - 24127064)

| Task ID | Task Name | Dependencies | Deliverable | Acceptance Criteria |
|---------|-----------|--------------|-------------|---------------------|
| HV-01 | TVP `TTp_ChiTietHoaDon` | Phase 1 | `01_TTp_ChiTietHoaDon.sql` | Type created, 3 columns |
| HV-02 | Sequence `Seq_MaHD` | Phase 1 | `02_Seq_MaHD.sql` | Sequence created, no cycle, cache 50 |
| HV-03 | `sp_LapHoaDon` (core) | HV-01, HV-02 | `03_sp_LapHoaDon.sql` | 15/15 test PASS, transaction savepoint/XACT_STATE đúng |
| HV-04 | Sequences `Seq_MaDKG`, `Seq_MaLH` | Phase 1 | `04_Sequences_Extra.sql` | 2 sequences created |
| HV-05 | `sp_ThanhToanHoaDon` | HV-03, HV-04 | `05_sp_ThanhToanHoaDon.sql` | 8/8 test PASS, idempotent, Loyalty/ChiTieuNam cập nhật |
| HV-06 | `sp_DatLichPT` + applock | Phase 1 | `06_sp_DatLichPT.sql` | 7/7 test PASS, applock serialize, overlap check |
| HV-07 | Functions `fn_KiemTraQuyenCheckIn`, `fn_LayChiNhanhTheoThoiDiem` | Phase 1 | `09_functions.sql` | 2 inline TVF created, test PASS |
| HV-08 | `sp_CheckIn`, `sp_CheckOut` | Phase 1 | `10_sp_CheckIn.sql`, `11_sp_CheckOut.sql` | Test PASS, <50ms target logic |
| HV-09 | Trigger `trg_LICHHENPT_KhongTrungLich` | Phase 1 | `12_trg_LICHHENPT_KhongTrungLich.sql` | Test PASS, 60min overlap guard |
| HV-10 | Views `vw_HoVien_GoiHieuLich`, `vw_HoaDon_ThanhToan`, `vw_Checkin_Stats`, `vw_LichSuCongTac` | Phase 1 | `13_views.sql` | 4 views created, query đúng |
| HV-10 | Test Suite `Test_sp_LapHoaDon.sql` (15 cases) | HV-03 | `tests/Functional/Test_sp_LapHoaDon.sql` | 15/15 PASS |
| HV-11 | Test Suite `Test_sp_ThanhToanHoaDon.sql` (8 cases) | HV-05 | `tests/Functional/Test_sp_ThanhToanHoaDon.sql` | 8/8 PASS |
| HV-12 | Test Suite `Test_sp_DatLichPT.sql` (7 cases) | HV-06 | `tests/Functional/Test_sp_DatLichPT.sql` | 7/7 PASS |
| HV-13 | Test Suite `Test_CheckIn_Functions_Trigger.sql` | HV-07, HV-08, HV-09 | `tests/Functional/Test_CheckIn_Functions_Trigger.sql` | PASS (assertions + trigger guard) |

#### Mảng Bán hàng (Phạm Lâm Quyền - 24127116)

| Task ID | Task Name | Dependencies | Deliverable | Acceptance Criteria |
|---------|-----------|--------------|-------------|---------------------|
| BH-01 | Review & verify `sp_LapHoaDon` stock check logic (RB14) | HV-03 | Code review comment | Early check + final check đúng |
| BH-02 | Review & verify `sp_ThanhToanHoaDon` stock deduction (RB15) | HV-05 | Code review comment | DaTruKho flag, idempotent |
| BH-03 | Review Loyalty calculation (RB05, RB06) | HV-05 | Code review comment | 1 điểm/100k, floor, không đổi HangTV |
| BH-04 | Verify `sp_LapHoaDon` XOR constraint (RB22) | HV-03 | Code review comment | TVP validation đúng |
| BH-04 | Verify `sp_ThanhToanHoaDon` DKG creation (RB23) | HV-05 | Code review comment | PT 1-1 có SoBuoiConLai từ GOIPT |

#### Mảng Chi nhánh & Danh mục (Trần Nhật Đăng - 24127339)

| Task ID | Task Name | Dependencies | Deliverable | Acceptance Criteria |
|---------|-----------|--------------|-------------|---------------------|
| CN-01 | Verify `sp_LapHoaDon` RB12 (chỉ hàng Đang KD) | HV-03 | Code review comment | GOIDICHVU/SANPHAM TrangThaiKD check |
| CN-02 | Verify `sp_ThanhToanHoaDon` RB10 (PT 1-1 → GOIPT) | HV-05 | Code review comment | DKG có SoBuoiConLai từ GOIPT.SoBuoiPT |
| CN-03 | Trigger `trg_GOIDICHVU_GoiPT` (RB10) – PENDING APPROVAL | Phase 1 approval | `20_trg_GOIDICHVU_GoiPT.sql` (NEW) | Chờ nhóm xác nhận |

#### Mảng Nhân sự (Phan Ngọc Duy - 24127354)

| Task ID | Task Name | Dependencies | Deliverable | Acceptance Criteria |
|---------|-----------|--------------|-------------|---------------------|
| NS-01 | Verify `sp_DatLichPT` RB27 (CONGTAC check) | HV-06 | Code review comment | PT phải có CONGTAC tại CN ngày tập |
| NS-02 | Trigger `trg_HOADON_ThanhToan` (RB04, RB06, RB23) | Phase 1 | `14_trg_HOADON_ThanhToan.sql` (NEW) | Auto kích hoạt gói, cộng điểm, cập nhật hạng |
| NS-03 | Trigger `trg_CHITIETBANHANG_TruKho` (RB13, RB14) | Phase 1 | `15_trg_CHITIETBANHANG_TruKho.sql` (NEW) | Stock check trước INSERT/UPDATE CTBH |
| NS-04 | Trigger `trg_HOADON_DaTruKho` (RB15) | Phase 1 | `16_trg_HOADON_DaTruKho.sql` (NEW) | Đảm bảo trừ kho 1 lần |
| NS-05 | Trigger `trg_CHECKIN_BatDau` (RB32, RB33) | Phase 1 | `17_trg_CHECKIN_BatDau.sql` (NEW) | Kiểm tra điều kiện check-in trước INSERT |
| NS-06 | Trigger `trg_CHECKIN_KhongSuaLog` (RB35) | Phase 1 | `18_trg_CHECKIN_KhongSuaLog.sql` (NEW) | Bảo vệ MaHV, MaCN, TGVao, CuaKiemSoat |
| NS-07 | Trigger `trg_DANGKYGOI_KiemTraHD` (MaHV consistency) | Phase 1 | `19_trg_DANGKYGOI_KiemTraHD.sql` (NEW) | MaHV trong DKG khớp HD tham chiếu |
| NS-08 | Trigger `trg_GOIDICHVU_GoiPT` (RB10) | Phase 1 + approval | `20_trg_GOIDICHVU_GoiPT.sql` (NEW) | Chờ nhóm xác nhận |
| NS-09 | SP `sp_HuyLichPT` (RB29) | Phase 1 | `21_sp_HuyLichPT.sql` (NEW) | Chỉ hủy 'Đã đặt', giải phóng khung giờ |
| NS-10 | SP `sp_XacNhanHoanTap` (RB30, RB31) | Phase 1 | `22_sp_XacNhanHoanTap.sql` (NEW) | Giảm SoBuoiConLai 1, ghi điểm đánh giá |
| NS-11 | SP `sp_DieuChuyenNV` (RB36, RB37, RB38) | Phase 1 | `23_sp_DieuChuyenNV.sql` (NEW) | Ghi NgayKT cũ, thêm dòng mới, check overlap |
| NS-12 | SP `sp_CapNhatDuLieuTongHop` (pending approval) | Phase 1 + approval | `24_sp_CapNhatDuLieuTongHop.sql` (NEW) | Chờ nhóm xác nhận |

---

### PHASE 3: QUERY SCENARIOS (Week 6) – All members

| Task ID | Task Name | Assignee | Deliverable | Acceptance Criteria |
|---------|-----------|----------|-------------|---------------------|
| QS-01 | Scenario 01: Tra cứu hội viên | 24127064 | `Scenario_01_TraCuuHoiVien.sql` | SELECT + View, Index seek < 50ms |
| QS-02 | Scenario 02: Tra cứu danh mục | 24127339 | `Scenario_02_TraCuuDanhMuc.sql` | Filtered index seek |
| QS-03 | Scenario 03: Lập hóa đơn | 24127064 | `Scenario_03_LapHoaDon.sql` | EXEC sp_LapHoaDon |
| QS-04 | Scenario 04: Thanh toán/Kho/Loyalty | 24127116 | `Scenario_04_ThanhToan_Kho_Loyalty.sql` | EXEC sp_ThanhToanHoaDon |
| QS-05 | Scenario 05: Đặt lịch PT chống overlap | 24127064 | `Scenario_05_DatLichPT_ChongOverlap.sql` | EXEC sp_DatLichPT |
| QS-06 | Scenario 06: Check-in/Check-out | 24127064 | `Scenario_06_CheckIn_CheckOut.sql` | EXEC sp_CheckIn/Out |
| QS-07 | Scenario 07: Lịch sử Check-in | 24127064 | `Scenario_07_LichSuCheckIn.sql` | Partition elimination |
| QS-08 | Scenario 08: Tồn kho/Cảnh báo | 24127116 | `Scenario_08_TonKho_CanhBao.sql` | IX_TONKHO_SoLuong benchmark |
| QS-09 | Scenario 09: Doanh thu theo CN/Tháng | 24127116 | `Scenario_09_DoanhThu_TheoCN_Thang.sql` | Group By + Covering index |
| QS-10 | Scenario 10: Hiệu suất PT/Hoa hồng/Công tác | 24127354 | `Scenario_10_HieuSuatPT_HoaHong_CongTac.sql` | Function + Join + Group By |

**Mỗi file Scenario phải có:** Setup fixture (nếu cần), Main query/EXEC, Cleanup, Comment hướng dẫn chạy, Expected output format.

---

### PHASE 4: TESTS (Week 7) – All members

| Task ID | Task Name | Assignee | Deliverable | Acceptance Criteria |
|---------|-----------|----------|-------------|---------------------|
| TE-01 | Concurrency Test: PT Overbooking (2-session) | 24127064 | `Test_PT_Overbooking_Concurrency.sql` | A: SUCCESS, B: 53008; 0 deadlock |
| TE-02 | Concurrency Test: Payment Double-Submit | 24127116 | `Test_Payment_Concurrency.sql` | Idempotent, stock -1 only once |
| TE-03 | Concurrency Test: Stock Race Condition | 24127116 | `Test_Stock_Concurrency.sql` | A SUCCESS (stock=0), B: 52006 |
| TE-04 | Concurrency Test: Check-in Concurrent | 24127064 | `Test_CheckIn_Concurrency.sql` | A SUCCESS, B: 54002 |
| TE-05 | Load Test 10k Check-in (optional) | 24127064 | `LoadTest_10k_CheckIn.sql` | Avg < 50ms, 0 error 1205 |
| TE-06 | Schema Verification Test | Team Lead | `05_VerifySchema.sql` re-run | EXIT 0, all checks PASS |
| TE-07 | Data Integrity Test (Orphan, Negative, RB10/38) | All | Custom queries | 0 orphan, 0 negative, RB10/38 valid |

---

### PHASE 5: BENCHMARK (Week 8) – Team Lead + 1 member

| Task ID | Task Name | Assignee | Deliverable | Acceptance Criteria |
|---------|-----------|----------|-------------|---------------------|
| BM-01 | Fix `02_Generate_PerfData.sql` timeout issue | Team Lead | Fixed script | Generate 612k rows < 5 min |
| BM-02 | Generate Perf Data (612k rows) | 24127116 | `perf.*` populated | 300k CHECKIN, 70k HOADON, etc. |
| BM-03 | Validate Perf Data | 24127116 | `03_Validate_PerfData.sql` | 0 orphan, 0 negative, 14 partitions |
| BM-04 | Run Benchmark Queries (10 BM) | 24127116 | `05_Benchmark_Run.sql` output | STATISTICS IO/TIME/XML captured |
| BM-05 | Collect Execution Plans | 24127116 | `results/Execution_Plans/*.sqlplan` | 10 plans saved |
| BM-06 | Parse Metrics & Comparison | 24127116 | `Benchmark_Metrics.csv` | Before/After index, partition elimination |
| BM-07 | Update Benchmark Report | 24127116 | `Physical_Design_Benchmark_Report.md` | Real numbers, no fabricated data |

---

### PHASE 6: DOCUMENTATION & GITHUB (Week 9) – All members

| Task ID | Task Name | Assignee | Deliverable | Acceptance Criteria |
|---------|-----------|----------|-------------|---------------------|
| DC-01 | Finalize all design docs (18 files) | All | `docs/*.md` | Complete, consistent, no conflict |
| DC-02 | Update Traceability Matrix (38 RB) | 24127116 | `Physical_Design_Traceability_Matrix.md` | 38 rows, all mapped |
| DC-03 | Update Decision Log | Team Lead | `Decision_Log.md` | All decisions logged |
| DC-04 | Update Execution Report | Team Lead | `reports/Final_Report/Execution_Report.md` | Full history |
| DC-05 | Update README.md | Team Lead | `README.md` | GitHub ready |
| DC-06 | GitHub Repo Setup | Team Lead | Branch protection, CI, Issue templates | Ready for collaboration |
| DC-07 | Evidence Collection | All | `results/` populated | Logs, Plans, Screenshots, CSV |

---

### PHASE 7: FINAL QUALITY GATE (Week 10) – Team Lead review

| Task ID | Task Name | Acceptance Criteria |
|---------|-----------|---------------------|
| QG-01 | All 18 design docs complete & consistent | No TODO, no conflict |
| QG-02 | Traceability Matrix 38 RB all mapped | 100% coverage |
| QG-03 | 4 Functional Test Suites PASS | 38/38 cases |
| QG-04 | Concurrency Tests PASS (4/4) | 0 deadlock |
| QG-05 | Benchmark real numbers captured | No fabricated data |
| QG-06 | GitHub repo ready (branch protection, CI, templates) | Clone & run successfully |
| QG-07 | All evidence in `results/` organized | Logs, Plans, Screenshots, CSV |
| QG-08 | No hardcoded passwords/connection strings in repo | Clean |

---

## 3. RACI MATRIX (RESPONSIBLE / ACCOUNTABLE / CONSULTED / INFORMED)

| Task Group | 24127064 (Khôi) | 24127116 (Quyền - TL) | 24127339 (Đăng) | 24127354 (Duy) |
|------------|-----------------|----------------------|-----------------|----------------|
| Foundation (F-01..F-07) | R | A | R | R |
| Hội viên Objects (HV-01..HV-13) | R/A | C | I | I |
| Bán hàng Review (BH-01..BH-04) | C | R/A | I | I |
| Chi nhánh/Danh mục (CN-01..CN-03) | I | C | R/A | I |
| Nhân sự Triggers/SPs (NS-01..NS-12) | I | C | C | R/A |
| Query Scenarios (QS-01..QS-10) | R (01,03,05,06,07) | R (04,08,09) | R (02) | R (10) |
| Concurrency Tests (TE-01..TE-05) | R (01,04) | R (02,03) | I | I |
| Benchmark (BM-01..BM-07) | I | R/A | I | I |
| Documentation (DC-01..DC-07) | R | A | R | R |

**Legend:** R = Responsible (thực hiện), A = Accountable (chịu trách nhiệm cuối cùng), C = Consulted (tham khảo ý kiến), I = Informed (biết kết quả)

---

## 4. MILESTONES & DEADLINES

| Milestone | Target Date | Deliverables |
|-----------|-------------|--------------|
| M1: Foundation Ready | Week 2 | DB, Tables, Constraints, Indexes, Partition, Seed Data |
| M2: Programmable Objects Ready | Week 5 | 5 SP, 2 TVF, 1 Trigger, 4 Views, 3 Sequences, 1 TVP |
| M3: Test Suites PASS | Week 6 | 4 test suites = 38 cases PASS |
| M4: Query Scenarios Ready | Week 6 | 10 Scenario files executable |
| M5: Concurrency Tests PASS | Week 7 | 4/4 concurrency cases PASS |
| M6: Benchmark Complete | Week 8 | Real metrics, Execution Plans, Report |
| M7: Documentation & GitHub Ready | Week 9 | 18 docs, Repo ready, Evidence organized |
| M8: Final Quality Gate | Week 10 | All QG criteria PASS |

---

## 5. COMMUNICATION PLAN

| Ceremony | Tần suất | Tham gia | Mục đích |
|----------|----------|----------|----------|
| Daily Standup | Hàng ngày 15p | All | Sync progress, blockers |
| Sprint Planning | Tuần đầu | All | Phân task, estimate |
| Sprint Review | Tuần cuối | All + GVHD (tùy chọn) | Demo, feedback |
| Retrospective | Tuần cuối | All | Cải thiện process |
| Code Review | Mỗi PR | Reviewer + Author | Quality gate |
| Design Review | Cần thiết | All + GVHD | Kiến trúc, quyết định lớn |

**Tools:** GitHub Issues/Projects cho task tracking, Discord/Teams cho chat, Google Meet cho meeting.

---

## 6. RISK MITIGATION

| Risk | Probability | Impact | Mitigation |
|------|-------------|--------|------------|
| Benchmark data generation timeout | High | High | Chia batch nhỏ, dùng `perf.Numbers`, tối ưu INSERT |
| Concurrency test flaky | Medium | High | Chạy multiple times, increase lock timeout, isolate fixture |
| RB10/RB24/RB29/RB30/RB35/RB38 pending approval | High | Medium | Sớm gửi nhóm/GVHD phê duyệt, chuẩn bị 2 options |
| Data integrity violation seed | Low | High | Idempotent seed, FK/CHECK enforce, validate script |
| Git conflict on sql files | Medium | Medium | Small PR, frequent sync, file ownership per mảng |
| Scope creep (thêm object không trong spec) | Medium | Medium | Change control: chỉ thêm sau khi cập nhật Decision Log + Traceability |

---

## 7. LỊCH SỬ THAY ĐỔI

| Phiên bản | Ngày | Người tạo | Mô tả |
|-----------|------|-----------|-------|
| 1.0 | 2026-12-17 | AI Agent | Tạo từ SQL_Implementation_Roadmap, audit report, project structure |

---

**KẾT THÚC TÀI LIỆU – SQL Implementation Task Breakdown**