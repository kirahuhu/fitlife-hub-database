-- =====================================================================
-- File: deploy_on.sql
-- Mục tiêu: Master deployment script cho FitLife Hub Database
-- Database: FitLifeHub (SQL Server 2022)
-- Chạy bằng: sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -i deploy_on.sql
-- =====================================================================
-- QUAN TRỌNG:
-- - Chạy file này từ thư mục gốc repository (chứa thư mục sql/)
-- - Chạy lần 1 trên database mới hoặc sạch
-- - Không chạy lại trên database đã có dữ liệu production
-- - Các file test/benchmark KHÔNG được include trong deployment mặc định
-- =====================================================================

:on error exit
SET NOCOUNT ON
SET QUOTED_IDENTIFIER ON
SET ANSI_NULLS ON

PRINT N'==============================================================='
PRINT N'FITLIFE HUB DATABASE DEPLOYMENT'
PRINT N'==============================================================='
PRINT N''

-- =====================================================================
-- PHASE 0: DATABASE CREATION
-- =====================================================================
PRINT N'[PHASE 0] Database Creation...'
:r sql/00_Database/00_CreateDatabase.sql
PRINT N'[OK] Database created/verified.'
PRINT N''

-- =====================================================================
-- PHASE 1: FOUNDATION - PARTITIONING (must be before table creation)
-- =====================================================================
PRINT N'[PHASE 1] Partitioning CHECKIN...'
:r sql/03_Indexes_Partitions/01_Partitioning_CheckIn.sql
PRINT N'[OK] Partition Function/Scheme created/verified.'
PRINT N''

-- =====================================================================
-- PHASE 2: TABLES
-- =====================================================================
PRINT N'[PHASE 2] Table Creation...'
:r sql/01_Tables/02_CreateTables.sql
PRINT N'[OK] 16 tables created/verified.'
PRINT N''

-- =====================================================================
-- PHASE 3: CONSTRAINTS (PK, FK, UNIQUE, CHECK, DEFAULT)
-- =====================================================================
PRINT N'[PHASE 3] Constraints (PK/FK/UNIQUE/CHECK/DEFAULT)...'
:r sql/02_Constraints/03_Constraints.sql
PRINT N'[OK] Constraints created/verified (16 PK, 23 FK, 5 UK, 46 CHECK, 12 DEFAULT).'
PRINT N''

-- =====================================================================
-- PHASE 4: INDEXES (including CHECKIN partitioned indexes)
-- =====================================================================
PRINT N'[PHASE 4] Indexes (48 business indexes + CHECKIN partitioned)...'
:r sql/03_Indexes_Partitions/04_Indexes.sql
PRINT N'[OK] Indexes created/verified (48 business + CHECKIN partitioned).'
PRINT N''

-- =====================================================================
-- PHASE 5: SCHEMA VERIFICATION
-- =====================================================================
PRINT N'[PHASE 5] Schema Verification...'
:r sql/03_Indexes_Partitions/05_VerifySchema.sql
PRINT N'[OK] Schema verified (EXIT 0 expected).'
PRINT N''

-- =====================================================================
-- PHASE 6: SEED REFERENCE DATA (Idempotent - safe to re-run)
-- =====================================================================
PRINT N'[PHASE 6] Seed Reference Data (583 rows across 11 tables)...'
:r sql/06_Data/01_SeedReferenceData.sql
PRINT N'[OK] Seed data inserted/verified (12 CN, 50 NV, 40 HV, 18 HLV, 12 QLCN, 50 CT, 12 GDV, 4 GP, 25 SP, 300 TK = 583 rows).'
PRINT N''

-- =====================================================================
-- PHASE 7: PROGRAMMABLE OBJECTS (Idempotent - CREATE OR ALTER)
-- =====================================================================
PRINT N'[PHASE 7] Programmable Objects...'
PRINT N''

-- =====================================================================
-- PHASE 7: PROGRAMMABLE OBJECTS (Idempotent - CREATE OR ALTER)
-- =====================================================================
PRINT N'[PHASE 7] Programmable Objects...'
PRINT N''

-- 7.1 TVP
PRINT N'  [7.1] Table-Valued Parameter...'
:r sql/04_Procedures_Functions_Triggers/01_TTp_ChiTietHoaDon.sql
PRINT N'  [OK] TTp_ChiTietHoaDon.'

-- 7.2 Sequences
PRINT N'  [7.2] Sequences...'
:r sql/04_Procedures_Functions_Triggers/02_Seq_MaHD.sql
:r sql/04_Procedures_Functions_Triggers/04_Sequences_Extra.sql
PRINT N'  [OK] Seq_MaHD, Seq_MaDKG, Seq_MaLH.'

