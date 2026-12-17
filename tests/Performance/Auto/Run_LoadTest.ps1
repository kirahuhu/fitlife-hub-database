# =====================================================================
# File: tests/Performance/Auto/Run_LoadTest.ps1
# Mục tiêu: Load test check-in giờ cao điểm (TC-LOAD-01)
#   $Workers phiên sqlcmd song song, mỗi phiên lặp $Iter lượt (check-in + check-out)
#   Mặc định 100 x 100 = 10.000 lượt check-in.
#   Target: Avg < 50ms, P99 < 100ms, 0 deadlock, không còn lượt mở.
#
# Cách chạy (PowerShell, từ thư mục gốc repo):
#   powershell -ExecutionPolicy Bypass -File tests/Performance/Auto/Run_LoadTest.ps1
#   powershell -ExecutionPolicy Bypass -File tests/Performance/Auto/Run_LoadTest.ps1 -Server ".\SQLEXPRESS" -Workers 50 -Iter 200 -Cleanup
#
# CẢNH BÁO: GHI DỮ LIỆU THẬT (100 HV test HVL%, HĐ, gói, 10.000 dòng CHECKIN).
#           Thêm -Cleanup để xóa sau khi chạy, hoặc restore backup.
# =====================================================================
param(
    [string]$Server = "localhost",
    [int]$Workers = 100,
    [int]$Iter = 100,
    [switch]$Cleanup,
    [string]$LogFile = ""
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$tmp = Join-Path $env:TEMP ("fl_load_" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tmp | Out-Null
$base = @("-S", $Server, "-E", "-C", "-I", "-b", "-f", "65001", "-h", "-1", "-W")
$report = New-Object System.Collections.Generic.List[string]
function Write-Line([string]$s) { Write-Host $s; $report.Add($s) }

Write-Line "===== Load test check-in: $Workers worker x $Iter lượt = $($Workers * $Iter) check-in ====="
$setup = & sqlcmd @base -i (Join-Path $here "LT_Setup.sql") -v WORKERS=$Workers 2>&1
if ($LASTEXITCODE -ne 0) { $setup | ForEach-Object { Write-Host $_ }; throw "Setup lỗi" }
$setup | Where-Object { $_ -like "SETUP|*" } | ForEach-Object { Write-Line "  $_" }

$t = (Get-Date).AddSeconds(8).ToString("HHmmss.fff")   # đủ thời gian mở $Workers kết nối
$sw = [System.Diagnostics.Stopwatch]::StartNew()
$procs = for ($i = 1; $i -le $Workers; $i++) {
    $sargs = $base + @("-i", (Join-Path $here "LT_Worker.sql"), "-v", "SID=$i", "ITER=$Iter", "T=$t", "-o", (Join-Path $tmp "w$i.out"))
    Start-Process -FilePath "sqlcmd" -ArgumentList $sargs -NoNewWindow -PassThru
}
$procs | Wait-Process -Timeout 1800
$sw.Stop()
Write-Line ("  Các worker xong sau {0:N1} s (gồm 8 s chờ đồng bộ)" -f $sw.Elapsed.TotalSeconds)

$rep = & sqlcmd @("-S", $Server, "-E", "-C", "-I", "-b", "-f", "65001", "-W", "-s", " | ") -i (Join-Path $here "LT_Report.sql") 2>&1
$rep | ForEach-Object { Write-Line "  $_" }
$fail = @($rep | Where-Object { $_ -like "CHECK|FAIL*" }).Count

if ($Cleanup) { & sqlcmd @base -i (Join-Path $here "LT_Cleanup.sql") | ForEach-Object { Write-Line "  $_" } }
Write-Line ($(if ($fail -eq 0) { "FINAL PASS: load test đạt mục tiêu." } else { "FINAL FAIL: $fail tiêu chí không đạt (xem CHECK|FAIL)." }))
if ($LogFile) { $report | Set-Content -Path $LogFile -Encoding UTF8 }
Remove-Item -Recurse -Force $tmp
if ($fail -ne 0) { exit 1 }
