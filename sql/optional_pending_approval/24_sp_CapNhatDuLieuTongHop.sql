-- =====================================================================
-- File: 24_sp_CapNhatDuLieuTongHop.sql
-- Mục tiêu: SP cập nhật dữ liệu tổng hợp cho báo cáo Q10 (chạy định kỳ/batch)
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB04, RB06 (cập nhật hạng TV), RB30 (cập nhật SoBuoiConLai sync)
-- Trạng thái: PENDING TEAM APPROVAL - Chờ nhóm xác nhận
-- =====================================================================
-- Mục đích: Chạy batch/Scheduled Job để đồng bộ dữ liệu tổng hợp:
--   1. Xét lại HangTV dựa trên ChiTieuNam (cần ngưỡng - pending)
--   2. Sync SoBuoiConLai từ LICHHENPT (nếu lệch)
--   3. Cập nhật DaCanhBaoTonThap trong TONKHO
--   4. Cập nhật DaTruKho sync (nếu lệch)
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CapNhatDuLieuTongHop
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON; -- Batch job: fail fast

    BEGIN TRANSACTION;

    BEGIN TRY
        -- ============================================================
        -- 1. Cập nhật HangTV dựa trên ChiTieuNam (CẦN NGƯỠNG - PENDING)
        -- ============================================================
        -- Giả định ngưỡng (cần nhóm xác nhận):
        --   Silver:   0 - 4,999,999
        --   Gold:     5,000,000 - 19,999,999
        --   Platinum: >= 20,000,000
        -- Chỉ cập nhật nếu khác giá trị hiện tại
        /*
        UPDATE hv
        SET hv.HangTV = CASE
            WHEN hv.ChiTieuNam >= 20000000 THEN N'Platinum'
            WHEN hv.ChiTieuNam >= 5000000 THEN N'Gold'
            ELSE N'Silver'
        END
        FROM dbo.HOIVIEN hv
        WHERE hv.HangTV <> CASE
            WHEN hv.ChiTieuNam >= 20000000 THEN N'Platinum'
            WHEN hv.ChiTieuNam >= 5000000 THEN N'Gold'
            ELSE N'Silver'
        END
          AND hv.TrangThai = N'Đang hoạt động';
        */

        -- ============================================================
        -- 2. Sync SoBuoiConLai từ LICHHENPT (PT 1-1 đã hoàn thành)
        -- ============================================================
        -- Tính số buổi đã hoàn thành từ LICHHENPT
        -- SoBuoiConLai = SoBuoiPT (từ GOIPT) - Số buổi đã hoàn thành
        UPDATE dk
        SET dk.SoBuoiConLai = gp.SoBuoiPT - ISNULL(cnt.CompletedBuoi, 0)
        FROM dbo.DANGKYGOI dk
        JOIN dbo.GOIDICHVU g ON g.MaGoi = dk.MaGoi
        JOIN dbo.GOIPT gp ON gp.MaGoi = g.MaGoi
        LEFT JOIN (
            SELECT MaDKG, COUNT(*) AS CompletedBuoi
            FROM dbo.LICHHENPT
            WHERE TrangThai = N'Đã hoàn thành'
            GROUP BY MaDKG
        ) cnt ON cnt.MaDKG = dk.MaDKG
        WHERE g.LoaiGoi = N'PT 1-1'
          AND dk.TrangThai = N'Đang hoạt động'
          AND dk.SoBuoiConLai <> gp.SoBuoiPT - ISNULL(cnt.CompletedBuoi, 0);

        -- ============================================================
        -- 3. Cập nhật DaCanhBaoTonThap trong TONKHO
        -- ============================================================
        UPDATE t
        SET t.DaCanhBaoTonThap = CASE
            WHEN t.SoLuongTon <= t.NguongTonToiThieu THEN 1
            ELSE 0
        END
        FROM dbo.TONKHO t
        WHERE t.DaCanhBaoTonThap <> CASE
            WHEN t.SoLuongTon <= t.NguongTonToiThieu THEN 1
            ELSE 0
        END;

        -- ============================================================
        -- 4. Sync DaTruKho (nếu lệch do bypass SP)
        -- ============================================================
        -- HD 'Đã thanh toán' mà DaTruKho = 0 -> set = 1
        UPDATE h
        SET h.DaTruKho = 1
        FROM dbo.HOADON h
        WHERE h.TrangThai = N'Đã thanh toán'
          AND h.DaTruKho = 0;

        -- HD 'Chờ thanh toán' hoặc 'Đã hủy' mà DaTruKho = 1 -> set = 0 (data fix)
        UPDATE h
        SET h.DaTruKho = 0
        FROM dbo.HOADON h
        WHERE h.TrangThai IN (N'Chờ thanh toán', N'Đã hủy')
          AND h.DaTruKho = 1;

        PRINT N'Cập nhật dữ liệu tổng hợp hoàn tất.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    IF @@TRANCOUNT > 0 COMMIT TRANSACTION;
END;
GO