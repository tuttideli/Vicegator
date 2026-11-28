# Vicegator Performance Lab - Windows PowerShell 5.1
# Lightweight external monitor. It does not inject into or modify the game.
[CmdletBinding()]
param(
    [string]$ProcessName = 'game_scarlett_master',
    [string]$LogPath = (Join-Path $PSScriptRoot '..\logs\performance-lab.csv'),
    [string]$PresentMonCsv = '',
    [int]$IntervalMs = 1000
)

$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$logDir = Split-Path -Parent $LogPath
if ($logDir -and !(Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }
if (!(Test-Path $LogPath)) {
    'Timestamp,PID,ProcessCPUPercent,ProcessWorkingSetMB,SystemRAMUsedPercent,GPU3DPercent,DedicatedVRAMMB,SharedGPUMB,FPS,FrameTimeMs' |
        Set-Content -Path $LogPath -Encoding UTF8
}

$script:previousCpu = @{}
$script:previousTick = [Diagnostics.Stopwatch]::StartNew()
$script:logicalCpus = [Math]::Max(1, (Get-CimInstance Win32_ComputerSystem).NumberOfLogicalProcessors)
$script:latest = $null

function Get-GameSample {
    $now = Get-Date
    $proc = Get-Process -Name $ProcessName | Sort-Object WorkingSet64 -Descending | Select-Object -First 1
    if (!$proc) { return [pscustomobject]@{ Timestamp=$now; PID=''; CPU=0; WorkingSetMB=0; RamPercent=0; GPU=0; DedicatedMB=0; SharedMB=0; FPS=''; FrameTime='' } }

    $cpuPct = 0
    $elapsed = [Math]::Max(0.001, $script:previousTick.Elapsed.TotalSeconds)
    if ($script:previousCpu.ContainsKey([int]$proc.Id)) {
        $cpuPct = (($proc.CPU - $script:previousCpu[[int]$proc.Id]) / $elapsed / $script:logicalCpus) * 100
    }
    $script:previousCpu[[int]$proc.Id] = $proc.CPU
    $script:previousTick.Restart()

    $os = Get-CimInstance Win32_OperatingSystem
    $totalRam = [double]$os.TotalVisibleMemorySize
    $freeRam = [double]$os.FreePhysicalMemory
    $ramPct = if ($totalRam -gt 0) { 100 * ($totalRam - $freeRam) / $totalRam } else { 0 }

    $gpuPct = 0
    $gpuRows = Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine |
        Where-Object { $_.Name -match "pid_$($proc.Id)_" -and $_.Name -match 'engtype_3D' }
    if ($gpuRows) { $gpuPct = [Math]::Min(100, [double](($gpuRows | Measure-Object -Property UtilizationPercentage -Sum).Sum)) }

    $dedicated = 0; $shared = 0
    $memRows = Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUAdapterMemory
    if ($memRows) {
        $dedicated = [Math]::Round((($memRows | Measure-Object -Property DedicatedUsage -Sum).Sum) / 1MB, 0)
        $shared = [Math]::Round((($memRows | Measure-Object -Property SharedUsage -Sum).Sum) / 1MB, 0)
    }

    $fps = ''; $frameTime = ''
    if ($PresentMonCsv -and (Test-Path -LiteralPath $PresentMonCsv)) {
        $line = Import-Csv -LiteralPath $PresentMonCsv | Where-Object {
            ($_.Application -and $_.Application -match [regex]::Escape($ProcessName)) -or
            ($_.ProcessID -and [string]$_.ProcessID -eq [string]$proc.Id)
        } | Select-Object -Last 1
        if ($line) {
            $ms = $null
            foreach ($field in @('MsBetweenPresents','FrameTime','msBetweenPresents')) {
                if ($line.PSObject.Properties.Name -contains $field) {
                    $parsed = 0.0
                    if ([double]::TryParse([string]$line.$field,[Globalization.NumberStyles]::Any,[Globalization.CultureInfo]::InvariantCulture,[ref]$parsed) -and $parsed -gt 0) { $ms=$parsed; break }
                }
            }
            if ($null -ne $ms) { $frameTime=[Math]::Round($ms,2); $fps=[Math]::Round(1000/$ms,1) }
        }
    }

    [pscustomobject]@{
        Timestamp=$now.ToString('o'); PID=$proc.Id; CPU=[Math]::Round($cpuPct,1)
        WorkingSetMB=[Math]::Round($proc.WorkingSet64/1MB,0); RamPercent=[Math]::Round($ramPct,1)
        GPU=[Math]::Round($gpuPct,1); DedicatedMB=$dedicated; SharedMB=$shared
        FPS=$fps; FrameTime=$frameTime
    }
}

$form = New-Object Windows.Forms.Form
$form.Text = 'Vicegator Performance Lab'
$form.Size = New-Object Drawing.Size(390,250)
$form.StartPosition = 'Manual'
$form.Location = New-Object Drawing.Point(30,30)
$form.TopMost = $true
$form.FormBorderStyle = 'FixedToolWindow'
$form.BackColor = [Drawing.Color]::FromArgb(22,24,29)
$form.ForeColor = [Drawing.Color]::White
$form.ShowInTaskbar = $true

$label = New-Object Windows.Forms.Label
$label.Dock = 'Fill'
$label.Padding = New-Object Windows.Forms.Padding(14)
$label.Font = New-Object Drawing.Font('Segoe UI',10,[Drawing.FontStyle]::Regular)
$label.ForeColor = [Drawing.Color]::White
$form.Controls.Add($label)

$timer = New-Object Windows.Forms.Timer
$timer.Interval = [Math]::Max(500,[Math]::Min(5000,$IntervalMs))
$timer.Add_Tick({
    $s = Get-GameSample
    $fpsText = if ($s.FPS -ne '') { "$($s.FPS) FPS | $($s.FrameTime) ms" } else { 'FPS: conecte um CSV do PresentMon' }
    $label.Text = @"
VICEGATOR PERFORMANCE LAB
$(if ($s.PID) { "Jogo: $ProcessName  |  PID: $($s.PID)" } else { "Aguardando processo: $ProcessName" })

FPS / FRAME TIME: $fpsText
GPU 3D: $($s.GPU) %
CPU do jogo: $($s.CPU) %
RAM do sistema: $($s.RamPercent) %
Memória do jogo: $($s.WorkingSetMB) MB
VRAM dedicada (adaptadores): $($s.DedicatedMB) MB
Memória GPU compartilhada: $($s.SharedMB) MB

Log: $LogPath
Feche esta janela para encerrar o monitor.
"@
    if ($s.PID) {
        $row = [pscustomobject]@{
            Timestamp=$s.Timestamp; PID=$s.PID; ProcessCPUPercent=$s.CPU
            ProcessWorkingSetMB=$s.WorkingSetMB; SystemRAMUsedPercent=$s.RamPercent
            GPU3DPercent=$s.GPU; DedicatedVRAMMB=$s.DedicatedMB; SharedGPUMB=$s.SharedMB
            FPS=$s.FPS; FrameTimeMs=$s.FrameTime
        }
        $row | Export-Csv -Path $LogPath -Append -NoTypeInformation -Encoding UTF8
    }
})
$form.Add_Shown({ $timer.Start() })
$form.Add_FormClosed({ $timer.Stop(); $timer.Dispose() })
[void]$form.ShowDialog()
