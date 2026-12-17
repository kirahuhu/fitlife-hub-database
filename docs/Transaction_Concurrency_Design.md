# Transaction & Concurrency Design — FitLife Hub

> Dự án: FitLife Hub – Advanced Database Project  
> Môn học: CSC12002 – Cơ sở dữ liệu nâng cao  
> Mã số đồ án: 2627.ADB.01  
> DBMS: Microsoft SQL Server 2022 Developer  
> Trạng thái: **FINALIZED** – Sẵn sàng cho giai đoạn code SQL triển khai  

---

## 1. TỔNG QUAN MỨC ISOLATION (TỪ SPEC §13)

| Hành động | Mức isolation khuyên dùng | Lý do |
|-----------|------------------------|-------|
| Tra cứu dữ liệu báo cáo | READ COMMITTED SNAPSHOT | Không chặn ghi, phù hợp báo cáo |
| Check-in | READ COMMITTED | Tra cứu nhanh, giao dịch ngắn |
| Đặt lịch PT | REPEATABLE READ hoặc SERIALIZABLE | Ngăn chặn trùng lịch tuyệt đối |
| Thanh toán | READ COMMITTED + ROWLOCK | Nguyên tử, giảm chặn |
| Điều chuyển nhân viên | READ COMMITTED | Giao dịch ngắn, ít chặn |

**Lưu ý:** READ COMMITTED SNAPSHOT tăng sử dụng tempdb cho version store nhưng giảm chặn đọc/ghi.

---

## 2. PHÂN TÍCH TỪNG TÌNH HUỐNG ĐỒNG THỜI

### 2.1 Check-in (Giờ cao điểm 17h–20h, >10.000 lượt/ngày)

**Tình huống:** Nhiều hội viên xác thực cùng lúc tại cửa quay. Truy vấn xác thực (kiểm tra gói + ghi log check-in) bị đơ, gây ùn tắc.

**Giải pháp thiết kế:**
1. **Isolation Level:** READ COMMITTED (hoặc READ COMMITTED SNAPSHOT)
2. **Tra cứu HV:** Sử dụng `UK_HOIVIEN_MaThe` / `UK_HOIVIEN_SoDT` / `UK_HOIVIEN_CCCD` – Unique Nonclustered Index seek O(log n) < 1ms
3. **Kiểm tra quyền:** Inline TVF `fn_KiemTraQuyenCheckIn` – được inline vào query plan, không overhead
4. **Ghi CHECKIN:** INSERT ngắn gọn vào partitioned table (Clustered Index TGVao), chỉ khóa row/partition trong thời gian cực ngắn
5. **Không giữ transaction** mở trong quá trình xác thực tại cổng (quét thẻ/QR)
6. **Partition Elimination:** Truy vấn lọc `TGVao` chỉ quét partition tháng hiện tại

**Đánh đổi:** READ COMMITTED SNAPSHOT tăng tempdb usage cho version store nhưng loại bỏ blocking đọc/ghi.

---

### 2.2 Đặt lịch PT (Overbooking Prevention)

**Tình huống:** Hai hội viên cùng lúc đặt cùng một PT vào cùng khung giờ. Giao dịch đồng thời có thể ghi đè → PT trùng lịch.

**Giải pháp thiết kế (Multi-layer):**

| Layer | Cơ chế | Mức độ bảo vệ |
|-------|--------|---------------|
| **1. Application** | UI disable nút khi đang xử lý | Cơ bản, không tin cậy |
| **2. Stored Procedure** | `sp_getapplock @Resource = 'PT_' + @MaPT, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000` | **Chính** – serialize các session cùng PT |
| **3. SP Logic Check** | `WHERE l.TrangThai = 'Đã đặt' AND l.NgayGioTap < @EndTap AND @NgayGioTap < DATEADD(MINUTE, @ThoiLuongPhut, l.NgayGioTap)` | Validate trong critical section |
| **4. Trigger** | `trg_LICHHENPT_KhongTrungLich` AFTER INSERT/UPDATE – kiểm tra overlap 60 phút | **Guard** cho DML trực tiếp bypass SP |
| **5. Index** | `IX_LICHHENPT_PT (MaPT, NgayGioTap) INCLUDE (MaCN, TrangThai) WHERE TrangThai <> 'Hủy'` | Hỗ trợ seek nhanh trong check |

