-- =====================================================================
-- File: 26_BaoCao_TongHop.sql
-- Mục tiêu: Bài toán 3 của đề cương - "Bùng nổ dữ liệu Log & Báo cáo doanh
--           thu chậm": báo cáo doanh thu và lượt check-in theo khung giờ
--           không phải quét lại toàn bộ HOADON / CHECKIN.
-- Database: FitLifeHub (SQL Server 2022+)
-- RB Mapping: RB04 (dữ liệu tổng hợp nhất quán với giao dịch gốc), Q10
-- Mã lỗi: 66001-66004
-- =====================================================================
-- Thiết kế (dữ liệu dư thừa có chủ đích, phải ghi rõ theo Guideline #2 Ch06):
--
-- (1) Doanh thu: INDEXED VIEW dbo.vw_DoanhThu_CN_Ngay
--     - Lưu sẵn SUM(TongTien), COUNT_BIG(*) theo (Ngay, MaCN) của hóa đơn
--       'Đã thanh toán'.
--     - SQL Server tự cập nhật view trong cùng transaction với lệnh ghi
--       HOADON, nên luôn khớp giao dịch gốc (RB04), không cần job.
--     - Đánh đổi: các lần thanh toán cùng chi nhánh trong cùng ngày cùng cập
--       nhật một dòng của view. Tần suất thanh toán thấp hơn nhiều so với
--       check-in nên chấp nhận được.
--
-- (2) Check-in theo khung giờ: BẢNG TỔNG HỢP dbo.TONGHOP_CHECKIN_GIO
--     - Không dùng indexed view / trigger trên CHECKIN vì:
--         a. Mỗi lượt quẹt thẻ sẽ phải cập nhật cùng một dòng (MaCN, giờ),
--            làm nghẽn đúng thao tác cần < 50 ms (bài toán 1).
--         b. Indexed view trên bảng phân vùng chặn SWITCH/TRUNCATE partition
--            khi dọn log cũ.
--     - sp_TongHop_CheckIn tổng hợp từng ngày đã kết thúc (chạy job mỗi đêm,
--       ví dụ 00:30). Chỉ đọc 1 partition của CHECKIN nhờ điều kiện khoảng
--       trên TGVao.
--     - Log CHECKIN cũ có thể dọn theo partition; số liệu báo cáo vẫn còn.
--     - sp_BaoCao_CheckInKhungGio: ngày đã tổng hợp đọc bảng tổng hợp, ngày
--       chưa tổng hợp (thường là hôm nay) đọc trực tiếp CHECKIN.
--
-- (3) Tỷ lệ lấp đầy (%) = lượt vào trong giờ / CHINHANH.SucChua * 100, tính ngay khi
--     đọc báo cáo nên đổi sức chứa thì không phải tổng hợp lại.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
GO

-- =====================================================================
-- 1. Indexed view doanh thu theo chi nhánh và ngày
-- =====================================================================
CREATE OR ALTER VIEW dbo.vw_DoanhThu_CN_Ngay
WITH SCHEMABINDING
AS
SELECT
    h.MaCN,
    CAST(h.NgayLap AS DATE) AS Ngay,
    SUM(h.TongTien)         AS DoanhThu,
    COUNT_BIG(*)            AS SoHoaDon
FROM dbo.HOADON AS h
WHERE h.TrangThai = N'Đã thanh toán'
GROUP BY h.MaCN, CAST(h.NgayLap AS DATE);
GO

-- CREATE OR ALTER VIEW xóa index cũ của view, nên luôn tạo lại khi chưa có.
IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE object_id = OBJECT_ID(N'dbo.vw_DoanhThu_CN_Ngay')
                 AND name = N'UCX_vw_DoanhThu_CN_Ngay')
    CREATE UNIQUE CLUSTERED INDEX UCX_vw_DoanhThu_CN_Ngay
        ON dbo.vw_DoanhThu_CN_Ngay (Ngay, MaCN);
GO