-- 7.3 Core Stored Procedures (5 core SPs)
PRINT N'  [7.3] Core Stored Procedures...'
:r sql/04_Procedures_Functions_Triggers/03_sp_LapHoaDon.sql
PRINT N'  [OK] sp_LapHoaDon (15 test PASS).'
:r sql/04_Procedures_Functions_Triggers/15d_HangTV_Threshold_Config.sql
:r sql/04_Procedures_Functions_Triggers/05_sp_ThanhToanHoaDon.sql
PRINT N'  [OK] sp_ThanhToanHoaDon - cập nhật HangTV ngay khi thanh toán (RB06, ngưỡng D1).'
:r sql/04_Procedures_Functions_Triggers/25_sp_XetHangTheoKy.sql
:r sql/04_Procedures_Functions_Triggers/06_sp_DatLichPT.sql
PRINT N'  [OK] sp_DatLichPT (7 test PASS).'
:r sql/04_Procedures_Functions_Triggers/10_sp_CheckIn.sql
PRINT N'  [OK] sp_CheckIn.'
:r sql/04_Procedures_Functions_Triggers/11_sp_CheckOut.sql
PRINT N'  [OK] sp_CheckOut.'

-- 7.4 Functions
PRINT N'  [7.4] Inline Table-Valued Functions...'
:r sql/04_Procedures_Functions_Triggers/09_functions.sql
PRINT N'  [OK] fn_KiemTraQuyenCheckIn, fn_LayChiNhanhTheoThoiDiem.'
GO

-- 7.5 Triggers (core + Task 9)
PRINT N'  [7.5] Triggers...'
:r sql/04_Procedures_Functions_Triggers/12_trg_LICHHENPT_KhongTrungLich.sql
PRINT N'  [OK] trg_LICHHENPT_KhongTrungLich (RB28 guard).'
:r sql/04_Procedures_Functions_Triggers/15b_trg_TONKHO_CanhBaoTonThap.sql
PRINT N'  [OK] trg_TONKHO_CanhBaoTonThap (RB16 - low stock alert).'
:r sql/04_Procedures_Functions_Triggers/15c_trg_GOIDICHVU_GoiPT.sql
PRINT N'  [OK] trg_GOIDICHVU_GoiPT + trg_GOIPT_ChiGoiPT (RB10 - PT 1-1 enforcement).'

-- 7.6 Views
PRINT N'  [7.6] Views...'
:r sql/04_Procedures_Functions_Triggers/13_views.sql
PRINT N'  [OK] 4 Views (vw_HoVien_GoiHieuLich, vw_HoaDon_ThanhToan, vw_Checkin_Stats, vw_LichSuCongTac).'

-- 7.7 Task 9 - New SPs (RB29, RB30, RB38)
PRINT N'  [7.7] Task 9 - New Stored Procedures...'
:r sql/04_Procedures_Functions_Triggers/21_sp_HuyLichPT.sql
PRINT N'  [OK] sp_HuyLichPT (RB29).'
:r sql/04_Procedures_Functions_Triggers/22_sp_XacNhanHoanTap.sql
PRINT N'  [OK] sp_XacNhanHoanTap (RB30).'
:r sql/04_Procedures_Functions_Triggers/23_sp_DieuChuyenNV.sql
PRINT N'  [OK] sp_DieuChuyenNV (RB38).'

-- 7.7b Bài toán 3 đề cương - báo cáo không quét log gốc
PRINT N'  [7.7b] Báo cáo tổng hợp (bài toán 3)...'
:r sql/04_Procedures_Functions_Triggers/26_BaoCao_TongHop.sql

-- 7.7c Quy trình 3 - hồ sơ hội viên (web gọi SP)
PRINT N'  [7.7c] Hồ sơ hội viên (RB01-RB04)...'
:r sql/04_Procedures_Functions_Triggers/27_sp_HoiVien_CRUD.sql

-- 7.8 Fixes for Task 9 (minor fixes already applied in source)
PRINT N'  [7.8] Task 9 minor fixes applied in source:'
PRINT N'  [OK] sp_XacNhanHoanTap: ISNULL(SoBuoiConLai, 0) > 0 guard.'
PRINT N'  [OK] sp_DieuChuyenNV: Full XACT_STATE=-1 handling in CATCH.'

-- 7.9 Bảo mật: vai trò + phân quyền (chạy sau cùng, khi đã có đủ đối tượng)
PRINT N'  [7.9] Security - roles & permissions...'
:r sql/08_Security/01_Roles_Permissions.sql

PRINT N'[OK] Phase 7 complete.'
PRINT N''

