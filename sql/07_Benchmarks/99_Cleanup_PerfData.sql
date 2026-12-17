-- =====================================================================
-- File: 99_Cleanup_PerfData.sql
-- Mục tiêu: Dọn schema perf (chỉ dữ liệu benchmark).
-- Database: FitLifeHub (SQL Server 2022)
-- An toàn: Chỉ xóa schema perf; không touching 16 bảng chính.
-- =====================================================================

USE FitLifeHub;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

IF OBJECT_ID(N'perf.CHECKIN_Partitioned', N'U') IS NOT NULL DROP TABLE perf.CHECKIN_Partitioned;
IF OBJECT_ID(N'perf.CHECKIN', N'U') IS NOT NULL DROP TABLE perf.CHECKIN;
IF OBJECT_ID(N'perf.CHITIETBANHANG', N'U') IS NOT NULL DROP TABLE perf.CHITIETBANHANG;
IF OBJECT_ID(N'perf.HOADON', N'U') IS NOT NULL DROP TABLE perf.HOADON;
IF OBJECT_ID(N'perf.TONKHO', N'U') IS NOT NULL DROP TABLE perf.TONKHO;
IF OBJECT_ID(N'perf.SANPHAM', N'U') IS NOT NULL DROP TABLE perf.SANPHAM;
IF OBJECT_ID(N'perf.HOIVIEN', N'U') IS NOT NULL DROP TABLE perf.HOIVIEN;
IF OBJECT_ID(N'perf.Numbers', N'U') IS NOT NULL DROP TABLE perf.Numbers;

IF SCHEMA_ID(N'perf') IS NOT NULL
    DROP SCHEMA perf;
GO
PRINT N'Đã dọn schema perf.';
GO