-- =====================================================================
-- 2. Bảng tổng hợp lượt check-in theo giờ
-- =====================================================================
IF OBJECT_ID(N'dbo.TONGHOP_CHECKIN_GIO', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TONGHOP_CHECKIN_GIO (
        Ngay         DATE       NOT NULL,
        MaCN         CHAR(5)    NOT NULL,
        Gio          TINYINT    NOT NULL,
        SoLuotVao    INT        NOT NULL,
        SoHoiVien    INT        NOT NULL,
        TGTongHop    DATETIME2  NOT NULL
            CONSTRAINT DF_TONGHOP_CHECKIN_GIO_TGTongHop DEFAULT SYSDATETIME(),
        CONSTRAINT PK_TONGHOP_CHECKIN_GIO PRIMARY KEY CLUSTERED (Ngay, MaCN, Gio),
        CONSTRAINT FK_TONGHOP_CHECKIN_GIO_CHINHANH FOREIGN KEY (MaCN)
            REFERENCES dbo.CHINHANH (MaCN),
        CONSTRAINT CK_TONGHOP_CHECKIN_GIO_Gio CHECK (Gio BETWEEN 0 AND 23),
        CONSTRAINT CK_TONGHOP_CHECKIN_GIO_SoLuot CHECK (SoLuotVao >= 0 AND SoHoiVien >= 0 AND SoHoiVien <= SoLuotVao)
    );
END
GO

-- =====================================================================
-- 3. sp_TongHop_CheckIn: tổng hợp một ngày đã kết thúc (chạy lại được)
-- =====================================================================
CREATE OR ALTER PROCEDURE dbo.sp_TongHop_CheckIn
    @Ngay DATE = NULL      -- NULL = hôm qua
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT OFF;

    DECLARE @InOuterTran BIT = CASE WHEN @@TRANCOUNT > 0 THEN 1 ELSE 0 END,
            @OwnsTransaction BIT = 0,
            @SavepointCreated BIT = 0,
            @HomNay DATE = CAST(SYSDATETIME() AS DATE),
            @Tu DATETIME2,
            @Den DATETIME2,
            @SoDong INT;

    SET @Ngay = ISNULL(@Ngay, DATEADD(DAY, -1, @HomNay));

    BEGIN TRY
        IF @Ngay >= @HomNay
            THROW 66001, N'Chỉ tổng hợp được ngày đã kết thúc (trước hôm nay).', 1;

        -- Điều kiện khoảng trên cột phân vùng để chỉ đọc 1 partition
        SET @Tu  = CAST(@Ngay AS DATETIME2);
        SET @Den = DATEADD(DAY, 1, @Tu);

        IF @InOuterTran = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnsTransaction = 1;
        END
        ELSE
        BEGIN
            SAVE TRANSACTION sp_TongHop_CheckIn_Savepoint;
            SET @SavepointCreated = 1;
        END

        DELETE FROM dbo.TONGHOP_CHECKIN_GIO WHERE Ngay = @Ngay;

        INSERT INTO dbo.TONGHOP_CHECKIN_GIO (Ngay, MaCN, Gio, SoLuotVao, SoHoiVien)
        SELECT @Ngay,
               c.MaCN,
               CAST(DATEPART(HOUR, c.TGVao) AS TINYINT),
               COUNT(*),
               COUNT(DISTINCT c.MaHV)
        FROM dbo.CHECKIN AS c
        WHERE c.TGVao >= @Tu AND c.TGVao < @Den
        GROUP BY c.MaCN, DATEPART(HOUR, c.TGVao);

        SET @SoDong = @@ROWCOUNT;

        IF @OwnsTransaction = 1
            COMMIT TRANSACTION;

        SELECT @Ngay AS Ngay, @SoDong AS SoDongTongHop;
    END TRY
    BEGIN CATCH
        IF @OwnsTransaction = 1 AND @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        ELSE IF @SavepointCreated = 1 AND XACT_STATE() = 1
            ROLLBACK TRANSACTION sp_TongHop_CheckIn_Savepoint;
        THROW;
    END CATCH;
END;
GO

-- =====================================================================
-- 4. sp_BaoCao_DoanhThu: doanh thu theo ngày / tháng / quý / năm
--    @MaCN NULL = mọi chi nhánh; @GopToanHeThong = 1: cộng 12 chi nhánh
-- =====================================================================
CREATE OR ALTER PROCEDURE dbo.sp_BaoCao_DoanhThu
    @TuNgay DATE,
    @DenNgay DATE,
    @Nhom VARCHAR(5) = 'THANG',          -- NGAY | THANG | QUY | NAM
    @MaCN CHAR(5) = NULL,
    @GopToanHeThong BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay > @DenNgay
        THROW 66002, N'Khoảng ngày không hợp lệ (TuNgay phải nhỏ hơn hoặc bằng DenNgay).', 1;

    SET @Nhom = UPPER(@Nhom);
    IF @Nhom IS NULL OR @Nhom NOT IN ('NGAY', 'THANG', 'QUY', 'NAM')
        THROW 66003, N'Kiểu nhóm phải là NGAY, THANG, QUY hoặc NAM.', 1;

    IF @MaCN IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CHINHANH WHERE MaCN = @MaCN)
        THROW 66004, N'Chi nhánh không tồn tại.', 1;

    WITH Nguon AS (
        SELECT v.MaCN,
               CASE @Nhom
                   WHEN 'NGAY'  THEN v.Ngay
                   WHEN 'THANG' THEN DATEFROMPARTS(YEAR(v.Ngay), MONTH(v.Ngay), 1)
                   WHEN 'QUY'   THEN DATEFROMPARTS(YEAR(v.Ngay), (DATEPART(QUARTER, v.Ngay) - 1) * 3 + 1, 1)
                   ELSE              DATEFROMPARTS(YEAR(v.Ngay), 1, 1)
               END AS KyBatDau,
               v.DoanhThu,
               v.SoHoaDon
        FROM dbo.vw_DoanhThu_CN_Ngay AS v WITH (NOEXPAND)
        WHERE v.Ngay >= @TuNgay AND v.Ngay <= @DenNgay
          AND (@MaCN IS NULL OR v.MaCN = @MaCN)
    )
    SELECT n.KyBatDau,
           CASE WHEN @GopToanHeThong = 1 THEN NULL ELSE n.MaCN END AS MaCN,
           CASE WHEN @GopToanHeThong = 1 THEN N'Toàn hệ thống' ELSE MAX(c.TenCN) END AS TenCN,
           SUM(n.DoanhThu)                AS DoanhThu,
           CAST(SUM(n.SoHoaDon) AS INT)   AS SoHoaDon
    FROM Nguon AS n
    JOIN dbo.CHINHANH AS c ON c.MaCN = n.MaCN
    GROUP BY n.KyBatDau, CASE WHEN @GopToanHeThong = 1 THEN NULL ELSE n.MaCN END
    ORDER BY n.KyBatDau, MaCN
    OPTION (RECOMPILE);
