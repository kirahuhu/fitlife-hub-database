-- =============================================================
-- File: 99_Reset_DevOnly.sql
-- =============================================================
-- !! CẢNH BÁO NẶNG !! FILE CHỈ DÀNH CHO MÔI TRƯỜNG PHÁT TRIỂN THỬ NGHIỆM !!
-- !! THỰC THI FILE NÀY SẠP XÓA TOÀN BỘ DỮ LIỆU VÀ CẤU TRÚC CỦA DATABASE !!
-- !!
-- File này KHÔNG thuộc quy trình triển khai thông thường (luồng 1-7).
-- Không được đưa vào pipeline/CICD/CI chạy tự động.
-- Chỉ dùng khi cần reset tay môi trường dev thử nghiệm sau khi đã backup.
--
-- Hành vi: DROP DATABASE FitLifeHub (xóa toàn bộ dữ liệu và schema),
--          sau đó khuyến nghị chạy lại luồng 1-7:
--            00 -> 01 -> 02 -> 03 -> 04 -> 05
-- =============================================================

USE master;
GO

-- Yêu cầu: đã backup và chỉ dùng trên môi trường phát triển thử nghiệm.
-- DROP DATABASE yêu cầu không có kết nối khác; SINGLE_USER + ROLLBACK IMMEDIATE
-- sẽ ngắt các kết nối đang mở (có thể gây gián đoạn - chỉ dùng trên dev).
IF DB_ID(N'FitLifeHub') IS NOT NULL
BEGIN
    PRINT N'*** CAU HON: RESET DEV - XOA TOAN BO DATABASE FitLifeHub (co the mat du lieu) ***';
    ALTER DATABASE FitLifeHub SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE FitLifeHub;
    PRINT N'Đã xóa database FitLifeHub. Chạy lại luồng 1-7 nếu cần tạo mới.';
END
ELSE
BEGIN
    PRINT N'Database FitLifeHub không tồn tại. Không có gì để xóa.';
END
GO

-- Ghi chú: Không chạy file này trên production/cơ sở dữ liệu thực tế.
-- Không có lệnh DROP TABLE/DROP CONSTRAINT nào trong luồng 1-7 thông thường;
-- reset duy nhất ở đây là DROP DATABASE, chỉ trong file riêng này.
GO
