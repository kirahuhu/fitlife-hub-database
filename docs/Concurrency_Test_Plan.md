# Concurrency Test Plan — FitLife Hub

> Dự án: FitLife Hub – Advanced Database Project  
> Môn học: CSC12002 – Cơ sở dữ liệu nâng cao  
> Mã số đồ án: 2627.ADB.01  
> DBMS: Microsoft SQL Server 2022 Developer  
> Trạng thái: **FINALIZED** – Sẵn sàng cho giai đoạn code SQL triển khai  

---

## 1. MỤC TIÊU

1. **Xác minh cơ chế chống overbooking** PT (RB28) – `sp_getapplock` + overlap check + trigger guard
2. **Xác minh idempotency** thanh toán (RB15, RB05) – không trừ kho/cộng điểm trùng
3. **Xác minh race condition** tồn kho (RB14, RB15) – không để tồn âm khi đồng thời xuất kho
4. **Xác minh check-in concurrency** (RB32, RB33) – tra cứu quyền < 50ms dưới tải cao
5. **Đo lường** lock contention, deadlock, throughput dưới tải đồng thời

---

## 2. PHƯƠNG PHÁP THỰC HIỆN

### 2.1 Môi trường test
- **Database:** `FitLifeHub` trên SQL Server 2022 (`localhost\MSSQL2022`)
- **2+ Session:** Mở 2+ cửa sổ SSMS (hoặc `sqlcmd`並行) với connection riêng
- **Đồng bộ thời gian:** Sử dụng `WAITFOR TIME` hoặc `WAITFOR DELAY` để đồng bộ khởi động
- **Logging:** Mỗi session ghi output ra file log riêng (`SessionA.log`, `SessionB.log`)

### 2.2 Fixture Data Setup (Chạy trước mỗi test case)

```sql
-- Tạo hóa đơn cho gói PT 1-1 (GV007) và DKG tương ứng
-- Chạy trong 1 session, COMMIT để persist fixture
DECLARE @ChiTiet dbo.TTp_ChiTietHoaDon;
INSERT INTO @ChiTiet (MaSP, MaGoi, SoLuong) VALUES (NULL, N'GV007', 1);

DECLARE @Invoice TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
INSERT INTO @Invoice EXEC dbo.sp_LapHoaDon
    @MaHV = N'HV0001', @MaNV = N'NV0001', @MaCN = N'CN001',
    @ChiTiet = @ChiTiet, @GiamGia = 0;

DECLARE @MaHD CHAR(10) = (SELECT MaHD FROM @Invoice);
DECLARE @Gia007 DECIMAL(12,0) = (SELECT GiaTien FROM dbo.GOIDICHVU WHERE MaGoi = N'GV007');
DECLARE @NgayBD DATE = CAST(SYSDATETIME() AS DATE);

DECLARE @MaDKG1 CHAR(10) = N'DG' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), NEXT VALUE FOR dbo.Seq_MaDKG, 0), 8);

INSERT INTO dbo.DANGKYGOI (MaDKG, MaHV, MaGoi, MaHD, NgayBD, NgayHetHan, SoBuoiConLai, GiaBan, TrangThai)
VALUES (@MaDKG1, N'HV0001', N'GV007', @MaHD, @NgayBD, DATEADD(MONTH, 30, @NgayBD), 10, @Gia007, N'Đang hoạt động');

-- Thanh toán để kích hoạt DKG
EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt', @SoTienNhan = NULL;
```

### 2.3 Cleanup (Chạy sau mỗi test case)

```sql
-- Xóa dữ liệu test (LICHHENPT, DANGKYGOI, HOADON, CHITIETBANHANG)
DELETE FROM dbo.LICHHENPT WHERE MaDKG LIKE 'DG%';
DELETE FROM dbo.DANGKYGOI WHERE MaDKG LIKE 'DG%';
DELETE FROM dbo.CHITIETBANHANG WHERE MaHD LIKE 'HD%';
DELETE FROM dbo.HOADON WHERE MaHD LIKE 'HD%';
-- Reset sequence nếu cần (gap accepted)
```

---

## 3. TEST CASE CHI TIẾT

### TC-CONC-01: PT Overbooking Prevention (RB28)

