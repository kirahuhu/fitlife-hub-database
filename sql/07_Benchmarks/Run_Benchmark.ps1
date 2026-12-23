<#
=====================================================================
 File: Run_Benchmark.ps1
 Mục tiêu: Chạy benchmark FitLifeHub tự động và lưu bằng chứng:
   - results/Benchmark_Results/Benchmark_Results.csv   (số đo từng truy vấn / biến thể)
   - results/Benchmark_Results/Benchmark_Summary.md    (bảng so sánh có/không)
   - results/Benchmark_Results/Benchmark_Run_<thời điểm>.txt (log chi tiết)
   - results/Execution_Plans/<BM-xx>_<BIEN_THE>.sqlplan (Actual Execution Plan, mở bằng SSMS)

 Cách đo mỗi batch [BM-xx][BIEN_THE] trong 04/05/06:
   1 lần LẠNH  : CHECKPOINT + DBCC DROPCLEANBUFFERS rồi chạy -> physical/read-ahead reads, elapsed lạnh
   N lần ẤM    : chạy lại N lần (mặc định 5) -> lấy trung vị CPU / elapsed (STATISTICS TIME)
                 + thời gian phía client (Stopwatch) + wait lớn nhất của phiên
   1 lần PLAN  : SET STATISTICS XML ON -> lưu .sqlplan, đọc toán tử truy cập, số partition đã đọc

 Chạy (từ thư mục sql/07_Benchmarks):
   powershell -ExecutionPolicy Bypass -File Run_Benchmark.ps1 -Setup        # tạo DB + sinh dữ liệu + đo
   powershell -ExecutionPolicy Bypass -File Run_Benchmark.ps1               # chỉ đo (DB benchmark đã có)
   powershell -ExecutionPolicy Bypass -File Run_Benchmark.ps1 -Maintenance  # đo thêm 07 (bảo trì partition, PHÁ dữ liệu tháng 1)
   powershell -ExecutionPolicy Bypass -File Run_Benchmark.ps1 -Setup -Maintenance -DropAfter   # trọn bộ
 Yêu cầu: sqlcmd, Windows Auth, quyền sysadmin (DBCC DROPCLEANBUFFERS). Không đụng DB chính.
