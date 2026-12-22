-- =====================================================================
-- File: tests/Constraints/Test_trg_TONKHO_CanhBaoTonThap.sql
-- Mục tiêu: Test trigger cảnh báo tồn kho thấp (RB16)
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB16
-- Trạng thái: SOURCE ONLY — script để review; CHƯA CÓ TRIGGER.
-- Lưu ý: Trigger trg_TONKHO_CanhBaoTonThap CHƯA ĐƯỢC TRIỂN KHAI.
--        File này ghi nhận hành vi kỳ vọng để triển khai sau khi có ngưỡng từ nhóm.
-- =====================================================================

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
SET XACT_ABORT ON;
USE FitLifeHub;
GO

IF OBJECT_ID(N'tempdb..#Baseline') IS NOT NULL DROP TABLE #Baseline;
CREATE TABLE #Baseline
(
    TK INT NOT NULL
);
INSERT INTO #Baseline (TK)
SELECT (SELECT COUNT(*) FROM dbo.TONKHO);
GO

PRINT N'=== Test trg_TONKHO_CanhBaoTonThap (RB16) - CHƯA CÓ TRIGGER ===';

PRINT N'';
PRINT N'=== RB16 Definition (ThietKeMucQuanNiem.md) ==='; 
PRINT N'RB16: Ngưỡng tồn tối thiểu phải được cấu hình, phát cảnh báo khi tồn kho đạt hoặc thấp hơn ngưỡng; tránh gửi lặp cảnh báo không cần thiết.';
PRINT N'';
PRINT N'=== Expected Trigger Behavior ==='; 
PRINT N'1. Trigger AFTER UPDATE trên TONKHO (SoLuongTon, NguongTonToiThieu).';
PRINT N'2. Khi SoLuongTon <= NguongTonToiThieu AND DaCanhBaoTonThap = 0 -> set DaCanhBaoTonThap = 1, log cảnh báo.';
PRINT N'3. Khi SoLuongTon > NguongTonToiThieu -> set DaCanhBaoTonThap = 0 (reset).';
PRINT N'4. Trigger AFTER UPDATE, hỗ trợ multi-row.';
PRINT N'5. KHÔNG cảnh báo khi update không liên quan đến SoLuongTon/NguongTonToiThieu.';
PRINT N'';
PRINT N'=== Expected Test Cases (sau khi trigger được triển khai) ==='; 
PRINT N'Case 1: UPDATE SoLuongTon từ trên ngưỡng xuống dưới ngưỡng -> DaCanhBaoTonThap = 1.';
PRINT N'Case 2: UPDATE SoLuongTon từ dưới ngưỡng lên trên ngưỡng -> DaCanhBaoTonThap = 0.';
PRINT N'Case 3: UPDATE NguongTonToiThieu thay đổi -> trigger lại cảnh báo nếu cần.';
PRINT N'Case 4: UPDATE không liên quan (MaCN, MaSP) -> không thay đổi DaCanhBaoTonThap.';
PRINT N'Case 5: Multi-row UPDATE -> xử lý đúng từng dòng.';
PRINT N'Case 6: INSERT TONKHO mới với SoLuongTon <= NguongTonToiThieu -> DaCanhBaoTonThap = 1.';
PRINT N'Case 7: Tránh cảnh báo lặp: chỉ set DaCanhBaoTonThap = 1 khi chưa = 1.';

PRINT N'';
PRINT N'=== IMPLEMENTATION NOTES ==='; 
PRINT N'Trigger name: trg_TONKHO_CanhBaoTonThap';
PRINT N'Table: dbo.TONKHO';
PRINT N'Event: AFTER UPDATE';
PRINT N'Columns to monitor: SoLuongTon, NguongTonToiThieu';
PRINT N'';
PRINT N'Sample Trigger Logic:';
PRINT N'CREATE OR ALTER TRIGGER dbo.trg_TONKHO_CanhBaoTonThap';
PRINT N'ON dbo.TONKHO';
PRINT N'AFTER UPDATE';
PRINT N'AS';
PRINT N'BEGIN';
PRINT N'    SET NOCOUNT ON;';
PRINT N'    IF NOT UPDATE(SoLuongTon) AND NOT UPDATE(NguongTonToiThieu) RETURN;';
PRINT N'    -- Cảnh báo mới';
PRINT N'    UPDATE t';
PRINT N'    SET t.DaCanhBaoTonThap = 1';
PRINT N'    FROM dbo.TONKHO t';
PRINT N'    JOIN inserted i ON i.MaCN = t.MaCN AND i.MaSP = t.MaSP';
PRINT N'    JOIN deleted d ON d.MaCN = t.MaCN AND d.MaSP = t.MaSP';
PRINT N'    WHERE t.SoLuongTon <= t.NguongTonToiThieu';
PRINT N'      AND t.DaCanhBaoTonThap = 0;';
PRINT N'    -- Reset cảnh báo';
PRINT N'    UPDATE t';
PRINT N'    SET t.DaCanhBaoTonThap = 0';
PRINT N'    FROM dbo.TONKHO t';
PRINT N'    JOIN inserted i ON i.MaCN = t.MaCN AND i.MaSP = t.MaSP';
PRINT N'    JOIN deleted d ON d.MaCN = t.MaCN AND d.MaSP = t.MaSP';
PRINT N'    WHERE t.SoLuongTon > t.NguongTonToiThieu';
PRINT N'      AND t.DaCanhBaoTonThap = 1;';
PRINT N'END;';
PRINT N'';
PRINT N'=== THRESHOLD REQUIRED FROM TEAM ==='; 
PRINT N'Cần nhóm xác nhận ngưỡng cảnh báo mặc định cho từng loại sản phẩm.';
PRINT N'Ví dụ: NguongTonToiThieu mặc định = 50 (hiện tại trong seed data).';
PRINT N'';
PRINT N'=== STATUS: PENDING TEAM APPROVAL (ngưỡng) + IMPLEMENTATION ===';

IF (SELECT COUNT(*) FROM dbo.TONKHO) <> (SELECT TK FROM #Baseline)
    THROW 59999, N'Kết quả: dữ liệu không trở về baseline sau test.', 1;

PRINT N'FINAL PASS: Test design RB16 hoàn tất; chờ triển khai trigger + ngưỡng từ nhóm.';
GO