| Thông tin | Chi tiết |
|-----------|----------|
| **Mục tiêu** | Xác minh 2 session không thể đặt cùng PT cùng khung giờ |
| **Fixture** | DKG PT 1-1 hoạt động (`@MaDKG1`), PT `NV001`, CN `CN001`, khung giờ `2026-12-20 18:00` |
| **Session A** | `EXEC dbo.sp_DatLichPT @MaDKG=@MaDKG1, @MaPT=N'NV001', @MaCN=N'CN001', @NgayGioTap='2026-12-20T18:00:00', @ThoiLuongPhut=60;` |
| **Session B** | Delay 10ms, chạy **cùng lệnh** Session A |
| **Expected** | Session A: SUCCESS (trả MaLH, TrangThai='Đã đặt')<br>Session B: ERROR 53008 "Lich PT bi chong lan voi lich da dat." |
| **Verification** | `SELECT COUNT(*) FROM dbo.LICHHENPT WHERE MaDKG=@MaDKG1 AND MaPT=N'NV001' AND NgayGioTap='2026-12-20T18:00:00'` = 1 |
| **Lock Analysis** | `sp_getapplock` serialize: Session B wait `@LockTimeout=5000ms` → acquire lock → overlap check thấy A's row → THROW |
| **Trigger Guard** | `trg_LICHHENPT_KhongTrungLich` cũng chặn nếu bypass SP (DML trực tiếp) |

**Variations:**
- TC-CONC-01a: PT khác (`NV002`) cùng giờ → **BOTH SUCCESS** (khác resource lock)
- TC-CONC-01b: Cùng PT, giờ khác không overlap (`18:00` vs `19:30`) → **BOTH SUCCESS**
- TC-CONC-01c: Session B start trước 5ms → B SUCCESS, A ERROR 53008

---

### TC-CONC-02: Payment Idempotency (RB15, RB05)

| Thông tin | Chi tiết |
|-----------|----------|
| **Mục tiêu** | Xác minh gọi `sp_ThanhToanHoaDon` 2 lần cùng HD không trừ kho/cộng điểm 2 lần |
| **Fixture** | HD `Chờ thanh toán` có SP001 x1, tồn kho CN001/SP001 = 10 |
| **Session A** | `EXEC dbo.sp_ThanhToanHoaDon @MaHD=@MaHD, @HinhThucTT=N'Tiền mặt', @SoTienNhan=NULL;` |
| **Session B** | Delay 5ms, chạy **cùng lệnh** Session A |
| **Expected** | Session A: SUCCESS (TrangThai='Đã thanh toán', tồn kho=9, Loyalty+points, DKG created)<br>Session B: Early return (idempotent) – trả cùng kết quả, **không** trừ kho, **không** cộng điểm, **không** tạo DKG mới |
| **Verification** | `SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN=N'CN001' AND MaSP=N'SP001'` = 9<br>`SELECT COUNT(*) FROM dbo.DANGKYGOI WHERE MaHD=@MaHD` = 1<br>`SELECT DiemLoyalty, ChiTieuNam FROM dbo.HOIVIEN WHERE MaHV=N'HV0001'` = baseline + 1 lần |
| **Lock Analysis** | `UPDLOCK`/`ROWLOCK` trên row HD khi SELECT → serialize; Early return nếu `TrangThai='Đã thanh toán'` |

---

### TC-CONC-03: Stock Race Condition (RB14, RB15)

| Thông tin | Chi tiết |
|-----------|----------|
| **Mục tiêu** | Xác minh 2 session thanh toán cùng HD có SP tồn kho hạn chế không để tồn âm |
| **Fixture** | HD `Chờ thanh toán` có SP001 x5, tồn kho CN001/SP001 = 5 (chính xác đủ 1 HD) |
| **Session A** | `EXEC dbo.sp_ThanhToanHoaDon @MaHD=@MaHD, @HinhThucTT=N'Tiền mặt', @SoTienNhan=NULL;` |
| **Session B** | Delay 5ms, chạy **cùng lệnh** Session A |
| **Expected** | Session A: SUCCESS (tồn kho=0)<br>Session B: ERROR 52006 "Tồn kho không đủ cho một hoặc nhiều sản phẩm khi thanh toán." |
| **Verification** | `SELECT SoLuongTon FROM dbo.TONKHO WHERE MaCN=N'CN001' AND MaSP=N'SP001'` = 0<br>Chỉ 1 session trừ kho thành công |
| **Lock Analysis** | `SELECT ... FROM TONKHO WITH (UPDLOCK, ROWLOCK)` trong SP → serialize stock check + update |

