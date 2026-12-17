-- =====================================================================
-- File: Scenario_09_QuanLyKho_TonKho.sql
-- Scenario ID: UC-09
-- Business Process: Q9 – Quản lý kho
-- Actor: Quản lý kho, NV bán hàng, Quản lý CN
-- Mục đích: Tra cứu tồn kho, cảnh báo tồn thấp, nhập/xuất/điều chuyển
-- =====================================================================
-- Required Tables:
--   TONKHO, SANPHAM, CHINHANH, (LICHSU_KHO - pending approval)
-- Relevant Indexes: PK_TONKHO (MaCN, MaSP), IX_TONKHO_SoLuong, IX_TONKHO_MaCN
-- Relevant RB: RB13, RB14, RB15, RB16
-- =====================================================================

USE FitLifeHub;
GO

-- =====================================================================
-- 9.1 Tra cứu tồn kho theo chi nhánh
-- Input: @MaCN
-- Output: Danh sách SP, số lượng tồn, ngưỡng, trạng thái cảnh báo
-- =====================================================================
DECLARE @MaCN_Stock CHAR(5) = N'CN001';

SELECT
    t.MaCN,
    cn.TenCN,
    t.MaSP,
    s.TenSP,
    s.LoaiSP,
    t.SoLuongTon,
    t.NguongTonToiThieu,
    t.DaCanhBaoTonThap,
    CASE
        WHEN t.SoLuongTon <= t.NguongTonToiThieu THEN N'CẢNH BÁO'
        ELSE N'Bình thường'
    END AS TrangThaiTon
FROM dbo.TONKHO t
JOIN dbo.SANPHAM s ON s.MaSP = t.MaSP
JOIN dbo.CHINHANH cn ON cn.MaCN = t.MaCN
WHERE t.MaCN = @MaCN_Stock
ORDER BY
    CASE WHEN t.SoLuongTon <= t.NguongTonToiThieu THEN 0 ELSE 1 END,
    t.SoLuongTon;
GO

-- =====================================================================
-- 9.2 Danh sách sản phẩm cần cảnh báo tồn thấp (Filtered Index logic)
-- Output: SP có SoLuongTon <= NguongTonToiThieu, chưa cảnh báo
-- =====================================================================
SELECT
    t.MaCN,
    cn.TenCN,
    t.MaSP,
    s.TenSP,
    s.LoaiSP,
    t.SoLuongTon,
    t.NguongTonToiThieu,
    t.DaCanhBaoTonThap
FROM dbo.TONKHO t
JOIN dbo.SANPHAM s ON s.MaSP = t.MaSP
JOIN dbo.CHINHANH cn ON cn.MaCN = t.MaCN
WHERE t.SoLuongTon <= t.NguongTonToiThieu
  AND t.DaCanhBaoTonThap = 0
ORDER BY t.MaCN, t.SoLuongTon;
GO

-- =====================================================================
-- 9.3 Tra cứu tồn kho một sản phẩm cụ thể tại tất cả CN
-- Input: @MaSP
-- Output: Tồn kho tại từng CN
-- =====================================================================
DECLARE @MaSP_Lookup CHAR(10) = N'SP001';

SELECT
    t.MaCN,
    cn.TenCN,
    t.SoLuongTon,
    t.NguongTonToiThieu,
    t.DaCanhBaoTonThap
FROM dbo.TONKHO t
JOIN dbo.CHINHANH cn ON cn.MaCN = t.MaCN
WHERE t.MaSP = @MaSP_Lookup
ORDER BY t.MaCN;
GO

-- =====================================================================
-- 9.4 Cập nhật tồn kho: Nhập kho (Tăng SoLuongTon, reset cảnh báo)
-- Input: @MaCN, @MaSP, @SoLuongNhap
-- Logic: UPDATE TONKHO SET SoLuongTon += @Qty, DaCanhBaoTonThap = CASE WHEN SoLuongTon > Nguong THEN 0 ELSE DaCanhBaoTonThap END
-- =====================================================================
DECLARE @MaCN_Import CHAR(5) = N'CN001';
DECLARE @MaSP_Import CHAR(10) = N'SP001';
DECLARE @Qty_Import INT = 50;

BEGIN TRANSACTION;
BEGIN TRY
    UPDATE dbo.TONKHO
    SET SoLuongTon = SoLuongTon + @Qty_Import,
        DaCanhBaoTonThap = CASE
            WHEN (SoLuongTon + @Qty_Import) > NguongTonToiThieu THEN 0
            ELSE DaCanhBaoTonThap
        END
    WHERE MaCN = @MaCN_Import AND MaSP = @MaSP_Import;

    IF @@ROWCOUNT = 0
        THROW 50001, N'Không tìm thấy bản ghi TONKHO để cập nhật', 1;

    SELECT MaCN, MaSP, SoLuongTon, NguongTonToiThieu, DaCanhBaoTonThap
    FROM dbo.TONKHO
    WHERE MaCN = @MaCN_Import AND MaSP = @MaSP_Import;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- 9.5 Cập nhật tồn kho: Xuất kho (Giảm SoLuongTon, check không âm)
