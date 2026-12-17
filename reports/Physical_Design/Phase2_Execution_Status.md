# Phase 2 — Execution Status (initial)

Database: `FitLifeHub` on `DESKTOP-FR69C9G\MSSQL2022` (SQL Server 2022 Developer 16.0.1230.4), Windows Auth `DESKTOP-FR69C9G\Quyen`.

## Verified actual state
- 16 business tables, 16 PK, 23 FK, 46 CHECK, 12 DEFAULT, 48 user indexes (plus perf PKs).
- Objects: 5 SPs, 2 inline TVFs, 1 trigger, 4 views, 3 sequences, 1 TVP.
- CHECKIN partition: `PF_CheckIn_ByMonth`/`PS_CheckIn_ByMonth`, 13 boundaries/14 partitions, PRIMARY.
- Seed 11 reference tables = 583 rows; 5 business transaction tables = 0.
- Perf schema/tables exist but were empty at the start of Phase 2 (`perf.Numbers` 0; data tables 0).
- `perf.Numbers` created with 300,000 rows; generation previously timed out/blocked.

## What was done in this session (Phase 2 so far)
1. Verified environment and object counts.
2. Fixed perf generation issues:
   - `GENERATE_SERIES` unsupported -> use `perf.Numbers` (300,000).
   - `perf.CHITIETBANHANG` INSERT had `JOIN` after `WHERE` -> moved JOIN before WHERE.
   - `perf.TONKHO` generated duplicate PK pairs -> unique `(branch, product)` mapping.
3. Created/regenerated perf data:
   - `perf.CHECKIN` 300,000; `perf.CHECKIN_Partitioned` 300,000; `perf.HOADON` 70,000; `perf.CHITIETBANHANG` 140,000; `perf.HOIVIEN` 1,000; `perf.SANPHAM` 100; `perf.TONKHO` 1,200.
   - 0 orphans, 0 negative TONKHO.
   - Partition distribution (SUM rows): 0, 1,819, 4,906, 9,043, 12,360, 16,508, 19,587, 23,950, 25,473, 24,678, 25,499, 24,678, 25,500, 85,999 (partition 14 = 2027+; data skew to 2027 due to generation time formula).
   - Generation time: ~322.5s for the full set-based script (single transaction).
4. Saved validation evidence: `results/Benchmark/Perf_Data_Validation.txt`.
5. Fixed `03_Validate_PerfData.sql` partition query to use `SUM(rows)` instead of `COUNT(*)` (the old output showed 1 row per partition incorrectly).

## Plan / remaining priorities
- P2: Run 10 benchmark queries (where fixtures exist) with STATISTICS IO/TIME; save raw output; measure check-in latency and partition elimination; fill Benchmark Report with real numbers or mark Not measured.
- P3: Create/run concurrency tests (`Test_PT_Overbooking_Concurrency.ps1`, `Test_Payment_Concurrency.ps1`, etc.) with two independent sessions; fixtures/cleanup; if not safe, mark Blocked and move to perf schema.
- P4: Create 10 files in `sql/06_Query_Scenarios/` and execute the safe ones; mark Blocked where fixtures are missing.
- P5: Extract RB01–RB38 and update the Traceability Matrix with 38 rows/classifications/results; review index additions on the 16 tables; investigate the 3 CHECKIN index deviations.
- P6: Update Physical_Design_Report, Benchmark Report, Test Report, Decision Log, Runbook, Execution Report, README; save evidence.

## Notes / risks
- Perf data spans 2026-01-02..2027-07-28; partition 14 (2027+) has 85,999 rows. This meets the row targets but is skewed; regenerate with a better date distribution if needed (generation ~5.4 min).
- The perf schema is simplified (HOIVIEN has MaHV/HoTen/DiemLoyalty/ChiTieuNam only; no LICHHENPT/CONGTAC/DANGKYGOI). Some benchmarks may need fixtures or must use real tables; document.
- No destructive action on the 16 business tables/seed. Cleanup only `perf`.