**Variation:** TC-CONC-03a: Tồn kho = 10, mỗi HD x5 → BOTH SUCCESS (tồn kho=0)

---

### TC-CONC-04: Check-in Concurrent (RB32, RB33)

| Thông tin | Chi tiết |
|-----------|----------|
| **Mục tiêu** | Xác minh 2 session check-in cùng HV+CN không tạo 2 lượt chưa ra |
| **Fixture** | HV0001 có DKG hoạt động tại CN001 |
| **Session A** | `EXEC dbo.sp_CheckIn @MaHV=N'HV0001', @MaCN=N'CN001', @TGVao='2026-12-20T18:00:00', @CuaKiemSoat=N'QR001';` |
| **Session B** | Delay 1ms, chạy **cùng lệnh** Session A |
| **Expected** | Session A: SUCCESS (trả MaCheckIn, HasRight=1)<br>Session B: ERROR 54002 "Dang co luot check-in chua ra." |
| **Verification** | `SELECT COUNT(*) FROM dbo.CHECKIN WHERE MaHV=N'HV0001' AND MaCN=N'CN001' AND TGRa IS NULL` = 1 |
| **Lock Analysis** | `sp_CheckIn` check `NOT EXISTS CHECKIN WHERE MaHV=@MaHV AND TGRa IS NULL` → INSERT (row lock) |

**Variation:** TC-CONC-04a: Session B check-in CN khác (`CN002`) → BOTH SUCCESS (khác resource)

---

### TC-CONC-05: Deadlock Stress (Optional)

| Thông tin | Chi tiết |
|-----------|----------|
| **Mục tiêu** | Xác minh không deadlock dưới tải cao mixed workload |
| **Setup** | 4 session song song: 2x `sp_DatLichPT` (PT khác nhau), 1x `sp_ThanhToanHoaDon`, 1x `sp_CheckIn` |
| **Duration** | Chạy loop 100 lần mỗi session |
| **Expected** | 0 deadlock (error 1205); Tất cả transaction hoàn tất SUCCESS hoặc expected error (53008, 52006, 54002) |
| **Monitoring** | `sys.dm_tran_locks`, `sys.dm_os_waiting_tasks`, Extended Events deadlock graph |

---

## 4. EXECUTION SCRIPTS

### 4.1 Session A Script Template (`SessionA.sql`)

```sql
-- Session A: Chạy test case cụ thể
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
SET XACT_ABORT ON;

USE FitLifeHub;
GO

-- Setup fixture (chạy 1 lần trước suite)
-- ... fixture setup SQL ...

-- Test Case TC-CONC-01: PT Overbooking
PRINT N'[Session A] Starting TC-CONC-01 at ' + CONVERT(VARCHAR, SYSDATETIME(), 121);

DECLARE @MaDKG1 CHAR(10) = ...; -- Lấy từ fixture setup
DECLARE @StartTime DATETIME2 = SYSDATETIME();

EXEC dbo.sp_DatLichPT
    @MaDKG = @MaDKG1,
    @MaPT = N'NV001',
    @MaCN = N'CN001',
    @NgayGioTap = '2026-12-20T18:00:00',
    @ThoiLuongPhut = 60;

DECLARE @ElapsedMs INT = DATEDIFF(MILLISECOND, @StartTime, SYSDATETIME());
PRINT N'[Session A] Completed in ' + CAST(@ElapsedMs AS VARCHAR) + N' ms';
GO
```

### 4.2 Session B Script Template (`SessionB.sql`)

