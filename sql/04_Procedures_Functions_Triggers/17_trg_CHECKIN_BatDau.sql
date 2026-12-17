-- =====================================================================
-- File: 17_trg_CHECKIN_BatDau.sql
-- Mục tiêu: Trigger kiểm tra điều kiện check-in trước INSERT
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB32, RB33
-- Trạng thái: OPTIONAL - Bổ sung lớp bảo vệ (SP sp_CheckIn đã có full check)
-- =====================================================================
-- Sửa 2026-12-17: so khớp TienIch 'PT' <-> LoaiGoi 'PT 1-1' (bản cũ chặn mọi HV gói PT).
--   sp_CheckIn đã đổi sang lấy MaCheckIn theo khóa (MaHV, TGVao) vì SCOPE_IDENTITY()
--   trả NULL khi INSERT đi qua INSTEAD OF trigger.
--   Lưu ý: điều kiện 5 (TGVao không quá now+5 phút) sẽ chặn các test dùng ngày tương lai.
-- Lưu ý: Trigger này là lớp bảo vệ thứ 2 cho check-in.
--        Kiểm tra: HV tồn tại, DKG hoạt động, CN cung cấp dịch vụ, không trùng lượt chưa ra
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER TRIGGER dbo.trg_CHECKIN_BatDau
ON dbo.CHECKIN
INSTEAD OF INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- INSTEAD OF trigger: tự thực hiện validation rồi INSERT
    -- Hỗ trợ multi-row

    -- 1. Validation: HV tồn tại
    IF EXISTS (
        SELECT 1 FROM inserted i
        WHERE NOT EXISTS (SELECT 1 FROM dbo.HOIVIEN hv WHERE hv.MaHV = i.MaHV)
    )
        THROW 58001, N'Hội viên không tồn tại.', 1;

    -- 2. Validation: CN tồn tại
    IF EXISTS (
        SELECT 1 FROM inserted i
        WHERE NOT EXISTS (SELECT 1 FROM dbo.CHINHANH c WHERE c.MaCN = i.MaCN)
    )
        THROW 58002, N'Chi nhánh không tồn tại.', 1;

    -- 3. Validation: HV có quyền check-in (DKG hoạt động, trong hạn, CN cung cấp dịch vụ)
    IF EXISTS (
        SELECT 1
        FROM inserted i
        WHERE NOT EXISTS (
            SELECT 1
            FROM dbo.DANGKYGOI dk
            JOIN dbo.GOIDICHVU g ON g.MaGoi = dk.MaGoi
            WHERE dk.MaHV = i.MaHV
              AND dk.TrangThai = N'Đang hoạt động'
              AND dk.NgayBD <= CAST(i.TGVao AS DATE)
              AND dk.NgayHetHan >= CAST(i.TGVao AS DATE)  -- RB32
              AND g.TrangThaiKD = N'Đang kinh doanh'
              AND EXISTS (
                  SELECT 1 FROM dbo.CHINHANH_TIENICH ct
                  WHERE ct.MaCN = i.MaCN
                    -- FIX: miền TienIch dùng 'PT', miền LoaiGoi dùng 'PT 1-1'
                    AND ct.TienIch = CASE WHEN g.LoaiGoi = N'PT 1-1' THEN N'PT' ELSE g.LoaiGoi END
                    AND ct.TrangThai = N'Đang cung cấp'
              )
        )
    )
        THROW 58003, N'Hội viên không có quyền check-in tại chi nhánh này.', 1;

    -- 4. Validation: Không check-in trùng (đang có lượt chưa ra)
    IF EXISTS (
        SELECT 1
        FROM inserted i
        WHERE EXISTS (
            SELECT 1
            FROM dbo.CHECKIN c
            WHERE c.MaHV = i.MaHV
              AND c.TGRa IS NULL
        )
    )
        THROW 58004, N'Hội viên đang có lượt check-in chưa check-out.', 1;

    -- 5. Validation: TGVao hợp lệ (không trong tương lai xa)
    IF EXISTS (
        SELECT 1 FROM inserted
        WHERE TGVao > DATEADD(MINUTE, 5, SYSDATETIME())
    )
        THROW 58005, N'Thời gian check-in không hợp lệ.', 1;

    -- 6. Thực hiện INSERT (MaCheckIn là IDENTITY)
    INSERT INTO dbo.CHECKIN (MaHV, MaCN, TGVao, TGRa, CuaKiemSoat)
    SELECT MaHV, MaCN, TGVao, TGRa, CuaKiemSoat
    FROM inserted;

    -- Trả về MaCheckIn vừa tạo (SCOPE_IDENTITY chỉ trả về 1 giá trị cho single-row)
    -- Với multi-row, không trả về được tất cả - caller cần tự query
END;
GO