-- Input: @MaCN, @MaSP, @Qty
-- Logic: CHECK SoLuongTon >= @Qty trước khi UPDATE
-- =====================================================================
DECLARE @MaCN_Export CHAR(5) = N'CN001';
DECLARE @MaSP_Export CHAR(10) = N'SP001';
DECLARE @Qty_Export INT = 10;

BEGIN TRANSACTION;
BEGIN TRY
    IF NOT EXISTS (
        SELECT 1 FROM dbo.TONKHO
        WHERE MaCN = @MaCN_Export AND MaSP = @MaSP_Export AND SoLuongTon >= @Qty_Export
    )
        THROW 50002, N'Tồn kho không đủ để xuất', 1;

    UPDATE dbo.TONKHO
    SET SoLuongTon = SoLuongTon - @Qty_Export
    WHERE MaCN = @MaCN_Export AND MaSP = @MaSP_Export;

    SELECT MaCN, MaSP, SoLuongTon, NguongTonToiThieu, DaCanhBaoTonThap
    FROM dbo.TONKHO
    WHERE MaCN = @MaCN_Export AND MaSP = @MaSP_Export;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- 9.6 Điều chuyển kho giữa CN (Pending LICHSU_KHO table)
-- Logic: Xuất tại CN nguồn -> Nhập tại CN đích (trong 1 transaction)
-- =====================================================================
DECLARE @MaCN_Src CHAR(5) = N'CN001';
DECLARE @MaCN_Dest CHAR(5) = N'CN002';
DECLARE @MaSP_Transfer CHAR(10) = N'SP001';
DECLARE @Qty_Transfer INT = 20;

BEGIN TRANSACTION;
BEGIN TRY
    -- Check nguồn đủ
    IF NOT EXISTS (
        SELECT 1 FROM dbo.TONKHO
        WHERE MaCN = @MaCN_Src AND MaSP = @MaSP_Transfer AND SoLuongTon >= @Qty_Transfer
    )
        THROW 50003, N'Nguồn không đủ hàng để điều chuyển', 1;

    -- Xuất nguồn
    UPDATE dbo.TONKHO
    SET SoLuongTon = SoLuongTon - @Qty_Transfer
    WHERE MaCN = @MaCN_Src AND MaSP = @MaSP_Transfer;

    -- Nhập đích (INSERT nếu chưa có, UPDATE nếu có)
    IF EXISTS (SELECT 1 FROM dbo.TONKHO WHERE MaCN = @MaCN_Dest AND MaSP = @MaSP_Transfer)
    BEGIN
        UPDATE dbo.TONKHO
        SET SoLuongTon = SoLuongTon + @Qty_Transfer
        WHERE MaCN = @MaCN_Dest AND MaSP = @MaSP_Transfer;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.TONKHO (MaCN, MaSP, SoLuongTon, NguongTonToiThieu, DaCanhBaoTonThap)
        SELECT @MaCN_Dest, @MaSP_Transfer, @Qty_Transfer, t.NguongTonToiThieu, 0
        FROM dbo.TONKHO t
        WHERE t.MaCN = @MaCN_Src AND t.MaSP = @MaSP_Transfer;
    END

    COMMIT TRANSACTION;
    PRINT N'Điều chuyển thành công';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- =====================================================================
-- 9.7 Thống kê tồn kho tổng thể
-- Output: Tổng SP, tổng lượng, số SP cảnh báo, giá trị tồn kho ước lượng
-- =====================================================================
SELECT
    COUNT(DISTINCT t.MaSP) AS SoLoaiSP,
    SUM(t.SoLuongTon) AS TongSoLuong,
    SUM(CASE WHEN t.SoLuongTon <= t.NguongTonToiThieu THEN 1 ELSE 0 END) AS SoSPCanhBao,
    SUM(t.SoLuongTon * s.GiaBan) AS GiaTriTonKho_UocTinh
FROM dbo.TONKHO t
JOIN dbo.SANPHAM s ON s.MaSP = t.MaSP;
GO

-- =====================================================================
-- Validation Instructions:
-- 1. Chạy từng block riêng biệt (transaction blocks tự rollback nếu lỗi)
-- 2. Verify RB13: SoLuongTon >= 0 (CK_TONKHO_SoLuongTon)
-- 3. Verify RB14: Kiểm tra tồn trước xuất (sp_LapHoaDon early check, sp_ThanhToanHoaDon final)
-- 3. Verify RB15: Trừ kho 1 lần khi HD Đã TT (DaTruKho flag)
-- 4. Verify RB16: NguongTonToiThieu >= 0, cảnh báo khi <= ngưỡng & DaCanhBaoTonThap=0
-- 4. Index IX_TONKHO_SoLuong (index thường, KHÔNG filtered - predicate 2 cột)
-- 5. IX_TONKHO_MaCN supports 9.1, 9.3
-- 6. PK_TONKHO (MaCN, MaSP) clustered supports all queries
-- 7. LICHSU_KHO pending approval - scripts 9.4-9.6 dùng transaction thủ công
-- =====================================================================