```sql
-- Session B: Chạy cùng test case với delay
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
SET XACT_ABORT ON;

USE FitLifeHub;
GO

-- Delay để Session A lấy lock trước
WAITFOR DELAY '00:00:00.010'; -- 10ms

PRINT N'[Session B] Starting TC-CONC-01 at ' + CONVERT(VARCHAR, SYSDATETIME(), 121);

DECLARE @MaDKG1 CHAR(10) = ...; -- Cùng fixture
DECLARE @StartTime DATETIME2 = SYSDATETIME();

BEGIN TRY
    EXEC dbo.sp_DatLichPT
        @MaDKG = @MaDKG1,
        @MaPT = N'NV001',
        @MaCN = N'CN001',
        @NgayGioTap = '2026-12-20T18:00:00',
        @ThoiLuongPhut = 60;
    PRINT N'[Session B] UNEXPECTED SUCCESS';
END TRY
BEGIN CATCH
    PRINT N'[Session B] Expected Error: ' + ERROR_MESSAGE();
END CATCH

DECLARE @ElapsedMs INT = DATEDIFF(MILLISECOND, @StartTime, SYSDATETIME());
PRINT N'[Session B] Completed in ' + CAST(@ElapsedMs AS VARCHAR) + N' ms';
GO
```

### 4.3 Runner Script (PowerShell/Batch)

```powershell
# Chạy 2 session song song
Start-Process sqlcmd -ArgumentList "-S localhost\MSSQL2022 -E -C -b -f 65001 -i SessionA.sql -o SessionA.log" -NoNewWindow
Start-Sleep -Milliseconds 50
Start-Process sqlcmd -ArgumentList "-S localhost\MSSQL2022 -E -C -b -f 65001 -i SessionB.sql -o SessionB.log" -NoNewWindow

# Wait for completion
Wait-Process -Name sqlcmd

# Merge logs
Get-Content SessionA.log, SessionB.log | Sort-Object | Out-File Combined_CCONC-01.log
```

---

## 5. MONITORING & EVIDENCE

| Metric | Tool | Output Location |
|--------|------|-----------------|
| Lock waits | `sys.dm_os_waiting_tasks` | Query during test |
| Blocking chain | `sys.dm_tran_locks` + `sys.dm_exec_requests` | Snapshot every 100ms |
| Deadlock graph | Extended Events (`xml_deadlock_report`) | `results/Execution_Plans/Deadlock_<timestamp>.xdl` |
| Lock timeout | `sp_getapplock` return value (< 0) | Logged in session output |
| Transaction duration | `DATEDIFF(MILLISECOND, @Start, SYSDATETIME())` | Logged in session output |
| Row counts verification | `SELECT COUNT(*)` post-test | `results/Logs/Concurrency_Verification_<TC>.txt` |

---

## 6. PASS/FAIL CRITERIA

| Test Case | PASS Criteria | FAIL Criteria |
|-----------|---------------|---------------|
| TC-CONC-01 | A: SUCCESS, B: 53008; Exactly 1 row in LICHHENPT | B SUCCESS; 0 or >1 rows; Deadlock |
| TC-CONC-02 | A SUCCESS, B early return; Stock -1 only once; Loyalty +1 lần | B does work; Stock -2; Loyalty x2; 2 DKG rows |
| TC-CONC-03 | A SUCCESS (stock=0), B: 52006; Final stock = 0 | B SUCCESS; Final stock < 0; Deadlock |
| TC-CONC-04 | A SUCCESS, B: 54002; Exactly 1 open check-in | B SUCCESS; 2 open check-ins; Deadlock |

**Overall Concurrency PASS:** 4/4 test cases PASS; 0 deadlock; 0 unexpected errors; Lock timeout chỉ xảy ra ở expected cases (53009).

---

## 7. EVIDENCE COLLECTION CHECKLIST

- [ ] Session A log (`SessionA.log`)
- [ ] Session B log (`SessionB.log`)
- [ ] Combined log sorted by timestamp
- [ ] Post-test verification queries output
- [ ] Deadlock graph (nếu có)
- [ ] Lock wait stats snapshot
- [ ] Screenshots SSMS Results grid
- [ ] Execution plan của SP dưới concurrency (nếu khác sequential)

---

## 8. LỊCH SỬ THAY ĐỔI

| Phiên bản | Ngày | Người tạo | Mô tả |
|-----------|------|-----------|-------|
| 1.0 | 2026-12-17 | AI Agent | Tạo từ Transaction_Concurrency_Design, SP source code, audit report |

---

**KẾT THÚC TÀI LIỆU – Concurrency Test Plan**