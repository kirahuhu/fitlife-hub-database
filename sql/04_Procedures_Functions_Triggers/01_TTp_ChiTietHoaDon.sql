-- =====================================================================
-- File: 01_TTp_ChiTietHoaDon.sql
-- Mục tiêu: Tạo User-Defined Table Type (TVP) cho chi tiết hóa đơn.
-- Database: FitLifeHub (SQL Server 2022)
-- Trạng thái: SOURCE ONLY — file này chưa được deploy; chờ review/phê duyệt.
-- =====================================================================
-- Cấu trúc:
--   MaSP    CHAR(10) NULL  — Mã sản phẩm; NULL khi dòng là gói dịch vụ
--   MaGoi   CHAR(10) NULL  — Mã gói dịch vụ; NULL khi dòng là sản phẩm
--   SoLuong INT      NOT NULL
--
-- Ràng buộc đầu vào (SP kiểm tra và THROW; TVP chỉ đảm bảo kiểu/NULL):
--   - Mỗi dòng phải có đúng một trong MaSP/MaGoi khác NULL/trống (RB22).
--   - SoLuong > 0.
--   - Không có DonGia trong TVP: SP tự lấy SANPHAM.GiaBan/GOIDICHVU.GiaTien.
--
-- Lý do chọn TVP:
--   - Truyền nhiều dòng trong một lần gọi, tránh nhiều vòng lặp/client.
--   - READONLY: SP không sửa trực tiếp TVP, chỉ đọc để validate/insert.
--   - Kiểm tra nghiệp vụ phức tạp (XOR, tồn tại, trạng thái KD, tồn kho sớm,
--     tổng tiền) nên đặt trong SP thay vì phụ thuộc CHECK của type.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

IF OBJECT_ID(N'dbo.TTp_ChiTietHoaDon', N'TT') IS NULL
BEGIN
    EXEC(N'
        CREATE TYPE dbo.TTp_ChiTietHoaDon AS TABLE
        (
            MaSP    CHAR(10) NULL,
            MaGoi   CHAR(10) NULL,
            SoLuong INT      NOT NULL
        );
    ');
    PRINT N'Đã tạo type dbo.TTp_ChiTietHoaDon.';
END
ELSE
BEGIN
    PRINT N'dbo.TTp_ChiTietHoaDon đã tồn tại; giữ nguyên (idempotent).';
END
GO