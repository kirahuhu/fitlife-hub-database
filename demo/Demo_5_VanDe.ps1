# =====================================================================
# File: demo/Demo_5_VanDe.ps1
# Mục tiêu: Trình diễn 5 vấn đề hiệu năng / nghiệp vụ của đồ án và bảng so sánh index, partition.
#
#   1  Giờ cao điểm: 100 phiên cùng check-in, tổng 10.000 lượt
#   2  Đặt lịch PT: 20 hội viên cùng đặt 1 PT, cùng 1 giờ
#   3  Báo cáo toàn chuỗi: cách cũ và cách mới, cùng kết quả
#   4  Xét hạng hội viên ngay khi thanh toán
#   5  PT chuyển chi nhánh giữa tháng: hoa hồng tính đúng nơi dạy
#   6  So sánh có / không có index, partition
#   0  Tạo lại database demo sạch
#
# Cách chạy (PowerShell, từ thư mục gốc repo):
#   powershell -ExecutionPolicy Bypass -File demo/Demo_5_VanDe.ps1              (hiện menu)
#   powershell -ExecutionPolicy Bypass -File demo/Demo_5_VanDe.ps1 -Chon 1      (chạy 1 mục)
#   powershell -ExecutionPolicy Bypass -File demo/Demo_5_VanDe.ps1 -Chon 1,2,3  (chạy nhiều mục)
#
# Database sử dụng:
#   Mục 1, 2, 4, 5: FitLifeHub_Demo, bản sao của FitLifeHub, tự tạo ở lần chạy đầu.
#   Mục 3, 6      : FitLifeHub_Benchmark, tạo bằng sql/07_Benchmarks (01 rồi 02).
#   FitLifeHub chỉ được sao lưu (COPY_ONLY) để tạo bản sao, không bị ghi dữ liệu.
#
# Yêu cầu: FitLifeHub đã deploy; sqlcmd có trong PATH; tài khoản Windows có quyền tạo database.
# =====================================================================
param(
    [string]$Server = "localhost",
    [string]$Chon = "",
    [int]$SoPhien = 100,
    [int]$SoLuot = 100
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[System.Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::GetCultureInfo("vi-VN")   # 10.000 và 3,2
$script:CoLoi = $false
$DbDemo  = "FitLifeHub_Demo"
$DbBench = "FitLifeHub_Benchmark"
$ThuMucTai = Join-Path (Split-Path -Parent $PSScriptRoot) "tests\Performance\Auto"

# ---------------------------------------------------------------------
# Hàm dùng chung
# ---------------------------------------------------------------------
function Open-Db([string]$Db) {
    $cn = New-Object System.Data.SqlClient.SqlConnection "Server=$Server;Database=$Db;Integrated Security=True;TrustServerCertificate=True;Pooling=False"
    $cn.Open()
    return $cn
}

# Chạy 1 batch, trả về mảng DataTable (mỗi SELECT 1 bảng)
function Invoke-Batch($Cn, [string]$Sql) {
    $cmd = $Cn.CreateCommand()
    $cmd.CommandText = $Sql
    $cmd.CommandTimeout = 600
    $ds = New-Object System.Data.DataSet
    [void](New-Object System.Data.SqlClient.SqlDataAdapter $cmd).Fill($ds)
    return , @($ds.Tables)
}

function Test-Db([string]$Db) {
    $cn = Open-Db "master"
    try { return (Invoke-Batch $cn "SELECT DB_ID(N'$Db') AS Id")[0].Rows[0].Id -isnot [DBNull] } finally { $cn.Dispose() }
}

function Show-Table($Table) {
    if ($Table -is [System.Data.DataTable]) { $Table = $Table.Rows | Select-Object -Property @($Table.Columns | ForEach-Object { $_.ColumnName }) }
    $text = $Table | Format-Table -AutoSize | Out-String -Width 160
    $text.Trim("`r", "`n") -split "`r?`n" | ForEach-Object { Write-Host "  $_" }
    Write-Host ""
}

function Show-Title([string]$Ten, [string]$VanDe, [string]$GiaiPhap) {
    Write-Host ""
    Write-Host ("=" * 78) -ForegroundColor Cyan
    Write-Host "  $Ten" -ForegroundColor Cyan
    Write-Host ("=" * 78) -ForegroundColor Cyan
    Write-Host "  Vấn đề   : $VanDe"
    Write-Host "  Giải pháp: $GiaiPhap"
    Write-Host ""
}

function Show-Check([bool]$Dat, [string]$NoiDung) {
    if ($Dat) { Write-Host "  [ĐẠT]       $NoiDung" -ForegroundColor Green }
    else { Write-Host "  [KHÔNG ĐẠT] $NoiDung" -ForegroundColor Red; $script:CoLoi = $true }
}

function Format-So($So) { return ([decimal]$So).ToString("#,##0", [Globalization.CultureInfo]::GetCultureInfo("vi-VN")) }

# Đo số trang đọc (logical reads) và thời gian: chạy 1 lần làm nóng, rồi lấy trung vị 5 lần
function Measure-Sql($Cn, [string]$Sql) {
    [void](Invoke-Batch $Cn $Sql)
    $ms = foreach ($i in 1..5) {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        [void](Invoke-Batch $Cn $Sql)
        $sw.Elapsed.TotalMilliseconds
    }
    $io = New-Object System.Collections.ArrayList
    $nhan = [System.Data.SqlClient.SqlInfoMessageEventHandler] { param($s, $e) [void]$io.Add($e.Message) }.GetNewClosure()
    $Cn.add_InfoMessage($nhan)
    try {
        [void](Invoke-Batch $Cn "SET LANGUAGE us_english; SET STATISTICS IO ON;")
        $bang = (Invoke-Batch $Cn $Sql)[0]
        [void](Invoke-Batch $Cn "SET STATISTICS IO OFF;")
    }
    finally { $Cn.remove_InfoMessage($nhan) }
    $reads = 0
    [regex]::Matches(($io -join "`n"), "(?<!lob )logical reads (\d+)") | ForEach-Object { $reads += [int]$_.Groups[1].Value }
    return [pscustomobject]@{ Reads = $reads; Ms = [math]::Round(($ms | Sort-Object)[2], 1); Bang = $bang }
}

# ---------------------------------------------------------------------
# 0. Tạo lại FitLifeHub_Demo từ FitLifeHub
# ---------------------------------------------------------------------
function Reset-Demo {
    if (-not (Test-Db "FitLifeHub")) { throw "Chưa có database FitLifeHub. Hãy chạy deploy_on.sql trước." }
    Write-Host "  Đang tạo $DbDemo (bản sao của FitLifeHub)..."
    $cn = Open-Db "master"
    try {
        [void](Invoke-Batch $cn @'
SET NOCOUNT ON;
IF DB_ID(N'FitLifeHub_Demo') IS NOT NULL
BEGIN
    ALTER DATABASE FitLifeHub_Demo SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE FitLifeHub_Demo;
END;

DECLARE @BackupDir NVARCHAR(400) = CAST(SERVERPROPERTY('InstanceDefaultBackupPath') AS NVARCHAR(400)),
        @DataDir   NVARCHAR(400) = CAST(SERVERPROPERTY('InstanceDefaultDataPath')   AS NVARCHAR(400)),
        @LogDir    NVARCHAR(400) = CAST(SERVERPROPERTY('InstanceDefaultLogPath')    AS NVARCHAR(400));
IF RIGHT(@BackupDir, 1) <> N'\' SET @BackupDir += N'\';
IF RIGHT(@DataDir, 1)   <> N'\' SET @DataDir   += N'\';
IF RIGHT(@LogDir, 1)    <> N'\' SET @LogDir    += N'\';

DECLARE @Bak NVARCHAR(500) = @BackupDir + N'FitLifeHub_for_demo.bak', @Move NVARCHAR(MAX) = N'', @Sql NVARCHAR(MAX);
BACKUP DATABASE FitLifeHub TO DISK = @Bak WITH COPY_ONLY, INIT, FORMAT;

SELECT @Move += N', MOVE N''' + name + N''' TO N'''
              + CASE WHEN type_desc = N'LOG' THEN @LogDir ELSE @DataDir END
              + N'FitLifeHub_Demo_' + name
              + CASE WHEN type_desc = N'LOG' THEN N'.ldf' ELSE N'.mdf' END + N''''
FROM sys.master_files WHERE database_id = DB_ID(N'FitLifeHub');

SET @Sql = N'RESTORE DATABASE FitLifeHub_Demo FROM DISK = N''' + @Bak + N''' WITH REPLACE' + @Move + N';';
EXEC (@Sql);
ALTER DATABASE FitLifeHub_Demo SET RECOVERY SIMPLE;
'@)
    }
    finally { $cn.Dispose() }
    Write-Host "  Xong. $DbDemo đã sạch." -ForegroundColor Green
}

function Confirm-Demo { if (-not (Test-Db $DbDemo)) { Reset-Demo; Write-Host "" } }

function Confirm-Bench {
    if (-not (Test-Db $DbBench)) {
        throw "Chưa có database $DbBench. Hãy chạy sql/07_Benchmarks/Run_Benchmark.ps1 -Setup trước."
    }
}

# Chạy N phiên sqlcmd song song; mỗi phiên nhận SID = 1..N
function Start-Sessions([int]$N, [string]$File, [string[]]$Bien, [string]$Tmp) {
    $procs = for ($i = 1; $i -le $N; $i++) {
        $a = @("-S", $Server, "-E", "-C", "-I", "-b", "-f", "65001", "-i", "`"$File`"", "-o", "`"$(Join-Path $Tmp "w$i.out")`"", "-v", "SID=$i") + $Bien
        Start-Process -FilePath "sqlcmd" -ArgumentList $a -NoNewWindow -PassThru
    }
    $procs | Wait-Process -Timeout 900
}

function New-TempFolder {
    $p = Join-Path $env:TEMP ("fl_demo_" + [guid]::NewGuid().ToString("N"))
    [void](New-Item -ItemType Directory -Path $p)
    return $p
}

$Utf8 = New-Object System.Text.UTF8Encoding $false

# ---------------------------------------------------------------------
# 1. Giờ cao điểm
# ---------------------------------------------------------------------
function Demo-1 {
    $tong = $SoPhien * $SoLuot
    Show-Title "1. GIỜ CAO ĐIỂM: $(Format-So $tong) LƯỢT CHECK-IN" `
        "Nhiều hội viên quẹt thẻ cùng lúc, cửa phải phản hồi ngay và không ghi trùng." `
        "Index đúng cho kiểm tra quyền, CHECKIN partition theo tháng, khóa riêng từng hội viên."
    Confirm-Demo
    $tmp = New-TempFolder
    try {
        # Dùng lại script test tải, chỉ đổi tên database
        foreach ($f in "LT_Setup.sql", "LT_Worker.sql") {
            $sql = [IO.File]::ReadAllText((Join-Path $ThuMucTai $f), [Text.Encoding]::UTF8) -replace "USE FitLifeHub;", "USE $DbDemo;"
            if ($sql -notmatch "USE $DbDemo;") { throw "Không đổi được tên database trong $f." }
            [IO.File]::WriteAllText((Join-Path $tmp $f), $sql, $Utf8)
        }
        Write-Host "  Chuẩn bị $SoPhien hội viên thử (mã HVL...), mỗi người có 1 gói Gym..."
        $kq = & sqlcmd -S $Server -E -C -I -b -f 65001 -h -1 -W -i (Join-Path $tmp "LT_Setup.sql") -v WORKERS=$SoPhien
        if ($LASTEXITCODE -ne 0) { throw "Chuẩn bị dữ liệu lỗi: $($kq -join ' ')" }

        Write-Host "  Mở $SoPhien phiên, mỗi phiên $SoLuot lượt vào/ra, tất cả bắt đầu cùng lúc..."
        $t = (Get-Date).AddSeconds(8).ToString("HHmmss.fff")
        Start-Sessions $SoPhien (Join-Path $tmp "LT_Worker.sql") @("ITER=$SoLuot", "T=$t") $tmp
    }
    finally { Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue }

    $cn = Open-Db $DbDemo
    try {
        $r = (Invoke-Batch $cn @'
SELECT TOP (1)
    (SELECT COUNT(*) FROM tempdb.dbo.FL_LoadLog WHERE Op = 'CheckIn' AND Ok = 1) AS ThanhCong,
    (SELECT COUNT(*) FROM tempdb.dbo.FL_LoadLog WHERE Ok = 0) AS Loi,
    (SELECT COUNT(*) FROM tempdb.dbo.FL_LoadLog WHERE ErrNo = 1205 OR ErrMsg LIKE N'%deadlock%') AS Deadlock,
    (SELECT COUNT(*) FROM dbo.CHECKIN WHERE MaHV LIKE 'HVL%' AND TGRa IS NULL) AS ConMo,
    (SELECT DATEDIFF(MILLISECOND, MIN(StartAt), MAX(StartAt)) / 1000.0 FROM tempdb.dbo.FL_LoadLog) AS Giay,
    AVG(Ms) OVER () AS TrungBinh,
    PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY Ms) OVER () AS P99
FROM tempdb.dbo.FL_LoadLog WHERE Op = 'CheckIn';
DROP TABLE tempdb.dbo.FL_LoadLog;
'@)[0].Rows[0]
    }
    finally { $cn.Dispose() }
    if ($null -eq $r) { throw "Không có lượt check-in nào được ghi nhận." }

    Write-Host ""
    Show-Table @(
        [pscustomobject]@{ "Chỉ số" = "Check-in thành công"; "Kết quả" = "$(Format-So $r.ThanhCong) / $(Format-So $tong)" }
        [pscustomobject]@{ "Chỉ số" = "Tổng thời gian chạy"; "Kết quả" = "{0:N1} giây" -f $r.Giay }
        [pscustomobject]@{ "Chỉ số" = "Trung bình mỗi lượt check-in"; "Kết quả" = "{0:N1} ms" -f $r.TrungBinh }
        [pscustomobject]@{ "Chỉ số" = "99% số lượt nhanh hơn"; "Kết quả" = "{0:N1} ms" -f $r.P99 }
    )
    Show-Check ($r.ThanhCong -eq $tong -and $r.Loi -eq 0) "Đủ $(Format-So $tong) lượt check-in, lỗi = $($r.Loi)"
    Show-Check ($r.Deadlock -eq 0) "Deadlock = $($r.Deadlock)"
    Show-Check ($r.ConMo -eq 0) "Không còn lượt nào quên check-out"
    Show-Check ($r.TrungBinh -lt 50 -and $r.P99 -lt 100) "Đạt mục tiêu: trung bình dưới 50 ms, P99 dưới 100 ms"
}

# ---------------------------------------------------------------------
# 2. 20 hội viên cùng đặt 1 PT
# ---------------------------------------------------------------------
function Demo-2 {
    $n = 20
    Show-Title "2. $n HỘI VIÊN CÙNG ĐẶT 1 PT, CÙNG 1 GIỜ" `
        "Nếu các phiên cùng thấy PT còn trống thì PT bị đặt trùng lịch." `
        "sp_DatLichPT khóa theo từng PT (sp_getapplock) rồi mới kiểm tra và ghi, trong 1 transaction."
    Confirm-Demo
    $cn = Open-Db $DbDemo
    $tmp = New-TempFolder
    try {
        Write-Host "  Chuẩn bị $n hội viên (HV0003 đến HV0022), mỗi người có 1 gói PT..."
        [void](Invoke-Batch $cn @'
SET NOCOUNT ON;
IF OBJECT_ID('tempdb.dbo.FL_DemoDatLich') IS NOT NULL DROP TABLE tempdb.dbo.FL_DemoDatLich;
CREATE TABLE tempdb.dbo.FL_DemoDatLich (
    Sid INT PRIMARY KEY, MaHV CHAR(10), MaDKG CHAR(10), Gio DATETIME2, Ok BIT NULL, MaLoi INT NULL, ThongBao NVARCHAR(400) NULL);

DECLARE @Ngay DATE = DATEADD(DAY, 1, CAST(SYSDATETIME() AS DATE));   -- từ ngày mai, tìm ngày NV0001 trống lúc 09:00
WHILE EXISTS (SELECT 1 FROM dbo.LICHHENPT WHERE MaPT = 'NV0001' AND TrangThai <> N'Hủy'
              AND NgayGioTap >= DATEADD(HOUR, 8, CAST(@Ngay AS DATETIME2)) AND NgayGioTap < DATEADD(HOUR, 10, CAST(@Ngay AS DATETIME2)))
    SET @Ngay = DATEADD(DAY, 1, @Ngay);

DECLARE @i INT = 1, @MaHV CHAR(10), @MaDKG CHAR(10), @MaHD CHAR(10), @ct dbo.TTp_ChiTietHoaDon;
DECLARE @inv TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
DECLARE @pay TABLE (MaHD CHAR(10), TrangThai NVARCHAR(20), TongTien DECIMAL(15,0), SoDiem INT, SoGoi INT, SoStock INT);
INSERT INTO @ct VALUES (NULL, 'GV007', 1);
WHILE @i <= 20
BEGIN
    SELECT @MaHV = 'HV' + RIGHT('0000' + CAST(@i + 2 AS VARCHAR(4)), 4), @MaDKG = NULL;
    SELECT TOP (1) @MaDKG = k.MaDKG FROM dbo.DANGKYGOI k
    WHERE k.MaHV = @MaHV AND k.MaGoi = 'GV007' AND k.TrangThai = N'Đang hoạt động' AND k.SoBuoiConLai > 0
      AND k.NgayBD <= @Ngay AND k.NgayHetHan >= @Ngay;
    IF @MaDKG IS NULL
    BEGIN
        DELETE FROM @inv;
        INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = @MaHV, @MaNV = 'NV0001', @MaCN = 'CN001', @ChiTiet = @ct;
        SELECT @MaHD = MaHD FROM @inv;
        INSERT INTO @pay EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt';
        SELECT @MaDKG = MaDKG FROM dbo.DANGKYGOI WHERE MaHD = @MaHD;
    END;
    INSERT INTO tempdb.dbo.FL_DemoDatLich (Sid, MaHV, MaDKG, Gio)
    VALUES (@i, @MaHV, @MaDKG, DATEADD(HOUR, 9, CAST(@Ngay AS DATETIME2)));
    SET @i += 1;
END;
'@)
        [IO.File]::WriteAllText((Join-Path $tmp "DatLich.sql"), @'
SET NOCOUNT ON;
USE FitLifeHub_Demo;
GO
DECLARE @MaDKG CHAR(10), @Gio DATETIME2, @T VARCHAR(12) = STUFF(STUFF('$(T)', 5, 0, ':'), 3, 0, ':');
SELECT @MaDKG = MaDKG, @Gio = Gio FROM tempdb.dbo.FL_DemoDatLich WHERE Sid = $(SID);
WAITFOR TIME @T;   -- mọi phiên bắt đầu cùng lúc
BEGIN TRY
    EXEC dbo.sp_DatLichPT @MaDKG = @MaDKG, @MaPT = 'NV0001', @MaCN = 'CN001', @NgayGioTap = @Gio;
    UPDATE tempdb.dbo.FL_DemoDatLich SET Ok = 1 WHERE Sid = $(SID);
END TRY
BEGIN CATCH
    UPDATE tempdb.dbo.FL_DemoDatLich SET Ok = 0, MaLoi = ERROR_NUMBER(), ThongBao = ERROR_MESSAGE() WHERE Sid = $(SID);
END CATCH
GO
'@, $Utf8)
        Write-Host "  $n phiên cùng bấm đặt PT NV0001 tại CN001, lúc 09:00..."
        $t = (Get-Date).AddSeconds(4).ToString("HHmmss.fff")
        Start-Sessions $n (Join-Path $tmp "DatLich.sql") @("T=$t") $tmp

        $kq = Invoke-Batch $cn @'
SELECT CASE Ok WHEN 1 THEN N'Đặt được' WHEN 0 THEN N'Bị từ chối' ELSE N'Không phản hồi' END AS [Kết quả],
       COUNT(*) AS [Số hội viên], ISNULL(CAST(MaLoi AS VARCHAR(10)), '') AS [Mã lỗi], ISNULL(ThongBao, N'') AS [Thông báo]
FROM tempdb.dbo.FL_DemoDatLich GROUP BY Ok, MaLoi, ThongBao ORDER BY Ok DESC;

SELECT l.MaLH AS [Mã lịch], d.MaHV AS [Hội viên], l.MaPT AS [PT], CONVERT(VARCHAR(16), l.NgayGioTap, 120) AS [Giờ tập], l.TrangThai AS [Trạng thái]
FROM dbo.LICHHENPT l JOIN dbo.DANGKYGOI d ON d.MaDKG = l.MaDKG
WHERE l.MaPT = 'NV0001' AND l.TrangThai <> N'Hủy' AND l.NgayGioTap = (SELECT MAX(Gio) FROM tempdb.dbo.FL_DemoDatLich);

SELECT SUM(CASE WHEN Ok = 1 THEN 1 ELSE 0 END) AS DatDuoc, SUM(CASE WHEN Ok = 0 AND MaLoi = 53008 THEN 1 ELSE 0 END) AS TrungLich FROM tempdb.dbo.FL_DemoDatLich;
DROP TABLE tempdb.dbo.FL_DemoDatLich;
'@
        Write-Host ""
        Show-Table $kq[0]
        Write-Host "  Lịch thật sự có trong bảng LICHHENPT:"
        Show-Table $kq[1]
        $r = $kq[2].Rows[0]
        Show-Check ($r.DatDuoc -eq 1 -and $kq[1].Rows.Count -eq 1) "Đúng 1 hội viên đặt được, bảng chỉ có 1 lịch"
        Show-Check ($r.TrungLich -eq $n - 1) "$($r.TrungLich) hội viên còn lại nhận thông báo trùng lịch (mã 53008)"
    }
    finally { $cn.Dispose(); Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue }
}

# ---------------------------------------------------------------------
# 3. Báo cáo toàn chuỗi
# ---------------------------------------------------------------------
$SqlDoanhThuCu = @'
SELECT MaCN, SUM(TongTien) AS DoanhThu, COUNT(*) AS SoHoaDon
FROM dbo.HOADON
WHERE TrangThai = N'Đã thanh toán' AND NgayLap >= '2026-11-01' AND NgayLap < '2026-12-01'
GROUP BY MaCN ORDER BY MaCN;
'@
$SqlDoanhThuMoi = "EXEC dbo.sp_BaoCao_DoanhThu @TuNgay = '2026-11-01', @DenNgay = '2026-11-30', @Nhom = 'THANG';"

function Demo-3 {
    Show-Title "3. BÁO CÁO TOÀN CHUỖI THÁNG 11 (12 CHI NHÁNH, 1 TRIỆU LƯỢT CHECK-IN)" `
        "Báo cáo cộng lại từng hóa đơn, từng lượt check-in nên đọc nhiều và ảnh hưởng quầy lễ tân." `
        "Doanh thu dùng indexed view; check-in theo giờ dùng bảng tổng hợp chạy mỗi đêm."
    Confirm-Bench
    $cn = Open-Db $DbBench
    try {
        $co = (Invoke-Batch $cn "SELECT COUNT(DISTINCT Ngay) AS N FROM dbo.TONGHOP_CHECKIN_GIO WHERE Ngay >= '2026-11-01' AND Ngay <= '2026-11-30'")[0].Rows[0].N
        if ($co -ne 30) { throw "$DbBench chưa có đủ tổng hợp check-in tháng 11 ($co/30 ngày). Hãy chạy sql/07_Benchmarks/08_Benchmark_BaoCao.sql trước." }

        $dtCu  = Measure-Sql $cn $SqlDoanhThuCu
        $dtMoi = Measure-Sql $cn $SqlDoanhThuMoi
        $ciCu  = Measure-Sql $cn @'
SELECT CAST(TGVao AS DATE) AS Ngay, MaCN, DATEPART(HOUR, TGVao) AS Gio, COUNT(*) AS SoLuotVao, COUNT(DISTINCT MaHV) AS SoHoiVien
FROM dbo.CHECKIN
WHERE TGVao >= '2026-11-01' AND TGVao < '2026-12-01'
GROUP BY CAST(TGVao AS DATE), MaCN, DATEPART(HOUR, TGVao) ORDER BY Ngay, MaCN, Gio;
'@
        $ciMoi = Measure-Sql $cn "EXEC dbo.sp_BaoCao_CheckInKhungGio @TuNgay = '2026-11-01', @DenNgay = '2026-11-30';"
    }
    finally { $cn.Dispose() }

    Write-Host "  Số trang đọc (logical reads) càng thấp càng tốt:"
    Show-Table @(
        [pscustomobject]@{ "Báo cáo" = "Doanh thu theo chi nhánh"; "Cách cũ (trang)" = $dtCu.Reads; "Cách mới (trang)" = $dtMoi.Reads; "Cũ (ms)" = $dtCu.Ms; "Mới (ms)" = $dtMoi.Ms }
        [pscustomobject]@{ "Báo cáo" = "Check-in theo ngày, giờ"; "Cách cũ (trang)" = $ciCu.Reads; "Cách mới (trang)" = $ciMoi.Reads; "Cũ (ms)" = $ciCu.Ms; "Mới (ms)" = $ciMoi.Ms }
    )
    Write-Host "  5 chi nhánh doanh thu cao nhất tháng 11:"
    Show-Table ($dtMoi.Bang.Rows | Sort-Object DoanhThu -Descending | Select-Object -First 5 `
        @{ n = "Chi nhánh"; e = { "$($_.MaCN) $($_.TenCN)" } }, @{ n = "Doanh thu (đ)"; e = { Format-So $_.DoanhThu } }, @{ n = "Số hóa đơn"; e = { Format-So $_.SoHoaDon } })
    Write-Host "  5 khung giờ lấp đầy cao nhất tháng 11 (lượt vào trong giờ / sức chứa):"
    Show-Table ($ciMoi.Bang.Rows | Sort-Object @{ e = "TyLeLapDay"; Descending = $true }, Ngay, MaCN, Gio | Select-Object -First 5 `
        @{ n = "Chi nhánh"; e = { "$($_.MaCN) $($_.TenCN)" } }, @{ n = "Ngày"; e = { $_.Ngay.ToString("dd/MM/yyyy") } }, @{ n = "Giờ"; e = { "$($_.Gio):00" } },
        @{ n = "Lượt vào"; e = { $_.SoLuotVao } }, @{ n = "Sức chứa"; e = { $_.SucChua } }, @{ n = "Lấp đầy (%)"; e = { $_.TyLeLapDay } })

    # So khớp từng dòng, không chỉ so tổng
    $dongDtCu  = ($dtCu.Bang.Rows  | ForEach-Object { "$($_.MaCN)|$([decimal]$_.DoanhThu)|$($_.SoHoaDon)" }) -join ";"
    $dongDtMoi = ($dtMoi.Bang.Rows | ForEach-Object { "$($_.MaCN)|$([decimal]$_.DoanhThu)|$($_.SoHoaDon)" }) -join ";"
    $dongCiCu  = ($ciCu.Bang.Rows  | ForEach-Object { "$($_.Ngay.ToString('yyyyMMdd'))|$($_.MaCN)|$($_.Gio)|$($_.SoLuotVao)|$($_.SoHoiVien)" }) -join ";"
    $dongCiMoi = ($ciMoi.Bang.Rows | ForEach-Object { "$($_.Ngay.ToString('yyyyMMdd'))|$($_.MaCN)|$($_.Gio)|$($_.SoLuotVao)|$($_.SoHoiVien)" }) -join ";"
    Show-Check ($dongDtCu -eq $dongDtMoi) "Doanh thu 2 cách khớp nhau từng chi nhánh ($($dtMoi.Bang.Rows.Count) dòng)"
    Show-Check ($dongCiCu -eq $dongCiMoi) "Check-in 2 cách khớp nhau từng ngày, giờ, chi nhánh ($(Format-So $ciMoi.Bang.Rows.Count) dòng)"
    Show-Check ($dtMoi.Reads -lt $dtCu.Reads -and $ciMoi.Reads -lt $ciCu.Reads) "Cách mới đọc ít trang hơn ở cả 2 báo cáo"
}

# ---------------------------------------------------------------------
# 4. Xét hạng ngay khi thanh toán
# ---------------------------------------------------------------------
function Demo-4 {
    Show-Title "4. XÉT HẠNG HỘI VIÊN NGAY KHI THANH TOÁN" `
        "Hạng phải đổi ngay khi đủ chi tiêu, không chờ đến cuối kỳ." `
        "sp_ThanhToanHoaDon cộng chi tiêu, cộng điểm, xét hạng, mở gói trong cùng 1 transaction."
    Confirm-Demo
    $cn = Open-Db $DbDemo
    try {
        $kq = Invoke-Batch $cn @'
SET NOCOUNT ON;
SELECT HangTV AS [Hạng], FORMAT(MinChiTieu, 'N0', 'vi-VN') AS [Chi tiêu từ (đ)] FROM dbo.HangTV_Threshold ORDER BY MinChiTieu;

DECLARE @kq TABLE (Buoc INT, ThoiDiem NVARCHAR(40), HangTV VARCHAR(10), ChiTieuNam DECIMAL(15,0), Diem INT, SoGoi INT);
DECLARE @ct dbo.TTp_ChiTietHoaDon, @MaHD CHAR(10);
DECLARE @inv TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
DECLARE @pay TABLE (MaHD CHAR(10), TrangThai NVARCHAR(20), TongTien DECIMAL(15,0), SoDiem INT, SoGoi INT, SoStock INT);
INSERT INTO @ct VALUES (NULL, 'GV010', 1);

BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO @kq SELECT 1, N'Trước khi mua', HangTV, ChiTieuNam, DiemLoyalty, (SELECT COUNT(*) FROM dbo.DANGKYGOI WHERE MaHV = 'HV0030') FROM dbo.HOIVIEN WHERE MaHV = 'HV0030';
    INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = 'HV0030', @MaNV = 'NV0001', @MaCN = 'CN001', @ChiTiet = @ct;
    SELECT @MaHD = MaHD FROM @inv;
    INSERT INTO @kq SELECT 2, N'Đã lập hóa đơn, chưa trả tiền', HangTV, ChiTieuNam, DiemLoyalty, (SELECT COUNT(*) FROM dbo.DANGKYGOI WHERE MaHV = 'HV0030') FROM dbo.HOIVIEN WHERE MaHV = 'HV0030';
    INSERT INTO @pay EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt';
    INSERT INTO @kq SELECT 3, N'Vừa thanh toán xong', HangTV, ChiTieuNam, DiemLoyalty, (SELECT COUNT(*) FROM dbo.DANGKYGOI WHERE MaHV = 'HV0030') FROM dbo.HOIVIEN WHERE MaHV = 'HV0030';
    ROLLBACK TRANSACTION;   -- biến bảng @kq không bị rollback; dữ liệu trở lại như cũ để chạy lại được
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

SELECT ThoiDiem AS [Thời điểm], HangTV AS [Hạng], FORMAT(ChiTieuNam, 'N0', 'vi-VN') AS [Chi tiêu năm (đ)], FORMAT(Diem, 'N0', 'vi-VN') AS [Điểm], SoGoi AS [Số gói] FROM @kq ORDER BY Buoc;
SELECT FORMAT(TongTien, 'N0', 'vi-VN') AS Tien FROM @inv;
'@
    }
    finally { $cn.Dispose() }
    Write-Host "  Ngưỡng hạng:"
    Show-Table $kq[0]
    Write-Host "  Hội viên HV0030 mua gói PT 1-1 Cao cấp (GV010), hóa đơn $($kq[2].Rows[0].Tien) đ:"
    Show-Table $kq[1]
    $b = $kq[1].Rows
    Show-Check ($b[1]."Hạng" -eq $b[0]."Hạng" -and $b[1]."Số gói" -eq $b[0]."Số gói") "Chưa trả tiền thì hạng và gói chưa đổi"
    Show-Check ($b[0]."Hạng" -eq "Silver" -and $b[2]."Hạng" -eq "Gold") "Trả tiền xong, hạng đổi ngay từ Silver lên Gold"
    Show-Check ($b[2]."Số gói" -eq $b[0]."Số gói" + 1) "Gói dịch vụ được mở cùng lúc"
    Write-Host "  (Dữ liệu được hoàn lại sau khi xem, nên chạy lại bao nhiêu lần cũng được.)" -ForegroundColor DarkGray
}

# ---------------------------------------------------------------------
# 5. PT chuyển chi nhánh giữa tháng
# ---------------------------------------------------------------------
function Demo-5 {
    Show-Title "5. PT CHUYỂN CHI NHÁNH GIỮA THÁNG" `
        "Nếu tính hoa hồng theo chi nhánh hiện tại, các buổi dạy trước khi chuyển bị ghi sai chi nhánh." `
        "CONGTAC lưu lịch sử theo ngày; fn_LayChiNhanhTheoThoiDiem tra chi nhánh đúng vào ngày dạy."
    Confirm-Demo
    $cn = Open-Db $DbDemo
    try {
        $kq = Invoke-Batch $cn @'
SET NOCOUNT ON;
-- PT NV0013 dạy 5 buổi trong tháng trước; ngày 16 chuyển từ CN001 sang CN002
DECLARE @Dau DATE = DATEADD(DAY, 1, EOMONTH(SYSDATETIME(), -2));
DECLARE @NgayChuyen DATE = DATEADD(DAY, 15, @Dau), @Gio DATETIME2, @i INT = 1, @MaCN CHAR(5), @MaDKG CHAR(10), @MaHD CHAR(10), @MaLH CHAR(10);
DECLARE @LoiMa INT, @LoiTin NVARCHAR(400);
DECLARE @ct dbo.TTp_ChiTietHoaDon;
DECLARE @inv TABLE (MaHD CHAR(10), TongTien DECIMAL(15,0), SoDong INT);
DECLARE @pay TABLE (MaHD CHAR(10), TrangThai NVARCHAR(20), TongTien DECIMAL(15,0), SoDiem INT, SoGoi INT, SoStock INT);
DECLARE @buoi TABLE (Stt INT, Ngay INT, MaCN CHAR(5));
DECLARE @congtac TABLE (MaCN CHAR(5), NgayBD DATE, NgayKT DATE, Loai NVARCHAR(20));
DECLARE @hh TABLE (Ngay DATE, MaCN_Day CHAR(5), MaCN_HienTai CHAR(5), MaCN_Dung CHAR(5), HoaHong DECIMAL(15,0));
INSERT INTO @ct VALUES (NULL, 'GV008', 1);
INSERT INTO @buoi VALUES (1, 5, 'CN001'), (2, 12, 'CN001'), (3, 18, 'CN002'), (4, 23, 'CN002'), (5, 27, 'CN002');

BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO @inv EXEC dbo.sp_LapHoaDon @MaHV = 'HV0031', @MaNV = 'NV0013', @MaCN = 'CN001', @ChiTiet = @ct;
    SELECT @MaHD = MaHD FROM @inv;
    INSERT INTO @pay EXEC dbo.sp_ThanhToanHoaDon @MaHD = @MaHD, @HinhThucTT = N'Tiền mặt';
    SELECT @MaDKG = MaDKG FROM dbo.DANGKYGOI WHERE MaHD = @MaHD;
    -- Giả lập hội viên đã mua gói từ đầu tháng trước, để 5 buổi dạy đều đã diễn ra (RB30)
    UPDATE dbo.DANGKYGOI SET NgayBD = @Dau, NgayHetHan = DATEADD(DAY, DATEDIFF(DAY, NgayBD, NgayHetHan), @Dau) WHERE MaDKG = @MaDKG;

    EXEC dbo.sp_DieuChuyenNV @MaNV = 'NV0013', @MaCN_Moi = 'CN002', @NgayBD = @NgayChuyen;

    WHILE @i <= 5
    BEGIN
        SELECT @Gio = DATEADD(HOUR, 9, DATEADD(DAY, Ngay - 1, CAST(@Dau AS DATETIME2))), @MaCN = MaCN FROM @buoi WHERE Stt = @i;
        EXEC dbo.sp_DatLichPT @MaDKG = @MaDKG, @MaPT = 'NV0013', @MaCN = @MaCN, @NgayGioTap = @Gio;
        SELECT @MaLH = MaLH FROM dbo.LICHHENPT WHERE MaDKG = @MaDKG AND NgayGioTap = @Gio;
        EXEC dbo.sp_XacNhanHoanTap @MaLH = @MaLH, @DiemDanhGia = 5;
        SET @i += 1;
    END;

    INSERT INTO @congtac SELECT MaCN, NgayBD, NgayKT, LoaiPhanCong FROM dbo.CONGTAC WHERE MaNV = 'NV0013';
    INSERT INTO @hh
    SELECT CAST(lh.NgayGioTap AS DATE), lh.MaCN, nay.MaCN, dung.MaCN, dk.GiaBan * hl.TyLeHoaHong / 100.0 / gp.SoBuoiPT
    FROM dbo.LICHHENPT lh
    JOIN dbo.HLV hl       ON hl.MaNV = lh.MaPT
    JOIN dbo.DANGKYGOI dk ON dk.MaDKG = lh.MaDKG
    JOIN dbo.GOIPT gp     ON gp.MaGoi = dk.MaGoi
    LEFT JOIN dbo.CONGTAC nay ON nay.MaNV = lh.MaPT AND nay.LoaiPhanCong = N'Chính' AND nay.NgayKT IS NULL
    OUTER APPLY dbo.fn_LayChiNhanhTheoThoiDiem(lh.MaPT, CAST(lh.NgayGioTap AS DATE)) dung
    WHERE lh.MaDKG = @MaDKG AND lh.TrangThai = N'Đã hoàn thành';

    -- Sau ngày chuyển, đặt NV0013 ở chi nhánh cũ phải bị từ chối
    SET @Gio = DATEADD(HOUR, 9, DATEADD(DAY, 19, CAST(@Dau AS DATETIME2)));
    BEGIN TRY
        EXEC dbo.sp_DatLichPT @MaDKG = @MaDKG, @MaPT = 'NV0013', @MaCN = 'CN001', @NgayGioTap = @Gio;
    END TRY
    BEGIN CATCH
        SELECT @LoiMa = ERROR_NUMBER(), @LoiTin = ERROR_MESSAGE();
    END CATCH;
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

SELECT MaCN AS [Chi nhánh], CONVERT(VARCHAR(10), NgayBD, 103) AS [Từ ngày], ISNULL(CONVERT(VARCHAR(10), NgayKT, 103), N'nay') AS [Đến ngày], Loai AS [Loại] FROM @congtac ORDER BY NgayBD;
SELECT CONVERT(VARCHAR(10), Ngay, 103) AS [Ngày dạy], MaCN_Day AS [Dạy tại], FORMAT(HoaHong, 'N0', 'vi-VN') AS [Hoa hồng (đ)],
       MaCN_HienTai AS [Tính theo CN hiện tại], MaCN_Dung AS [Tính theo ngày dạy] FROM @hh ORDER BY Ngay;
SELECT c.MaCN AS [Chi nhánh],
       FORMAT((SELECT ISNULL(SUM(HoaHong), 0) FROM @hh WHERE MaCN_HienTai = c.MaCN), 'N0', 'vi-VN') AS [Cách sai (đ)],
       FORMAT((SELECT ISNULL(SUM(HoaHong), 0) FROM @hh WHERE MaCN_Dung = c.MaCN), 'N0', 'vi-VN') AS [Cách đúng (đ)]
FROM (VALUES ('CN001'), ('CN002')) c (MaCN);
SELECT (SELECT COUNT(*) FROM @hh) AS SoBuoi, (SELECT COUNT(*) FROM @hh WHERE MaCN_Dung = MaCN_Day) AS Dung,
       (SELECT COUNT(*) FROM @hh WHERE MaCN_HienTai <> MaCN_Day) AS Sai, ISNULL(@LoiMa, 0) AS LoiMa, ISNULL(@LoiTin, N'') AS LoiTin;
'@
    }
    finally { $cn.Dispose() }
    # Các thủ tục cũng trả bảng kết quả, nên lấy 4 bảng cuối
    $kq = $kq[($kq.Count - 4)..($kq.Count - 1)]
    Write-Host "  Lịch sử công tác của PT NV0013:"
    Show-Table $kq[0]
    Write-Host "  5 buổi dạy (giả lập trong tháng trước) và chi nhánh được tính hoa hồng:"
    Show-Table $kq[1]
    Write-Host "  Tổng hoa hồng theo chi nhánh:"
    Show-Table $kq[2]
    $r = $kq[3].Rows[0]
    Show-Check ($r.SoBuoi -eq 5 -and $r.Dung -eq 5) "Tra theo ngày dạy: đúng chi nhánh $($r.Dung)/$($r.SoBuoi) buổi"
    Show-Check ($r.Sai -eq 2) "Tra theo chi nhánh hiện tại: sai $($r.Sai) buổi dạy trước ngày chuyển"
    Show-Check ($r.LoiMa -eq 53012) "Sau ngày chuyển, đặt PT ở chi nhánh cũ bị từ chối ($($r.LoiMa): $($r.LoiTin))"
    Write-Host "  (Dữ liệu được hoàn lại sau khi xem, nên chạy lại bao nhiêu lần cũng được.)" -ForegroundColor DarkGray
}

# ---------------------------------------------------------------------
# 6. So sánh index, partition
# ---------------------------------------------------------------------
# Tắt index trong transaction rồi ROLLBACK: index trở lại ngay, kể cả khi mất kết nối giữa chừng
function Measure-NoIndex($Cn, [string]$TatIndex, [string]$Sql) {
    [void](Invoke-Batch $Cn "SET LOCK_TIMEOUT 10000; BEGIN TRANSACTION; $TatIndex")
    try { return Measure-Sql $Cn $Sql }
    finally { [void](Invoke-Batch $Cn "IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;") }
}

function Demo-6 {
    Show-Title "6. SO SÁNH TRƯỚC VÀ SAU KHI TỐI ƯU" `
        "Dữ liệu lớn: 1 triệu check-in, 120 nghìn hóa đơn, 100 nghìn hội viên." `
        "Index đúng câu truy vấn, partition CHECKIN theo tháng, indexed view cho doanh thu."
    Confirm-Bench
    $cn = Open-Db $DbBench
    try {
        $sdt = "SELECT MaHV, HoTen, HangTV, TrangThai FROM dbo.HOIVIEN WHERE SoDT = '0930010257';"
        $quyen = "SELECT HasRight, MaDKG, MaGoi, LyDo FROM dbo.fn_KiemTraQuyenCheckIn('HB00010257', 'CN001', '2026-12-18T08:00:00');"
        $thang = "SELECT COUNT(*) AS SoLuot, AVG(DATEDIFF(MINUTE, TGVao, TGRa)) AS PhutTapTB FROM dbo.{0} WHERE TGVao >= '2026-11-01' AND TGVao < '2026-12-01';"
        $do = @(
            @{ Ten = "Tìm hội viên theo số điện thoại"; KyThuat = "Index"
               Sau = Measure-Sql $cn $sdt
               Truoc = Measure-NoIndex $cn "ALTER INDEX UK_HOIVIEN_SoDT ON dbo.HOIVIEN DISABLE;" $sdt }
            @{ Ten = "Kiểm tra quyền check-in"; KyThuat = "Index"
               Sau = Measure-Sql $cn $quyen
               Truoc = Measure-NoIndex $cn "ALTER INDEX IX_DANGKYGOI_HV ON dbo.DANGKYGOI DISABLE; ALTER INDEX IX_DANGKYGOI_Goi ON dbo.DANGKYGOI DISABLE; ALTER INDEX IX_DANGKYGOI_TrangThai ON dbo.DANGKYGOI DISABLE;" $quyen }
            @{ Ten = "Thống kê check-in 1 tháng"; KyThuat = "Partition"
               Sau = Measure-Sql $cn ($thang -f "CHECKIN")
               Truoc = Measure-Sql $cn ($thang -f "CHECKIN_KhongPartition") }
            @{ Ten = "Doanh thu tháng, 12 chi nhánh"; KyThuat = "Indexed view"
               Sau = Measure-Sql $cn $SqlDoanhThuMoi
               Truoc = Measure-Sql $cn $SqlDoanhThuCu }
        )
        $tat = (Invoke-Batch $cn "SELECT COUNT(*) AS N FROM sys.indexes WHERE is_disabled = 1")[0].Rows[0].N
    }
    finally { $cn.Dispose() }

    Write-Host "  Số trang đọc (logical reads) càng thấp càng tốt:"
    Show-Table ($do | ForEach-Object {
            [pscustomobject]@{
                "Câu truy vấn" = $_.Ten; "Kỹ thuật" = $_.KyThuat
                "Trước (trang)" = $_.Truoc.Reads; "Sau (trang)" = $_.Sau.Reads
                "Giảm" = "{0:N1} lần" -f ($_.Truoc.Reads / [math]::Max($_.Sau.Reads, 1))
                "Trước (ms)" = $_.Truoc.Ms; "Sau (ms)" = $_.Sau.Ms
            } })
    Show-Check (@($do | Where-Object { $_.Sau.Reads -ge $_.Truoc.Reads -or $_.Sau.Reads -eq 0 }).Count -eq 0) "Cả 4 câu đều đọc ít trang hơn"
    Show-Check ($tat -eq 0) "Index đã trở lại đầy đủ (số index đang tắt: $tat)"
}

# ---------------------------------------------------------------------
# Menu
# ---------------------------------------------------------------------
function Invoke-Muc([string]$Muc) {
    try {
        switch ($Muc) {
            "0" { Reset-Demo }
            "1" { Demo-1 }
            "2" { Demo-2 }
            "3" { Demo-3 }
            "4" { Demo-4 }
            "5" { Demo-5 }
            "6" { Demo-6 }
            default { Write-Host "  Không có mục '$Muc'. Chọn 0 đến 6, hoặc Q để thoát." -ForegroundColor Yellow; $script:CoLoi = $true }
        }
    }
    catch {
        Write-Host "  LỖI: $($_.Exception.GetBaseException().Message)" -ForegroundColor Red
        $script:CoLoi = $true
    }
}

if ($Chon) {
    foreach ($m in $Chon -split "[,\s]+" | Where-Object { $_ }) { Invoke-Muc $m }
    if ($script:CoLoi) { exit 1 }
    exit 0
}

while ($true) {
    Write-Host ""
    Write-Host "  ===== FITLIFE HUB: DEMO 5 VẤN ĐỀ =====" -ForegroundColor Cyan
    Write-Host "  1  Giờ cao điểm: $(Format-So ($SoPhien * $SoLuot)) lượt check-in"
    Write-Host "  2  20 hội viên cùng đặt 1 PT, cùng 1 giờ"
    Write-Host "  3  Báo cáo toàn chuỗi: cách cũ và cách mới"
    Write-Host "  4  Thanh toán xong đổi hạng ngay"
    Write-Host "  5  PT chuyển chi nhánh giữa tháng, hoa hồng vẫn đúng"
    Write-Host "  6  So sánh trước và sau khi tối ưu"
    Write-Host "  0  Tạo lại database demo sạch"
    Write-Host "  Q  Thoát"
    $m = (Read-Host "  Chọn").Trim()
    if ($m -eq "q") { break }
    if ($m) { Invoke-Muc $m }
}