=====================================================================
#>
param(
    [string]$Server = 'localhost',
    [string]$Database = 'FitLifeHub_Benchmark',
    [int]$Repeat = 5,
    [switch]$Setup,
    [switch]$Maintenance,
    [switch]$DropAfter,
    [string[]]$Files = @('04_Benchmark_Index.sql', '05_Benchmark_Partition.sql', '06_Recheck_Anomaly.sql')
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

$here    = $PSScriptRoot
$root    = (Resolve-Path (Join-Path $here '..\..')).Path
$outDir  = Join-Path $root 'results\Benchmark_Results'
$planDir = Join-Path $root 'results\Execution_Plans'
New-Item -ItemType Directory -Force -Path $outDir, $planDir | Out-Null
$stamp   = Get-Date -Format 'yyyyMMdd_HHmm'
$logFile = Join-Path $outDir "Benchmark_Run_$stamp.txt"
$utf8NoBom = New-Object Text.UTF8Encoding $false

function Write-Log([string]$s) {
    Write-Host $s
    [IO.File]::AppendAllText($logFile, $s + "`r`n", $utf8NoBom)
}

function Invoke-SqlcmdFile([string]$file) {
    Write-Log "--- sqlcmd $file"
    $out = & sqlcmd -S $Server -E -C -I -b -f 65001 -W -s '|' -i (Join-Path $here $file) 2>&1
    $code = $LASTEXITCODE
    Write-Log (($out | Out-String).TrimEnd())
    if ($code -ne 0) { throw "Lỗi khi chạy $file (exit $code)" }
}

# ---------------------------------------------------------------------
# 0. Thông tin môi trường
# ---------------------------------------------------------------------
Write-Log "=== FitLifeHub Benchmark - $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ==="
Write-Log "Server=$Server  Database=$Database  Repeat=$Repeat"

if ($Setup) {
    foreach ($f in '01_Create_BenchDB.sql', '02_Generate_BenchData.sql', '03_Validate_BenchData.sql') {
        Invoke-SqlcmdFile $f
    }
}

$cs = "Server=$Server;Database=$Database;Integrated Security=SSPI;TrustServerCertificate=True;Application Name=FitLifeBenchmark"
$conn = New-Object System.Data.SqlClient.SqlConnection $cs
$script:msgs = New-Object 'System.Collections.Generic.List[string]'
$conn.add_InfoMessage({ param($s, $e) foreach ($er in $e.Errors) { $script:msgs.Add($er.Message) } })
$conn.Open()

function Invoke-NonQuery([string]$sql) {
    $cmd = $conn.CreateCommand(); $cmd.CommandTimeout = 0; $cmd.CommandText = $sql
    [void]$cmd.ExecuteNonQuery()
}

function Get-Table([string]$sql) {
    $cmd = $conn.CreateCommand(); $cmd.CommandTimeout = 0; $cmd.CommandText = $sql
    $da = New-Object System.Data.SqlClient.SqlDataAdapter $cmd
    $dt = New-Object System.Data.DataTable
    [void]$da.Fill($dt)
    return , $dt
}

function Get-WaitSnapshot {
    $h = @{}
    $dt = Get-Table 'SELECT wait_type, wait_time_ms FROM sys.dm_exec_session_wait_stats WHERE session_id = @@SPID;'
    foreach ($r in $dt.Rows) { $h[[string]$r.wait_type] = [long]$r.wait_time_ms }
    return $h
}

# Chạy 1 batch đo, trả về số đo phân tích từ STATISTICS IO/TIME
function Invoke-Measured([string]$sql) {
    $script:msgs.Clear()
    $cmd = $conn.CreateCommand(); $cmd.CommandTimeout = 0; $cmd.CommandText = $sql
    $rows = 0; $plans = New-Object 'System.Collections.Generic.List[string]'
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $rd = $cmd.ExecuteReader()
    do {
        $isPlan = ($rd.FieldCount -eq 1) -and ($rd.GetName(0) -like '*Showplan*')
        while ($rd.Read()) {
            if ($isPlan) { $plans.Add([string]$rd.GetValue(0)) } else { $rows++ }
        }
    } while ($rd.NextResult())
    $rd.Close()
    $sw.Stop()

    $cpu = 0; $ela = 0; $lr = 0; $pr = 0; $ra = 0; $scan = 0
    foreach ($m in $script:msgs) {
        if ($m -match 'Execution Times') {
            if ($m -match 'CPU time = (\d+) ms,\s+elapsed time = (\d+) ms') { $cpu += [int]$Matches[1]; $ela += [int]$Matches[2] }
        } elseif ($m -match '^Table ') {
            if ($m -match 'Scan count (\d+)')       { $scan += [long]$Matches[1] }
            if ($m -match 'logical reads (\d+)')    { $lr   += [long]$Matches[1] }
            if ($m -match 'physical reads (\d+)')   { $pr   += [long]$Matches[1] }
            if ($m -match 'read-ahead reads (\d+)') { $ra   += [long]$Matches[1] }
        }
    }
    [pscustomobject]@{
        Rows = $rows; Cpu = $cpu; Elapsed = $ela; Logical = $lr; Physical = $pr; ReadAhead = $ra
        ScanCount = $scan; ClientMs = [math]::Round($sw.Elapsed.TotalMilliseconds, 2)
        Plans = $plans; Messages = @($script:msgs)
    }
}

# Đọc Actual plan: toán tử truy cập bảng, số partition đã đọc, số dòng đã đọc
function Get-PlanInfo([string]$xmlText) {
    $x = New-Object Xml.XmlDocument
    $x.LoadXml($xmlText)
    $ns = New-Object Xml.XmlNamespaceManager $x.NameTable
    $ns.AddNamespace('p', 'http://schemas.microsoft.com/sqlserver/2004/07/showplan')
    $ops = New-Object 'System.Collections.Generic.List[string]'
    $parts = New-Object 'System.Collections.Generic.List[string]'
    $rowsRead = 0L
    $parallel = $false
    foreach ($r in $x.SelectNodes('//p:RelOp', $ns)) {
        $obj = $r.SelectSingleNode('./*/p:Object', $ns)
        if ($null -eq $obj) { continue }
        $phys = $r.GetAttribute('PhysicalOp')
        if ($phys -notmatch 'Seek|Scan|Lookup') { continue }
        $tbl = $obj.GetAttribute('Table') -replace '[\[\]]', ''
        $idx = $obj.GetAttribute('Index') -replace '[\[\]]', ''
        $label = if ($idx) { "$phys $tbl.$idx" } else { "$phys $tbl" }
        if (-not $ops.Contains($label)) { $ops.Add($label) }
        foreach ($t in $r.SelectNodes('./p:RunTimeInformation/p:RunTimeCountersPerThread', $ns)) {
            $v = $t.GetAttribute('ActualRowsRead'); if ($v) { $rowsRead += [long]$v }
        }
        if ($r.GetAttribute('Parallel') -eq '1') { $parallel = $true }
        $pa = $r.SelectSingleNode('./p:RunTimePartitionSummary/p:PartitionsAccessed', $ns)
        if ($null -ne $pa) {
            # partition elimination lúc chạy (dynamic)
            $rng = @($pa.SelectNodes('./p:PartitionRange', $ns) | ForEach-Object { "$($_.GetAttribute('Start'))-$($_.GetAttribute('End'))" }) -join ','
            $parts.Add("$tbl=$($pa.GetAttribute('PartitionCount'))" + $(if ($rng) { " [$rng]" } else { '' }))
        } else {
            # partition elimination lúc biên dịch (static): SeekPredicate trên cột PtnId = hằng số
            $sr = $r.SelectSingleNode('.//p:SeekPredicateNew//p:StartRange[p:RangeColumns/p:ColumnReference[starts-with(@Column,"PtnId")]]/p:RangeExpressions/p:ScalarOperator', $ns)
            $er = $r.SelectSingleNode('.//p:SeekPredicateNew//p:EndRange[p:RangeColumns/p:ColumnReference[starts-with(@Column,"PtnId")]]/p:RangeExpressions/p:ScalarOperator', $ns)
            if ($null -ne $sr -and $null -ne $er) {
                $s = $sr.GetAttribute('ScalarString') -replace '[\(\)\s]', ''
                $e = $er.GetAttribute('ScalarString') -replace '[\(\)\s]', ''
                if ($s -match '^\d+$' -and $e -match '^(\d+)(?:-(\d+))?$') {
                    $ev = [int]$Matches[1] - $(if ($Matches[2]) { [int]$Matches[2] } else { 0 })
                    $parts.Add("$tbl=$($ev - [int]$s + 1) [$s-$ev] (static)")
                }
            }
        }
    }
    # ActualRowsRead của plan song song không đầy đủ theo từng luồng -> không báo số
    $rr = if ($parallel) { -1 } else { $rowsRead }
    [pscustomobject]@{ Ops = ($ops -join '; '); Parts = ($parts -join '; '); RowsRead = $rr }
}

function Get-Median([double[]]$a) {
    $s = $a | Sort-Object; $n = $s.Count
    if ($n -eq 0) { return 0 }
    if ($n % 2) { return $s[[int][math]::Floor($n / 2)] }
    return ($s[$n / 2 - 1] + $s[$n / 2]) / 2
}

# REBUILD mọi index đang bị DISABLE (chạy đầu và cuối, phòng lần trước bị ngắt giữa chừng)
$rebuildDisabledSql = @"
IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'IX_CHECKIN_ChuaRa_Cu')
    DROP INDEX IX_CHECKIN_ChuaRa_Cu ON dbo.CHECKIN;
IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CHECKIN') AND name = N'IX_CHECKIN_KhongAligned')
    DROP INDEX IX_CHECKIN_KhongAligned ON dbo.CHECKIN;
DECLARE @sql NVARCHAR(MAX) = N'';
SELECT @sql += N'ALTER INDEX ' + QUOTENAME(i.name) + N' ON ' + QUOTENAME(SCHEMA_NAME(o.schema_id)) + N'.' + QUOTENAME(o.name) + N' REBUILD;'
FROM sys.indexes i JOIN sys.objects o ON o.object_id = i.object_id
WHERE i.is_disabled = 1 AND o.is_ms_shipped = 0;
IF @sql <> N'' EXEC (@sql);
"@

$results = New-Object 'System.Collections.Generic.List[object]'
$markRe  = '(?m)^--\s*\[((?:BM|BP|AN)-\d+)\]\[([A-Z_]+)\]\s*(.*)$'

try {
    Invoke-NonQuery $rebuildDisabledSql
    Invoke-NonQuery 'SET STATISTICS IO ON; SET STATISTICS TIME ON;'
    $ver = (Get-Table "SELECT @@VERSION AS v, (SELECT cpu_count FROM sys.dm_os_sys_info) AS cpu, (SELECT CAST(physical_memory_kb/1024 AS INT) FROM sys.dm_os_sys_info) AS mem_mb, (SELECT CAST(value_in_use AS INT) FROM sys.configurations WHERE name = 'max degree of parallelism') AS maxdop;").Rows[0]
    Write-Log ("SQL Server: " + (([string]$ver.v) -split "`n")[0].Trim())
    Write-Log "CPU logic: $($ver.cpu) | RAM: $($ver.mem_mb) MB | MAXDOP: $($ver.maxdop)"

    foreach ($f in $Files) {
        $path = Join-Path $here $f
        Write-Log ""
        Write-Log "################ $f ################"
        $text = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
        $batches = [regex]::Split($text, '(?im)^\s*GO\s*$')
        foreach ($b in $batches) {
            if (-not $b.Trim()) { continue }
            $m = [regex]::Match($b, $markRe)
            if (-not $m.Success) {
                # batch chuẩn bị (DISABLE/REBUILD index, USE, SET...) - chạy, không đo
                $setupLines = @(($b -split "`r?`n") | Where-Object { $_ -match '^\s*ALTER INDEX' })
                foreach ($l in $setupLines) { Write-Log ("  [SETUP] " + $l.Trim()) }
                $t0 = [Diagnostics.Stopwatch]::StartNew()
                Invoke-NonQuery $b
                if ($setupLines.Count) { Write-Log ("  [SETUP] xong trong {0:N0} ms" -f $t0.Elapsed.TotalMilliseconds) }
                continue
            }
            $id = $m.Groups[1].Value; $variant = $m.Groups[2].Value; $desc = $m.Groups[3].Value.Trim()
            Write-Log ""
            Write-Log "=== [$id][$variant] $desc"

            # (1) Lạnh
            Invoke-NonQuery 'CHECKPOINT; DBCC DROPCLEANBUFFERS WITH NO_INFOMSGS;'
            $cold = Invoke-Measured $b
            Write-Log ("  Lạnh : elapsed {0} ms, CPU {1} ms, logical {2}, physical {3}, read-ahead {4}, client {5} ms" -f `
                $cold.Elapsed, $cold.Cpu, $cold.Logical, $cold.Physical, $cold.ReadAhead, $cold.ClientMs)

            # (2) Ấm x N
            $w0 = Get-WaitSnapshot
            $warm = @()
            for ($i = 1; $i -le $Repeat; $i++) { $warm += Invoke-Measured $b }
            $w1 = Get-WaitSnapshot
            $waits = @($w1.Keys | ForEach-Object {
                    $d = $w1[$_] - $(if ($w0.ContainsKey($_)) { $w0[$_] } else { 0 })
                    [pscustomobject]@{ Type = $_; Ms = $d } } | Where-Object { $_.Ms -gt 0 } | Sort-Object Ms -Descending)
            $topWait = if ($waits.Count) { "$($waits[0].Type) $($waits[0].Ms) ms" } else { '(không)' }
            $cpuMed = Get-Median ($warm | ForEach-Object { $_.Cpu })
            $elaMed = Get-Median ($warm | ForEach-Object { $_.Elapsed })
            $cliMed = Get-Median ($warm | ForEach-Object { $_.ClientMs })
            $elaMin = ($warm | Measure-Object Elapsed -Minimum).Minimum
            $elaMax = ($warm | Measure-Object Elapsed -Maximum).Maximum
            Write-Log ("  Ấm x{0}: elapsed trung vị {1} ms (min {2}, max {3}), CPU trung vị {4} ms, client trung vị {5} ms, logical {6}, scan count {7}, rows {8}" -f `
                $Repeat, $elaMed, $elaMin, $elaMax, $cpuMed, $cliMed, $warm[-1].Logical, $warm[-1].ScanCount, $warm[-1].Rows)
            Write-Log "  Wait lớn nhất (tổng $Repeat lần ấm): $topWait"
            foreach ($msg in $warm[-1].Messages) { if ($msg -match '^Table ') { Write-Log ("    " + ($msg -replace ', page server.*$', '')) } }

            # (3) Actual plan
            Invoke-NonQuery 'SET STATISTICS XML ON;'
            try { $pl = Invoke-Measured $b } finally { Invoke-NonQuery 'SET STATISTICS XML OFF;' }
            $planFile = ''
            $info = [pscustomobject]@{ Ops = ''; Parts = ''; RowsRead = 0 }
            if ($pl.Plans.Count -gt 0) {
                $xmlText = $pl.Plans[$pl.Plans.Count - 1]
                $planFile = "${id}_${variant}.sqlplan"
                [IO.File]::WriteAllText((Join-Path $planDir $planFile), $xmlText, $utf8NoBom)
                $info = Get-PlanInfo $xmlText
            }
            Write-Log "  Plan : $($info.Ops)"
            if ($info.Parts) { Write-Log "  Partition đã đọc: $($info.Parts)" }
            $rrText = if ($info.RowsRead -lt 0) { '(plan song song)' } else { [string]$info.RowsRead }
            Write-Log "  Số dòng đã đọc (ActualRowsRead): $rrText -> $planFile"

            $results.Add([pscustomobject]@{
                    Id = $id; BienThe = $variant; MoTa = $desc; SoDongTraVe = $warm[-1].Rows
                    LogicalReads = $warm[-1].Logical; ScanCount = $warm[-1].ScanCount
                    PhysicalReads_Lanh = $cold.Physical; ReadAhead_Lanh = $cold.ReadAhead; Elapsed_Lanh_ms = $cold.Elapsed
                    CPU_Am_ms = $cpuMed; Elapsed_Am_ms = $elaMed; Elapsed_Am_Min = $elaMin; Elapsed_Am_Max = $elaMax
                    Client_Am_ms = $cliMed; DongDaDoc = $(if ($info.RowsRead -lt 0) { 'song song' } else { $info.RowsRead }); ToanTuTruyCap = $info.Ops
                    PartitionDaDoc = $info.Parts; WaitLonNhat = $topWait; FilePlan = $planFile
                })
        }
    }
}
finally {
    # An toàn: không để index nào bị DISABLE trong DB benchmark
    try { Invoke-NonQuery $rebuildDisabledSql } catch { Write-Log "Cảnh báo: không rebuild được index bị disable: $($_.Exception.Message)" }
    $conn.Close()
}

