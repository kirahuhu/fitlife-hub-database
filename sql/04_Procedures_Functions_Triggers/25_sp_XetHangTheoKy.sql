-- =====================================================================
-- File: 25_sp_XetHangTheoKy.sql
-- Mục tiêu: Bài toán 4 của đề cương - xét hạng hội viên theo kỳ 12 tháng
--           trượt mà không quét lại toàn bộ hóa đơn khi thanh toán.
-- Database: FitLifeHub (SQL Server 2022+)
-- RB Mapping: RB03, RB04, RB06 (quyết định D1, D1b của nhóm, 23/12/2026)
-- Mã lỗi: 68001-68002
-- =====================================================================
-- Thiết kế (2 nửa):
--   1. Khi thanh toán (sp_ThanhToanHoaDon): ChiTieuNam += TongTien và xét lại
--      HangTV ngay trên 1 dòng HOIVIEN -> thanh toán không bị nghẽn.
--   2. Mỗi đêm 02:00 (job, xem sql/09_Maintenance/01_Job_HangNgay.sql):
--      sp_XetHangTheoKy trừ phần hóa đơn đã rơi ra khỏi 12 tháng gần nhất và
--      xét lại hạng (có thể hạ hạng).
--      - Chỉ xử lý hội viên có hóa đơn 'Đã thanh toán' với NgayLap vừa rơi khỏi
--        kỳ (trong @SoNgayBu ngày trước mốc), dùng IX_HOADON_NgayLap; không quét
--        toàn bộ 100.000 hội viên.
--      - @SoNgayBu = 7: nếu job lỡ vài đêm thì lần chạy sau vẫn xử lý bù.
--        Tính lại là tính tuyệt đối (SUM trong kỳ) nên chạy trùng không sai.
--      - @TinhLaiToanBo = 1: đối soát toàn bộ (RB04). Lưu ý: số dư chi tiêu
--        đầu kỳ của dữ liệu mẫu (không có hóa đơn đi kèm) sẽ về 0.
--   Kỳ tính theo HOADON.NgayLap (bảng không có ngày thanh toán riêng).
--   Điểm Loyalty không reset khi sang kỳ (D1b).
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_XetHangTheoKy
    @Ngay DATE = NULL,            -- ngày chạy; NULL = hôm nay
    @SoNgayBu INT = 7,            -- số ngày quét bù trước mốc kỳ
    @TinhLaiToanBo BIT = 0        -- 1 = tính lại mọi hội viên
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT OFF;

    DECLARE @InOuterTran BIT = CASE WHEN @@TRANCOUNT > 0 THEN 1 ELSE 0 END,
            @OwnsTransaction BIT = 0,
            @SavepointCreated BIT = 0,
            @MocKy DATETIME2,
            @TuMoc DATETIME2,
            @SoXet INT,
            @SoDoi INT;

    SET @Ngay = ISNULL(@Ngay, CAST(SYSDATETIME() AS DATE));
    SET @TinhLaiToanBo = ISNULL(@TinhLaiToanBo, 0);

    BEGIN TRY
        IF @SoNgayBu IS NULL OR @SoNgayBu < 1 OR @SoNgayBu > 366
            THROW 68001, N'SoNgayBu phải từ 1 đến 366.', 1;

        IF @Ngay > CAST(SYSDATETIME() AS DATE)
            THROW 68002, N'Không xét hạng cho ngày trong tương lai.', 1;

        -- Hóa đơn có NgayLap >= @MocKy còn trong kỳ 12 tháng tính đến @Ngay
        SET @MocKy = CAST(DATEADD(MONTH, -12, @Ngay) AS DATETIME2);
        SET @TuMoc = DATEADD(DAY, -@SoNgayBu, @MocKy);

        CREATE TABLE #DS (MaHV CHAR(10) NOT NULL PRIMARY KEY);

        IF @TinhLaiToanBo = 1
            INSERT INTO #DS (MaHV) SELECT MaHV FROM dbo.HOIVIEN;
        ELSE
            INSERT INTO #DS (MaHV)
            SELECT DISTINCT h.MaHV
            FROM dbo.HOADON AS h
            WHERE h.NgayLap >= @TuMoc AND h.NgayLap < @MocKy
              AND h.TrangThai = N'Đã thanh toán';

        SET @SoXet = @@ROWCOUNT;

        IF @InOuterTran = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnsTransaction = 1;
        END
        ELSE
        BEGIN
            SAVE TRANSACTION sp_XetHangTheoKy_Savepoint;
            SET @SavepointCreated = 1;
        END

        UPDATE hv
        SET hv.ChiTieuNam = k.ChiTieuMoi,
            hv.HangTV = ISNULL(r.HangTV, hv.HangTV)
        FROM dbo.HOIVIEN AS hv
        JOIN #DS AS d ON d.MaHV = hv.MaHV
        CROSS APPLY (
            SELECT ISNULL(SUM(x.TongTien), 0) AS ChiTieuMoi
            FROM dbo.HOADON AS x
            WHERE x.MaHV = hv.MaHV
              AND x.TrangThai = N'Đã thanh toán'
              AND x.NgayLap >= @MocKy
        ) AS k
        OUTER APPLY dbo.fn_GetHangTVByChiTieu(k.ChiTieuMoi) AS r
        WHERE hv.ChiTieuNam <> k.ChiTieuMoi
           OR hv.HangTV <> ISNULL(r.HangTV, hv.HangTV);

        SET @SoDoi = @@ROWCOUNT;

        IF @OwnsTransaction = 1
            COMMIT TRANSACTION;

        SELECT @Ngay AS NgayXet, CAST(@MocKy AS DATE) AS TinhTuNgay,
               @SoXet AS SoHoiVienXet, @SoDoi AS SoHoiVienThayDoi;
    END TRY
    BEGIN CATCH
        IF @OwnsTransaction = 1 AND @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        ELSE IF @SavepointCreated = 1 AND XACT_STATE() = 1
            ROLLBACK TRANSACTION sp_XetHangTheoKy_Savepoint;
        THROW;
    END CATCH;
END;
GO

PRINT N'[OK] 25_sp_XetHangTheoKy (RB06 - 12 tháng trượt).';
GO
