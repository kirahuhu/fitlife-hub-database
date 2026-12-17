-- =============================================
-- File: 00_CreateDatabase.sql
-- Mục tiêu: Tạo Database FitLifeHub nếu chưa tồn tại
-- Thứ tự chạy: 1/7
-- =============================================

IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = N'FitLifeHub')
BEGIN
    CREATE DATABASE FitLifeHub;
END

GO

USE FitLifeHub;

GO
