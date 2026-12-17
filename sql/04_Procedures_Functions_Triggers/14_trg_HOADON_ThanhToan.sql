-- =====================================================================
-- File: 14_trg_HOADON_ThanhToan.sql
-- Mục tiêu: Trigger tự động kích hoạt gói, cộng Loyalty, cập nhật ChiTieuNam
--           khi HOADON chuyển sang 'Đã thanh toán'
-- Database: FitLifeHub (SQL Server 2022)
-- RB Mapping: RB04, RB05, RB06, RB15, RB23
-- Trạng thái: OPTIONAL - Chờ nhóm xác nhận (thay thế logic trong sp_ThanhToanHoaDon)
-- =====================================================================
-- Lưu ý: Trigger này là phương án thay thế cho logic trong sp_ThanhToanHoaDon.
--        Chỉ deploy MỘT trong hai: trigger HOẶC SP, không phải cả hai.
--        Trigger chạy trong cùng transaction với UPDATE HOADON.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

CREATE OR ALTER TRIGGER dbo.trg_HOADON_ThanhToan
ON dbo.HOADON
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Chỉ xử lý khi TrangThai chuyển sang 'Đã thanh toán'
    IF NOT EXISTS (
        SELECT 1
        FROM inserted i
        JOIN deleted d ON d.MaHD = i.MaHD
        WHERE i.TrangThai = N'Đã thanh toán'
          AND d.TrangThai <> N'Đã thanh toán'
    )
        RETURN;

    -- Cursor xử lý từng hóa đơn (hỗ trợ multi-row UPDATE)
    DECLARE @MaHD CHAR(10), @MaHV CHAR(10), @MaCN CHAR(5), @TongTien DECIMAL(15,0), @DaTruKho BIT;

    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
    SELECT i.MaHD, i.MaHV, i.MaCN, i.TongTien, i.DaTruKho
    FROM inserted i
    JOIN deleted d ON d.MaHD = i.MaHD
    WHERE i.TrangThai = N'Đã thanh toán'
      AND d.TrangThai <> N'Đã thanh toán';

    OPEN cur;
    FETCH NEXT FROM cur INTO @MaHD, @MaHV, @MaCN, @TongTien, @DaTruKho;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRY
            -- 1. Trừ kho (chỉ khi DaTruKho = 0) - RB15
            IF @DaTruKho = 0
            BEGIN
                UPDATE t
                SET t.SoLuongTon = t.SoLuongTon - x.SoLuongYeuCau
                FROM dbo.TONKHO t
                JOIN (
                    SELECT d.MaSP, SUM(d.SoLuong) AS SoLuongYeuCau
                    FROM dbo.CHITIETBANHANG d
                    WHERE d.MaHD = @MaHD AND d.MaSP IS NOT NULL
                    GROUP BY d.MaSP
                ) x ON x.MaSP = t.MaSP AND t.MaCN = @MaCN;
            END

            -- 2. Kích hoạt gói: tạo DANGKYGOI cho mỗi MaGoi - RB23
            DECLARE @NgayBD DATE = CAST(SYSDATETIME() AS DATE);

            INSERT INTO dbo.DANGKYGOI
                (MaDKG, MaHV, MaGoi, MaHD, NgayBD, NgayHetHan, SoBuoiConLai, GiaBan, TrangThai)
            SELECT
                N'DG' + RIGHT(N'00000000' + CONVERT(NVARCHAR(10), NEXT VALUE FOR dbo.Seq_MaDKG, 0), 8),
                @MaHV,
                d.MaGoi,
                @MaHD,
                @NgayBD,
                DATEADD(DAY, g.ThoiHan, @NgayBD), -- FIX: ThoiHan tính theo NGÀY
                CASE WHEN g.LoaiGoi = N'PT 1-1' THEN gp.SoBuoiPT ELSE NULL END,
                d.DonGia,
                N'Đang hoạt động'
            FROM dbo.CHITIETBANHANG d
            JOIN dbo.GOIDICHVU g ON g.MaGoi = d.MaGoi
            LEFT JOIN dbo.GOIPT gp ON gp.MaGoi = d.MaGoi
            WHERE d.MaHD = @MaHD
              AND d.MaGoi IS NOT NULL
              AND NOT EXISTS (
                  SELECT 1 FROM dbo.DANGKYGOI k
                  WHERE k.MaHD = @MaHD AND k.MaGoi = d.MaGoi
              );

            -- 3. Cập nhật Loyalty & ChiTieuNam - RB05, RB06
            DECLARE @SoDiem INT = CAST(@TongTien / 100000 AS INT); -- 1 điểm / 100k VNĐ, floor

            UPDATE dbo.HOIVIEN
            SET DiemLoyalty = DiemLoyalty + @SoDiem,
                ChiTieuNam = ChiTieuNam + @TongTien
                -- HangTV KHÔNG tự động cập nhật (thiếu ngưỡng chính thức - RB06)
            WHERE MaHV = @MaHV;

            -- 4. Đánh dấu đã trừ kho
            UPDATE dbo.HOADON
            SET DaTruKho = 1
            WHERE MaHD = @MaHD;

        END TRY
        BEGIN CATCH
            -- Rollback transaction sẽ được caller xử lý
            THROW;
        END CATCH

        FETCH NEXT FROM cur INTO @MaHD, @MaHV, @MaCN, @TongTien, @DaTruKho;
    END

    CLOSE cur;
    DEALLOCATE cur;
END;
GO