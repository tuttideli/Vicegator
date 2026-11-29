# Vicegator Performance Lab - Windows PowerShell 5.1
# Console/CSV sampler only. No in-game injection, window, overlay, or game modification.
[CmdletBinding()]
param(
    [string]$ProcessName = 'game_scarlett_master',
    [string]$LogPath = (Join-Path $PSScriptRoot '..\logs\performance-lab.csv'),
    [string]$PresentMonCsv = '',
    [ValidateRange(500,5000)][int]$IntervalMs = 1000
)

$ErrorActionPreference = 'SilentlyContinue'
$logDir = Split-Path -Parent $LogPath
if ($logDir -and !(Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
}
if (!(Test-Path -LiteralPath $LogPath)) {
    'Timestamp,PID,ProcessCPUPercent,ProcessWorkingSetMB,SystemRAMUsedPercent,AvailableRAMMB,CommitAvailableMB,GPU3DPercent,DedicatedVRAMMB,SharedGPUMB,FPS,FrameTimeMs' |
        Set-Content -LiteralPath $LogPath -Encoding UTF8
}

$computer = Get-CimInstance Win32_ComputerSystem
$script:logicalCpus = [Math]::Max(1, [int]$computer.NumberOfLogicalProcessors)
$script:previousCpu = @{}
$script:previousTick = [Diagnostics.Stopwatch]::StartNew()

function Get-GameSample {
    $now = Get-Date
    $proc = Get-Process -Name $ProcessName -ErrorAction SilentlyContinue |
        Sort-Object WorkingSet64 -Descending | Select-Object -First 1

    if (!$proc) {
        $script:previousTick.Restart()
        return $null
    }

    $elapsed = [Math]::Max(0.001, $script:previousTick.Elapsed.TotalSeconds)
    $cpuPct = 0.0
    $processId = [int]$proc.Id
    if ($script:previousCpu.ContainsKey($processId)) {
        $cpuPct = (($proc.CPU - $script:previousCpu[$processId]) / $elapsed / $script:logicalCpus) * 100
    }
    $script:previousCpu[$processId] = $proc.CPU
    $script:previousTick.Restart()

    $os = Get-CimInstance Win32_OperatingSystem
    $totalRamKb = [double]$os.TotalVisibleMemorySize
    $freeRamKb = [double]$os.FreePhysicalMemory
    $ramPct = if ($totalRamKb -gt 0) { 100 * ($totalRamKb - $freeRamKb) / $totalRamKb } else { 0 }
    $availableRamMb = [Math]::Round($freeRamKb / 1024, 0)
    $commitAvailableMb = [Math]::Round(([double]$os.FreeVirtualMemory) / 1024, 0)

    $gpuPct = 0.0
    $gpuRows = Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine |
        Where-Object { $_.Name -match "pid_$processId_" -and $_.Name -match 'engtype_3D' }
    if ($gpuRows) {
        $gpuPct = [Math]::Min(100, [double](($gpuRows | Measure-Object -Property UtilizationPercentage -Sum).Sum))
    }

    # These adapter memory counters are system-wide, not guaranteed to be RX 7600-only.
    $dedicated = 0
    $shared = 0
    $memRows = Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUAdapterMemory
    if ($memRows) {
        $dedicated = [Math]::Round((($memRows | Measure-Object -Property DedicatedUsage -Sum).Sum) / 1MB, 0)
        $shared = [Math]::Round((($memRows | Measure-Object -Property SharedUsage -Sum).Sum) / 1MB, 0)
    }

    $fps = ''
    $frameTime = ''
    if ($PresentMonCsv -and (Test-Path -LiteralPath $PresentMonCsv)) {
        $line = Import-Csv -LiteralPath $PresentMonCsv |
            Where-Object {
                ($_.Application -and $_.Application -match [regex]::Escape($ProcessName)) -or
                ($_.ProcessID -and [string]$_.ProcessID -eq [string]$processId)
            } | Select-Object -Last 1
        if ($line) {
            foreach ($field in @('MsBetweenPresents', 'FrameTime', 'msBetweenPresents')) {
                if ($line.PSObject.Properties.Name -contains $field) {
                    $parsed = 0.0
                    if ([double]::TryParse(
                        [string]$line.$field,
                        [Globalization.NumberStyles]::Any,
                        [Globalization.CultureInfo]::InvariantCulture,
                        [ref]$parsed
                    ) -and $parsed -gt 0) {
                        $frameTime = [Math]::Round($parsed, 2)
                        $fps = [Math]::Round(1000 / $parsed, 1)
                        break
                    }
                }
            }
        }
    }

    [pscustomobject]@{
        Timestamp = $now.ToString('o')
        PID = $processId
        CPU = [Math]::Round($cpuPct, 1)
        WorkingSetMB = [Math]::Round($proc.WorkingSet64 / 1MB, 0)
        RamPercent = [Math]::Round($ramPct, 1)
        AvailableRAMMB = $availableRamMb
        CommitAvailableMB = $commitAvailableMb
        GPU = [Math]::Round($gpuPct, 1)
        DedicatedMB = $dedicated
        SharedMB = $shared
        FPS = $fps
        FrameTime = $frameTime
    }
}

Write-Host 'Vicegator Performance Lab - monitor externo em console/CSV (sem overlay).'
Write-Host "Processo: $ProcessName"
Write-Host "Intervalo: $IntervalMs ms"
Write-Host "CSV: $LogPath"
if ($PresentMonCsv) { Write-Host "PresentMon CSV: $PresentMonCsv" }
Write-Host 'Ctrl+C encerra o monitor. Não altera o jogo nem suas configurações.'
Write-Host ''

try {
    while ($true) {
        $sample = Get-GameSample
        if (!$sample) {
            Write-Host ("{0}  aguardando processo {1}..." -f (Get-Date -Format 'HH:mm:ss'), $ProcessName)
        } else {
            $row = [pscustomobject]@{
                Timestamp = $sample.Timestamp
                PID = $sample.PID
                ProcessCPUPercent = $sample.CPU
                ProcessWorkingSetMB = $sample.WorkingSetMB
                SystemRAMUsedPercent = $sample.RamPercent
                AvailableRAMMB = $sample.AvailableRAMMB
                CommitAvailableMB = $sample.CommitAvailableMB
                GPU3DPercent = $sample.GPU
                DedicatedVRAMMB = $sample.DedicatedMB
                SharedGPUMB = $sample.SharedMB
                FPS = $sample.FPS
                FrameTimeMs = $sample.FrameTime
            }
            $row | Export-Csv -LiteralPath $LogPath -Append -NoTypeInformation -Encoding UTF8
            $fpsText = if ($sample.FPS -ne '') { " | FPS $($sample.FPS) / $($sample.FrameTime) ms" } else { '' }
            Write-Host (
                "{0} PID {1} | CPU {2}% | RAM proc. {3} MB | RAM livre {4} MB | commit livre {5} MB | GPU 3D {6}% | VRAM adaptadores {7} MB{8}" -f
                (Get-Date -Format 'HH:mm:ss'), $sample.PID, $sample.CPU, $sample.WorkingSetMB,
                $sample.AvailableRAMMB, $sample.CommitAvailableMB, $sample.GPU, $sample.DedicatedMB, $fpsText
            )
        }
        Start-Sleep -Milliseconds $IntervalMs
    }
} finally {
    Write-Host "Monitor encerrado. CSV salvo em: $LogPath"
}
