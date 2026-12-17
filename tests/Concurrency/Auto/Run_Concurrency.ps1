# =====================================================================
# File: tests/Concurrency/Auto/Run_Concurrency.ps1
# Mục tiêu: Chạy tự động 4 test concurrency bằng N session sqlcmd song song
#           (burst: mọi session chờ WAITFOR TIME rồi gọi SP cùng một lúc).
#   CC01  PT overbooking   : N session đặt cùng PT, cùng khung giờ -> đúng 1 lịch
#   CC02  Payment double   : N session thanh toán cùng 1 HĐ -> trừ kho/kích hoạt/cộng điểm đúng 1 lần
#   CC03  Stock race       : tồn = 5, N HĐ khác nhau mỗi HĐ cần 5 -> đúng 1 HĐ thành công, tồn = 0
#   CC04  Check-in trùng   : N session check-in cùng HV -> đúng 1 lượt đang mở
#
# Cách chạy (PowerShell, từ thư mục gốc repo):
#   powershell -ExecutionPolicy Bypass -File tests/Concurrency/Auto/Run_Concurrency.ps1
#   powershell -ExecutionPolicy Bypass -File tests/Concurrency/Auto/Run_Concurrency.ps1 -Server ".\SQLEXPRESS" -N 10 -Cases CC01,CC04
#
# CẢNH BÁO: GHI DỮ LIỆU THẬT vào FitLifeHub. Chỉ chạy trên DB dev; backup trước
#           và restore sau nếu cần trả DB về trạng thái sạch.
# =====================================================================
param(
    [string]$Server = "localhost",
    [int]$N = 10,
    [string[]]$Cases = @("CC01", "CC02", "CC03", "CC04"),
    [string]$LogFile = ""
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8   # sqlcmd -f 65001 xuất UTF-8
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$tmp = Join-Path $env:TEMP ("fl_conc_" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tmp | Out-Null
$sqlcmdBase = @("-S", $Server, "-E", "-C", "-I", "-b", "-f", "65001", "-h", "-1", "-W")
$report = New-Object System.Collections.Generic.List[string]
$allPass = $true

function Write-Line([string]$s) { Write-Host $s; $report.Add($s) }

foreach ($case in $Cases) {
    $n = if ($case -eq "CC03") { [Math]::Min($N, 30) } else { $N }
    Write-Line ""
    Write-Line "===== $case  ($n session) ====="

    $setup = & sqlcmd @sqlcmdBase -i (Join-Path $here "CC_Setup.sql") -v CASE=$case N=$n 2>&1
    if ($LASTEXITCODE -ne 0) { Write-Line "SETUP LỖI:"; $setup | ForEach-Object { Write-Line "  $_" }; $allPass = $false; continue }
    $setup | Where-Object { $_ -like "CTX|*" } | ForEach-Object { Write-Line "  $_" }

    # Mọi session bắt đầu cùng lúc sau 4 giây (đủ để mở kết nối)
    $t = (Get-Date).AddSeconds(4).ToString("HHmmss.fff")
    $procs = @()
    for ($i = 1; $i -le $n; $i++) {
        $out = Join-Path $tmp "$case-$i.out"
        $sargs = $sqlcmdBase + @("-i", (Join-Path $here "CC_Session.sql"), "-v", "CASE=$case", "SID=$i", "T=$t", "N=$n", "-o", $out)
        $procs += Start-Process -FilePath "sqlcmd" -ArgumentList $sargs -NoNewWindow -PassThru
    }
    $procs | Wait-Process -Timeout 120

    $results = for ($i = 1; $i -le $n; $i++) {
        Get-Content (Join-Path $tmp "$case-$i.out") -Encoding UTF8 | Where-Object { $_ -like "RESULT|*" }
    }
    $ok = @($results | Where-Object { $_ -like "RESULT|*|OK|*" }).Count
    $results | ForEach-Object { Write-Line "  $_" }
    $errGroups = $results | Where-Object { $_ -like "RESULT|*|ERR|*" } | ForEach-Object { ($_ -split "\|")[3] } | Group-Object
    Write-Line ("  Tổng: OK = $ok, lỗi = " + (($errGroups | ForEach-Object { "$($_.Name) x$($_.Count)" }) -join ", "))

    if ($case -in @("CC01", "CC03", "CC04")) {
        $flag = if ($ok -eq 1) { "PASS" } else { "FAIL" }
        if ($ok -ne 1) { $allPass = $false }
        Write-Line "  CHECK|$flag|Số session thành công = $ok (kỳ vọng 1)"
    }

    $verify = & sqlcmd @sqlcmdBase -i (Join-Path $here "CC_Verify.sql") -v CASE=$case N=$n 2>&1
    $verify | Where-Object { $_ -like "CHECK|*" } | ForEach-Object {
        Write-Line "  $_"
        if ($_ -like "CHECK|FAIL*") { $allPass = $false }
    }
}

Write-Line ""
Write-Line ($(if ($allPass) { "FINAL PASS: tất cả case concurrency đạt." } else { "FINAL FAIL: có case concurrency không đạt (xem CHECK|FAIL ở trên)." }))
if ($LogFile) { $report | Set-Content -Path $LogFile -Encoding UTF8 }
Remove-Item -Recurse -Force $tmp
if (-not $allPass) { exit 1 }