END;
GO

-- =====================================================================
-- 5. sp_BaoCao_CheckInKhungGio: lượt check-in theo ngày, giờ, chi nhánh
--    Ngày <= ngày tổng hợp gần nhất: đọc TONGHOP_CHECKIN_GIO
--    Ngày sau đó (thường là hôm nay): đọc trực tiếp CHECKIN
-- =====================================================================
CREATE OR ALTER PROCEDURE dbo.sp_BaoCao_CheckInKhungGio
    @TuNgay DATE,
    @DenNgay DATE,
    @MaCN CHAR(5) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay > @DenNgay
        THROW 66002, N'Khoảng ngày không hợp lệ (TuNgay phải nhỏ hơn hoặc bằng DenNgay).', 1;

    IF @MaCN IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CHINHANH WHERE MaCN = @MaCN)
        THROW 66004, N'Chi nhánh không tồn tại.', 1;

    DECLARE @NgayTongHopCuoi DATE = (SELECT MAX(Ngay) FROM dbo.TONGHOP_CHECKIN_GIO);
    DECLARE @TuTrucTiep DATE =
        CASE WHEN @NgayTongHopCuoi IS NULL OR @NgayTongHopCuoi < @TuNgay
             THEN @TuNgay
             ELSE DATEADD(DAY, 1, @NgayTongHopCuoi) END;
    DECLARE @Tu DATETIME2 = CAST(@TuTrucTiep AS DATETIME2),
            @Den DATETIME2 = DATEADD(DAY, 1, CAST(@DenNgay AS DATETIME2));

    SELECT k.Ngay, k.MaCN, c.TenCN, k.Gio, k.SoLuotVao, k.SoHoiVien, k.Nguon,
           c.SucChua,
           CAST(k.SoLuotVao * 100.0 / c.SucChua AS DECIMAL(9,2)) AS TyLeLapDay   -- % = lượt vào trong giờ / sức chứa
    FROM (
        SELECT t.Ngay, t.MaCN, t.Gio, t.SoLuotVao, t.SoHoiVien,
               CAST('TONGHOP' AS VARCHAR(10)) AS Nguon
        FROM dbo.TONGHOP_CHECKIN_GIO AS t
        WHERE t.Ngay >= @TuNgay AND t.Ngay <= @DenNgay
          AND t.Ngay < @TuTrucTiep
          AND (@MaCN IS NULL OR t.MaCN = @MaCN)

        UNION ALL

        SELECT CAST(ci.TGVao AS DATE),
               ci.MaCN,
               CAST(DATEPART(HOUR, ci.TGVao) AS TINYINT),
               COUNT(*),
               COUNT(DISTINCT ci.MaHV),
               CAST('TRUCTIEP' AS VARCHAR(10))
        FROM dbo.CHECKIN AS ci
        WHERE @TuTrucTiep <= @DenNgay
          AND ci.TGVao >= @Tu AND ci.TGVao < @Den
          AND (@MaCN IS NULL OR ci.MaCN = @MaCN)
        GROUP BY CAST(ci.TGVao AS DATE), ci.MaCN, DATEPART(HOUR, ci.TGVao)
    ) AS k
    JOIN dbo.CHINHANH AS c ON c.MaCN = k.MaCN
    ORDER BY k.Ngay, k.MaCN, k.Gio
    OPTION (RECOMPILE);
END;
GO

PRINT N'[OK] 26_BaoCao_TongHop: vw_DoanhThu_CN_Ngay (indexed), TONGHOP_CHECKIN_GIO, sp_TongHop_CheckIn, sp_BaoCao_DoanhThu, sp_BaoCao_CheckInKhungGio.';
GO