**Isolation Level:** REPEATABLE READ hoặc SERIALIZABLE (bắt buộc để ngăn chặn tuyệt đối overbooking). `sp_getapplock` serialize ở mức application logic; isolation level serialize ở mức engine.

**Đánh đổi:** SERIALIZABLE / UPDLOCK có thể gây chặn và giảm throughput, nhưng **bắt buộc** để ngăn chặn tuyệt đối overbooking. `sp_getapplock` giảm phạm vi khóa xuống resource logic (PT + thời gian) thay vì khóa bảng/range.

**Race Condition Analysis:**
```
Session A                          Session B
─────────────────────              ─────────────────────
sp_getapplock('PT_NV001')  ──OK──>  WAIT (blocked)
Check overlap → OK
INSERT LICHHENPT
COMMIT (release lock)
                                    sp_getapplock('PT_NV001')  ──OK──>
                                    Check overlap → NOW SEES A's row
                                    THROW 53008 (overlap)
```

---

### 2.3 Thanh toán & Tồn kho

**Tình huống:** Không thanh toán trùng, không trừ tồn kho 2 lần, không để tồn kho âm.

**Giải pháp thiết kế:**

1. **Transaction Boundary:** Single transaction bao gồm:
   - Kiểm tra trạng thái HD = 'Chờ thanh toán'
   - Cập nhật `TrangThai = 'Đã thanh toán'`
   - Trừ tồn kho (chỉ khi `DaTruKho = 0`)
   - Cập nhật Loyalty/ChiTieuNam
   - Tạo DANGKYGOI cho các gói

2. **Isolation Level:** READ COMMITTED + ROWLOCK trên row HD cụ thể

3. **Idempotency Key:** `DaTruKho` flag + `TrangThai` check
   ```sql
   -- Early exit nếu đã thanh toán
   IF @TrangThai = N'Đã thanh toán' BEGIN ... RETURN; END
   
   -- Chỉ trừ khi DaTruKho = 0
   IF @DaTruKho = 0 BEGIN
       UPDATE TONKHO SET SoLuongTon -= ... WHERE ...
       UPDATE HOADON SET DaTruKho = 1 WHERE ...
   END
   ```

4. **Stock Validation:** Kiểm tra `SoLuongTon >= SoLuongYeuCau` TRƯỚC khi trừ (trong cùng transaction)

5. **Row-Level Locking:** `ROWLOCK` hint hoặc isolation level READ COMMITTED tự động dùng row lock cho UPDATE đơn row

**Đánh đổi:** Row-level locking giảm chặn so với table-level, nhưng transaction dài có thể tăng deadlock risk. Transaction được thiết kế ngắn gọn.

---

### 2.4 Loyalty (Điểm thưởng)

**Tình huống:** Không cộng điểm trùng, không xử lý trùng một HD trong các giao dịch đồng thời.

**Giải pháp thiết kế:**
1. **Idempotency:** Check `TrangThai = 'Đã thanh toán'` early return
2. **UPDLOCK trên HD:** Khi kiểm tra trạng thái, dùng `UPDLOCK` để serialize
   ```sql
   SELECT @TrangThai = TrangThai, @DaTruKho = DaTruKho
   FROM dbo.HOADON WITH (UPDLOCK, ROWLOCK)
   WHERE MaHD = @MaHD;
   ```
3. **Trigger Option:** `trg_HOADON_ThanhToan` AFTER UPDATE trên `TrangThai` – tự động kích hoạt gói, cộng điểm, cộng chi tiêu (RB05, RB06, RB23). Trigger chạy trong cùng transaction với UPDATE.