# ---------------------------------------------------------------------
# Xuất CSV + bảng so sánh Markdown
# ---------------------------------------------------------------------
$csv = Join-Path $outDir 'Benchmark_Results.csv'
$results | Export-Csv -Path $csv -NoTypeInformation -Encoding UTF8

$md = New-Object Text.StringBuilder
[void]$md.AppendLine("# Kết quả benchmark - $(Get-Date -Format 'yyyy-MM-dd HH:mm')")
[void]$md.AppendLine('')
[void]$md.AppendLine("Database ``$Database`` | $Repeat lần chạy ấm / truy vấn (trung vị) + 1 lần lạnh (DROPCLEANBUFFERS).")
[void]$md.AppendLine('')
[void]$md.AppendLine('| ID | Biến thể | Truy vấn | Logical reads | Elapsed ấm (ms) | CPU ấm (ms) | Elapsed lạnh (ms) | Dòng đã đọc | Toán tử truy cập | Partition đã đọc |')
[void]$md.AppendLine('|---|---|---|---:|---:|---:|---:|---:|---|---|')
foreach ($r in $results) {
    [void]$md.AppendLine("| $($r.Id) | $($r.BienThe) | $($r.MoTa) | $($r.LogicalReads) | $($r.Elapsed_Am_ms) | $($r.CPU_Am_ms) | $($r.Elapsed_Lanh_ms) | $($r.DongDaDoc) | $($r.ToanTuTruyCap) | $($r.PartitionDaDoc) |")
}
[void]$md.AppendLine('')
[void]$md.AppendLine('## So sánh theo cặp')
[void]$md.AppendLine('')
[void]$md.AppendLine('| ID | Biến thể 1 | Biến thể 2 | Logical reads 1 -> 2 | Đọc ít hơn | Elapsed lạnh 1 -> 2 (ms) | Client ấm 1 -> 2 (ms) |')
[void]$md.AppendLine('|---|---|---|---|---|---|---|')
foreach ($g in ($results | Group-Object Id)) {
    if ($g.Count -ne 2) { continue }
    $a = $g.Group[0]; $b = $g.Group[1]
    $la = [double]$a.LogicalReads; $lb = [double]$b.LogicalReads
    $ratio = if ($la -eq $lb) { 'như nhau' }
             elseif ($la -lt $lb) { '{0} ít hơn {1:N1} lần' -f $a.BienThe, ($lb / [math]::Max($la, 1)) }
             else { '{0} ít hơn {1:N1} lần' -f $b.BienThe, ($la / [math]::Max($lb, 1)) }
    [void]$md.AppendLine("| $($g.Name) | $($a.BienThe) | $($b.BienThe) | $($a.LogicalReads) -> $($b.LogicalReads) | $ratio | $($a.Elapsed_Lanh_ms) -> $($b.Elapsed_Lanh_ms) | $($a.Client_Am_ms) -> $($b.Client_Am_ms) |")
}
[IO.File]::WriteAllText((Join-Path $outDir 'Benchmark_Summary.md'), $md.ToString(), $utf8NoBom)

Write-Log ""
Write-Log "Đã ghi: $csv"
Write-Log "Đã ghi: $(Join-Path $outDir 'Benchmark_Summary.md')"
Write-Log "Plan   : $planDir ($($results.Count) file .sqlplan)"

if ($Maintenance) {
    Write-Log ""
    Write-Log "################ 07_Benchmark_Maintenance.sql (chạy 1 lần, có thay đổi dữ liệu) ################"
    $mout = & sqlcmd -S $Server -E -C -I -b -f 65001 -W -s '|' -i (Join-Path $here '07_Benchmark_Maintenance.sql') 2>&1
    $mcode = $LASTEXITCODE
    $mtext = ($mout | Out-String).TrimEnd()
    Write-Log $mtext
    [IO.File]::WriteAllText((Join-Path $outDir 'Benchmark_Maintenance.txt'), $mtext + "`r`n", $utf8NoBom)
    if ($mcode -ne 0) { throw "Lỗi khi chạy 07_Benchmark_Maintenance.sql (exit $mcode)" }
}

if ($DropAfter) { Invoke-SqlcmdFile '99_Drop_BenchDB.sql' }