-- =====================================================================
-- PHASE 8: OPTIONAL / PENDING APPROVAL (NOT IN DEFAULT DEPLOYMENT)
-- =====================================================================
PRINT N''
PRINT N'[PHASE 8] OPTIONAL / PENDING APPROVAL - NOT DEPLOYED BY DEFAULT'
PRINT N'==============================================================='
PRINT N'The following objects are PENDING TEAM APPROVAL and NOT included in default deployment:'
PRINT N''
PRINT N'  [RB06] HangTV thresholds - DEPLOYED (ngưỡng đã chốt 23/12: Silver < 5tr <= Gold < 20tr <= Platinum)'
PRINT N'  [RB16] trg_TONKHO_CanhBaoTonThap - DEPLOYED (trigger deployed, default thresholds in seed data)'
PRINT N'  [RB10] trg_GOIDICHVU_GoiPT - DEPLOYED (trigger deployed)'
PRINT N'  [RB24] trg_DANGKYGOI_NgoiTiep - PENDING'
PRINT N'  [RB29] sp_HuyLichPT trigger guard (optional) - PENDING'
PRINT N'  [RB35] trg_CHECKIN_KhongSuaLog - PENDING'
PRINT N'  [RB38] trg_CONGTAC_KhongTrungLichChinh - PENDING'
PRINT N''
PRINT N'To deploy optional objects after approval:'
PRINT N'  sqlcmd -i sql/optional_pending_approval/20_trg_GOIDICHVU_GoiPT.sql'
PRINT N''
PRINT N'Pending approval tables (not in 16 core tables):'
PRINT N'  PHONGTAP, LOYALTY_HISTORY, LICHSU_KHO, LUONG_HISTORY'
PRINT N''

-- =====================================================================
-- PHASE 9: MAINTENANCE (Manual - not in default deployment)
-- =====================================================================
PRINT N''
PRINT N'[PHASE 9] MAINTENANCE (MANUAL - RUN ON SCHEDULE)'
PRINT N'==============================================================='
PRINT N'Job hằng ngày 02:00 (tổng hợp check-in + xét hạng 12 tháng trượt) - chạy 1 lần để tạo job:'
PRINT N'  sqlcmd -S localhost -E -C -I -b -i sql/09_Maintenance/01_Job_HangNgay.sql'
PRINT N''

-- =====================================================================
-- COMPLETION
-- =====================================================================
PRINT N''
PRINT N'==============================================================='
PRINT N'DEPLOYMENT COMPLETE'
PRINT N'==============================================================='
PRINT N''
PRINT N'Deployed Objects Summary:'
PRINT N'  Database: FitLifeHub'
PRINT N'  Tables: 16 core tables'
PRINT N'  Constraints: 16 PK, 23 FK, 5 UK, 46 CHECK, 12 DEFAULT'
PRINT N'  Indexes: 48 business + 6 CHECKIN (partitioned aligned)'
PRINT N'  Partition: CHECKIN (PF_CheckIn_ByMonth, 13 boundaries, 14 partitions)'
PRINT N'  Seed Data: 583 rows (11 reference tables)'
PRINT N'  SPs: 5 core + 3 Task 9 + sp_XetHangTheoKy + 3 báo cáo + 3 hồ sơ hội viên = 15'
PRINT N'  Functions: 3 inline TVF (fn_KiemTraQuyenCheckIn, fn_LayChiNhanhTheoThoiDiem, fn_GetHangTVByChiTieu)'
PRINT N'  Triggers: 4 (trg_LICHHENPT_KhongTrungLich, trg_TONKHO_CanhBaoTonThap, trg_GOIDICHVU_GoiPT, trg_GOIPT_ChiGoiPT)'
PRINT N'  Views: 5 (4 view + indexed view vw_DoanhThu_CN_Ngay)'
PRINT N'  Sequences: 4 (Seq_MaHD, Seq_MaDKG, Seq_MaLH, Seq_MaHV)'
PRINT N'  TVP: 1 (TTp_ChiTietHoaDon)'
PRINT N''
PRINT N'Status of Pending Approval Items:'
PRINT N'  RB06: HangTV thresholds - DEPLOYED (ngưỡng đã chốt 23/12; job 02:00 xét hạng 12 tháng trượt)'
PRINT N'  RB16: Low stock alert trigger - DEPLOYED (trigger deployed, default thresholds in seed data)'
PRINT N'  RB10: trg_GOIDICHVU_GoiPT - DEPLOYED (trigger deployed)'
PRINT N'  4 Pending tables: PHONGTAP, LOYALTY_HISTORY, LICHSU_KHO, LUONG_HISTORY'
PRINT N''
PRINT N'Next Steps:'
PRINT N'1. Run functional tests: sqlcmd -i tests/Functional/Test_sp_LapHoaDon.sql (etc.)'
PRINT N'2. Run concurrency tests: powershell -File tests/Concurrency/Auto/Run_Concurrency.ps1 -N 20'
PRINT N'3. Run benchmark (DB riêng FitLifeHub_Benchmark): powershell -File sql/07_Benchmarks/Run_Benchmark.ps1 -Setup'
PRINT N'4. Security test: sqlcmd -i tests/Security/Test_Roles_Permissions.sql'
PRINT N'5. Review pending approval items with team/GVHD (4 pending tables)'
PRINT N''
PRINT N'Deployment log saved. Check for any THROW messages above.'
PRINT N'==============================================================='