**Đánh đổi:** UPDLOCK trên HD giảm chặn so với khóa bảng, nhưng cần đảm bảo transaction không quá dài.

---

## 3. BẢNG SO SÁNH TỔNG QUAN

| Tình huống | Isolation Level | Locking Mechanism | Critical Section | Deadlock Risk | Mitigation |
|------------|-----------------|-------------------|------------------|---------------|------------|
| Check-in | READ COMMITTED | Row/Partition lock (INSERT) | < 5ms | Thấp | Partition elimination, short transaction |
| Đặt lịch PT | REPEATABLE READ / SERIALIZABLE | `sp_getapplock` (Exclusive, Transaction) + Range lock | ~50ms | Trung bình | Applock serialize, timeout 5s, retry logic |
| Thanh toán | READ COMMITTED | ROWLOCK (UPDATE HD, TONKHO) + UPDLOCK (SELECT HD) | ~100ms | Trung bình | Short transaction, idempotency, DaTruKho flag |
| Loyalty | READ COMMITTED | UPDLOCK on HD row | < 10ms | Thấp | Idempotent early return |
| Điều chuyển NV | READ COMMITTED | ROWLOCK (UPDATE CONGTAC) | < 20ms | Thấp | Single row update |

---

## 4. DEADLOCK PREVENTION STRATEGIES

1. **Consistent Lock Ordering:** Luôn lock tables theo thứ tự cố định: `HOADON` → `TONKHO` → `DANGKYGOI` → `HOIVIEN` → `LICHHENPT` → `CHECKIN`

2. **Short Transactions:** Giữ transaction ngắn nhất có thể; không gọi external service/API trong transaction

3. **Lock Timeout:** `SET LOCK_TIMEOUT 5000` (5s) cho các SP có risk deadlock

4. **Retry Logic:** Client/application implement retry với exponential backoff (max 3 lần) cho deadlock victim (error 1205)

5. **Applock for Logical Resources:** `sp_getapplock` serialize争用 logic resources (PT schedule) thay vì physical range locks

---

## 5. CONCURRENCY TEST SCENARIOS (CHO GIAI ĐOẠN TEST)

| Test ID | Scenario | Session A | Session B | Expected Result |
|---------|----------|-----------|-----------|-----------------|
| CC-01 | PT Overbooking | `sp_DatLichPT @MaPT='NV001', @NgayGioTap='2026-12-20 18:00'` | Same params, start 10ms later | A: SUCCESS, B: ERROR 53008 (overlap) |
| CC-02 | Payment Double-Submit | `sp_ThanhToanHoaDon @MaHD='HD00000001'` | Same HD, start 5ms later | A: SUCCESS, B: Early return (idempotent) |
| CC-03 | Stock Race | `sp_ThanhToanHoaDon` (HD có SP001 x5, tồn=5) | Same HD, different session | A: SUCCESS (stock=0), B: ERROR 52006 (stock not enough) |
| CC-04 | Check-in Concurrent | `sp_CheckIn @MaHV='HV0001'` | Same HV, different CN, same time | Both SUCCESS (different CN) |
| CC-05 | Check-in Duplicate | `sp_CheckIn @MaHV='HV0001', @MaCN='CN001'` | Same HV+CN, start 1ms later | A: SUCCESS, B: ERROR 54002 (đang có lượt chưa ra) |

**Execution Method:** Mở 2 cửa sổ SSMS (hoặc 2 connection pool), chạy script song song, ghi log timestamp.

---

## 6. TRANSACTION CONTROL TRONG STORED PROCEDURES

### Pattern chuẩn (đã áp dụng trong 5 SP):

```sql
CREATE OR ALTER PROCEDURE dbo.sp_Example
    @Param1 TYPE1,
    @Param2 TYPE2
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT OFF;  -- Quan trọng: THROW không làm doomed

    DECLARE @InOuterTran BIT = CASE WHEN @@TRANCOUNT > 0 THEN 1 ELSE 0 END,
            @OwnsTransaction BIT = 0,
            @SavepointCreated BIT = 0;

    BEGIN TRY
        -- 1. Transaction Management
        IF @InOuterTran = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnsTransaction = 1;
        END
        ELSE
        BEGIN
            SAVE TRANSACTION sp_Example_Savepoint;
            SET @SavepointCreated = 1;
        END

        -- 2. Business Logic (Validation → Write)
        -- ...

        -- 3. Commit / Return
        IF @OwnsTransaction = 1
        BEGIN
            SET XACT_ABORT ON;  -- Khôi phục trước COMMIT
            COMMIT TRANSACTION;
        END
        SELECT ...;  -- Result set
    END TRY
    BEGIN CATCH
        DECLARE @ErrorNumber INT = ERROR_NUMBER(),
                @ErrorMessage NVARCHAR(2048) = ERROR_MESSAGE(),
                @XactState INT = XACT_STATE(),
                @RollbackOk BIT = 0;

        -- XACT_STATE = -1: Uncommittable (doomed)
        IF @XactState = -1
        BEGIN
            IF @OwnsTransaction = 1
            BEGIN TRY ROLLBACK TRANSACTION; SET @RollbackOk = 1; END TRY BEGIN CATCH SET @RollbackOk = 0; END CATCH;
            IF @OwnsTransaction = 1 AND @RollbackOk = 1
            BEGIN THROW @ErrorNumber, @ErrorMessage, 1; RETURN; END
            -- Báo caller phải ROLLBACK
            SET @ErrorMessage = @ErrorMessage + N' (Transaction doomed; caller must ROLLBACK)';
            SET @ErrorMessage = LEFT(@ErrorMessage, 2048);
            THROW 5xxxx, @ErrorMessage, 1;  -- Wrapper error
            RETURN;
        END

        -- XACT_STATE = 1: Committable
        ELSE IF @XactState = 1
        BEGIN
            IF @OwnsTransaction = 1
            BEGIN TRY ROLLBACK TRANSACTION; SET @RollbackOk = 1; END TRY BEGIN CATCH SET @RollbackOk = 0; END CATCH;
            ELSE IF @SavepointCreated = 1
            BEGIN TRY ROLLBACK TRANSACTION sp_Example_Savepoint; SET @RollbackOk = 1; END TRY BEGIN CATCH SET @RollbackOk = 0; END CATCH;
            ELSE
            BEGIN SET @ErrorMessage = LEFT(@ErrorMessage + N' (No savepoint; caller must handle)', 2048); THROW 5xxxx, @ErrorMessage, 1; RETURN; END

            IF @RollbackOk = 1
            BEGIN THROW @ErrorNumber, @ErrorMessage, 1; RETURN; END

            SET @ErrorMessage = @ErrorMessage + N' (Rollback failed; caller must check)';
            SET @ErrorMessage = LEFT(@ErrorMessage, 2048);
            THROW 5xxxx, @ErrorMessage, 1;
            RETURN;
        END

        -- XACT_STATE = 0: No transaction
        ELSE IF @XactState = 0
        BEGIN THROW; END
    END CATCH;
END;
```

**Key Points:**
- `SET XACT_ABORT OFF` cho phép `THROW` không làm doomed transaction
- `SAVE TRANSACTION` cho nested transaction support
- `XACT_STATE()` phân biệt 3 trạng thái: 1 (committable), -1 (uncommittable/doomed), 0 (no tran)
- Wrapper error codes (51015, 52010, 53010, 54010, 55010) cho doomed/rollback fail cases
- `LEFT(@ErrorMessage, 2048)` trước `THROW` (SQL Server limit 2048 chars)

---

## 7. LỊCH SỬ THAY ĐỔI

| Phiên bản | Ngày | Người tạo | Mô tả |
|-----------|------|-----------|-------|
| 1.0 | 2026-12-17 | AI Agent | Tạo từ Physical Design Specification §13, SP source code patterns |

---

**KẾT THÚC TÀI LIỆU – Transaction & Concurrency Design**