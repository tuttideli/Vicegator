# Starts the title with the settings this fork is played with (README.md, "How to run it").
#   scripts\play.ps1 -Exe <path of your own copy's executable>
# -Safe         without the newer, faster ways (the first thing to try when something is wrong)
# -RayTracing   the title's own ray-traced indirect light: lit interiors, about a third slower
# -Build        diag or release; Series S uses the validated target directory when present
# -Fullscreen   request DXGI exclusive fullscreen
# -Windowed     use a decorated window up to 1600x900
# -Native       use the original presentation and upscaling path
# -NoFrameGeneration   keep FidelityFX upscaling and disable interpolation
# -FidelityFxDir       AMD SDK 2.4 signedbin folder if installed elsewhere
# -WarmShaders  warm up to 128 previously used pipelines before running
# -HardwareProfile generic (Dark VIctory baseline) or r5-5600x-rx7600
# -GraphicsPreset game-default (default), rx7600-balanced, or ultra-low
# -Resolution 1280x720, 1600x900 or 1920x1080 (FSR can upscale lower input)
# -NoPortConstants turn off the Dark VIctory in-place 32-bit graphics heap path
# -WindowKB 4096 (baseline), 1024, 256 or 64 for the memory-window grid
# -SettingsFile apply the selected graphics preset to a session settings.xml
# -More         optional runtime overrides
# Run it from a normal window, not as administrator: the driver then keeps its shader cache elsewhere.
param(
    [Parameter(Mandatory)][string]$Exe,
    [switch]$Safe,
    [switch]$RayTracing,
    [ValidateSet('series-s', 'series-x')][string]$ConsoleProfile = 'series-s',
    [switch]$Fullscreen,
    [switch]$Windowed,
    [switch]$WarmShaders = $true,
    [switch]$Native,
    [switch]$NoFrameGeneration,
    [switch]$PrepareOnly,
    [ValidateSet('auto', 'fsr3', 'fsr4')][string]$Upscaler = 'fsr4',
    [string]$FidelityFxDir,
    [string]$SettingsFile,
    [ValidateSet('1280x720', '1600x900', '1920x1080')][string]$Resolution = '1920x1080',
    [switch]$NoPortConstants,
    [ValidateSet(64, 256, 1024, 4096)][int]$WindowKB = 4096,
    [ValidateSet('r5-5600x-rx7600', 'generic')][string]$HardwareProfile = 'generic',
    [ValidateSet('rx7600-balanced', 'ultra-low', 'game-default')][string]$GraphicsPreset = 'rx7600-balanced',
    [ValidateSet('diag', 'release')][string]$Build = 'diag',
    [hashtable]$More = @{}
)
$performanceProfile = !$Native -and !$Safe -and $ConsoleProfile -eq 'series-s'
$settings = @{
    VICTORY_DISPLAY_MODE = $Resolution
    VICTORY_BORDERLESS = if ($Fullscreen -or $Windowed -or $ConsoleProfile -ne 'series-s') { '0' } else { '1' }
    VICTORY_TEXTURE_NO_WAIT = '1'; VICTORY_RELAY = '2'; VICTORY_WIDE_BACK = '1'; VICTORY_CARD_REHASH_RUNS = '1'
    VICTORY_JOIN_COPIES = '1'; VICTORY_INDIRECT_WINDOW = '1'; VICTORY_RELAY_COPY = '1'; VICTORY_CARD_STEPS = '2'
    VICTORY_INDIRECT_BATCH = '2'; VICTORY_MAP_THREADS = '1'; VICTORY_TITLE_PRIORITIES = '0'; VICTORY_CARD_AWAKE = '1'
    VICTORY_SHOW_AFTER = '1'; VICTORY_AMBIENT = '0.8'; VICTORY_D3D12_DRED = 'light'; VICTORY_SKIP_PIPELINES = 'none'
}
if (!$performanceProfile) { $settings.VICTORY_AMBIENT_HISTORY_LIMIT = '0' }
if ($Windowed -or ($ConsoleProfile -ne 'series-s' -and !$Fullscreen)) {
    $settings.VICTORY_WINDOW_MAX = '1600x900'
}
if ($Safe) {
    $settings.VICTORY_GPU_UPLOAD_CONSTANTS = '0'
    $settings.VICTORY_UNDER_WIDE = '0'
    $settings.VICTORY_LAND_ECHO = '0'
} else {
    $settings.VICTORY_JOIN_PARTS = '4'
    $settings.VICTORY_TEXTURE_STAGE_MS = '16'
    if ($ConsoleProfile -eq 'series-s') {
        $settings.VICTORY_PORT_DESCRIPTORS = '1'
        $settings.VICTORY_PORT_GUARD = '1'
        $settings.VICTORY_PORT_JOURNAL = '1'
        $settings.VICTORY_PORT_CONSTANTS = '1'
    }
}
if ($Fullscreen) { $settings.VICTORY_FULLSCREEN = '1' }
if ($RayTracing) { $settings.VICTORY_BVH_BUILDER = '1' }
if ($performanceProfile) {
    $settings.VICTORY_LATE_WAIT = '3'
    $settings.VICTORY_ASYNC_PRESENT_COPY = '1'
    $settings.VICTORY_INPLACE = '2'
    $settings.VICTORY_RECORDED_BUFFERS = '1'
    $settings.VICTORY_UAV_WRITE_PROOF = '1'
    $settings.VICTORY_UPLOAD_AHEAD = '1'
    $settings.VICTORY_PARTIAL_TEXTURE_UPLOADS = '1'
    $settings.VICTORY_PASS_TIMING = '0'
    $settings.VICTORY_FRAME_SAMPLES = '0'
    $settings.VICTORY_PIPELINE_BOOK = '0'
    $settings.VICTORY_MEMORY_MAP = '0'
    $settings.VICTORY_LOG = 'warn,victory_gpu::host=info,victory_gpu::port=info,victory_hle::modules::xmem=info,victory_gpu::resource_usage=info,victory_gpu::pipeline_completeness=info,victory_gpu::framegen=info,victory_gpu::framegen::external=info,victory_gpu::upscale=info'
    # Restore the measured Dark VIctory baseline first. The experimental
    # RX 7600 profile (4 workers in four independent pools and 64 KiB
    # small-buffer residency) is opt-in until an A/B proves it helps this PC.
    $settings.VICTORY_CARD_BUFFERS_MB = '768'
    $settings.VICTORY_CARD_BUFFERS_MIN_KB = '4096'
    $settings.VICTORY_CARD_SMALL_MB = '256'
    $settings.VICTORY_UNDER_WIDE = '0'
    $settings.VICTORY_LAND_ECHO = '0'
    $settings.VICTORY_WINDOW_KB = "$WindowKB"
    if ($NoPortConstants) { $settings.VICTORY_PORT_CONSTANTS = '0' }
    if ($HardwareProfile -eq 'r5-5600x-rx7600') {
        $settings.VICTORY_LAND_THREADS = '4'
        $settings.VICTORY_UNDER_THREADS = '4'
        $settings.VICTORY_VIEW_THREADS = '4'
        $settings.VICTORY_WIDE_THREADS = '4'
        $settings.VICTORY_CARD_BUFFERS_MIN_KB = '64'
    } else {
        # Same worker/buffer threshold as Dark VIctory's measured launcher.
        $settings.VICTORY_LAND_THREADS = '6'
    }
    $frameGeneration = -not ($NoFrameGeneration -or $Fullscreen)
    # Accept either signedbin itself or the SDK root. Search the usual
    # install/download folders when the user already has SDK 2.4 installed.
    $candidateDirs = New-Object 'System.Collections.Generic.List[string]'
    $locations = @()
    if ($FidelityFxDir) { $locations += $FidelityFxDir }
    if ($env:VICTORY_FFX_DIR) { $locations += $env:VICTORY_FFX_DIR }
    if ($env:LOCALAPPDATA) {
        $locations += (Join-Path $env:LOCALAPPDATA 'victory\fidelityfx-sdk-2.4.0\FidelityFX-SDK-2.4.0\Kits\FidelityFX\signedbin')
    }
    if ($env:USERPROFILE) {
        $locations += (Join-Path $env:USERPROFILE 'Desktop\FidelityFX-SDK-2.4.0\FidelityFX-SDK-2.4.0\Kits\FidelityFX\signedbin')
    }
    foreach ($location in $locations) {
        if (-not (Test-Path -LiteralPath $location -PathType Container)) { continue }
        $resolvedLocation = (Resolve-Path -LiteralPath $location -ErrorAction SilentlyContinue).Path
        if (-not $resolvedLocation) { continue }
        if (Test-Path -LiteralPath (Join-Path $resolvedLocation 'amd_fidelityfx_loader_dx12.dll') -PathType Leaf) {
            $candidateDirs.Add($resolvedLocation)
            continue
        }
        $loaderHit = Get-ChildItem -LiteralPath $resolvedLocation -Filter 'amd_fidelityfx_loader_dx12.dll' -File -Recurse -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($loaderHit) { $candidateDirs.Add($loaderHit.DirectoryName) }
    }

    if ($candidateDirs.Count -eq 0) {
        $searchRoots = @()
        if ($env:USERPROFILE) {
            $searchRoots += @(
                (Join-Path $env:USERPROFILE 'Desktop'),
                (Join-Path $env:USERPROFILE 'Downloads'),
                (Join-Path $env:USERPROFILE 'Documents')
            )
        }
        if ($env:LOCALAPPDATA) {
            $searchRoots += @(
                (Join-Path $env:LOCALAPPDATA 'victory'),
                (Join-Path $env:LOCALAPPDATA 'AMD')
            )
        }
        if ($env:ProgramFiles) { $searchRoots += (Join-Path $env:ProgramFiles 'AMD') }
        $searchRoots += @('C:\AMD', 'D:\AMD')
        foreach ($root in ($searchRoots | Select-Object -Unique)) {
            if (-not (Test-Path -LiteralPath $root -PathType Container)) { continue }
            $loaderHit = Get-ChildItem -LiteralPath $root -Filter 'amd_fidelityfx_loader_dx12.dll' -File -Recurse -ErrorAction SilentlyContinue |
                Select-Object -First 1
            if ($loaderHit) {
                $candidateDirs.Add($loaderHit.DirectoryName)
                break
            }
        }
    }

    function Test-AmdSignedDll([string]$File) {
        if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { return $false }
        $signature = Get-AuthenticodeSignature -LiteralPath $File
        return ($signature.Status -eq 'Valid' -and
            $null -ne $signature.SignerCertificate -and
            $signature.SignerCertificate.Subject -match 'Advanced Micro Devices')
    }

    $sdk = $null
    foreach ($candidate in ($candidateDirs | Select-Object -Unique)) {
        $loader = Join-Path $candidate 'amd_fidelityfx_loader_dx12.dll'
        $upscaler = Join-Path $candidate 'amd_fidelityfx_upscaler_dx12.dll'
        if ((Test-AmdSignedDll $loader) -and (Test-AmdSignedDll $upscaler)) {
            $sdk = $candidate
            break
        }
    }

    if ($sdk) {
        $frameGenerationEnabled = $frameGeneration
        $frameDll = Join-Path $sdk 'amd_fidelityfx_framegeneration_dx12.dll'
        if ($frameGenerationEnabled -and -not (Test-AmdSignedDll $frameDll)) {
            $frameGenerationEnabled = $false
            Write-Warning 'FidelityFX upscaling is available, but the signed 3.x frame-generation DLL is missing or invalid; continuing with upscaling only.'
        }
        $settings.VICTORY_FFX_DIR = $sdk
        $settings.VICTORY_FFX_UPSCALER = $Upscaler
        $settings.VICTORY_FRAMEGEN = if ($frameGenerationEnabled) { '1' } else { '0' }
        if ($WarmShaders -and $Upscaler -eq 'fsr4') { $settings.VICTORY_FFX_WARM = '1' }
        Write-Host "AMD FidelityFX SDK validated: $sdk" -ForegroundColor Green
    } else {
        Write-Warning 'AMD-signed FidelityFX loader/upscaler DLLs were not found. Pass -FidelityFxDir with the SDK signedbin folder; starting with the original presentation path.'
    }
}
foreach ($k in $More.Keys) { $settings[$k] = $More[$k] }

$victory = Join-Path $PSScriptRoot "..\target\$Build\victory.exe"
$validatedBuild = Join-Path $PSScriptRoot "..\target\series-s-coherence\$Build\victory.exe"
if (($performanceProfile -or !(Test-Path -LiteralPath $victory -PathType Leaf)) -and
    (Test-Path -LiteralPath $validatedBuild -PathType Leaf)) {
    $victory = $validatedBuild
}
if (-not (Test-Path $victory)) { Write-Host "No $victory. Build it first (README.md)."; return }
if (-not (Test-Path $Exe)) { Write-Host "No $Exe."; return }

# Find the existing title settings file automatically when the caller did not
# pass -SettingsFile. Do not create a new XML or guess when multiple files exist.
if (-not $SettingsFile -and $performanceProfile) {
    $settingsRoots = New-Object 'System.Collections.Generic.List[string]'
    $exeDirectory = Split-Path -Parent (Resolve-Path -LiteralPath $Exe).Path
    $adjacentSettings = Join-Path $exeDirectory 'settings.xml'
    if (Test-Path -LiteralPath $adjacentSettings -PathType Leaf) {
        $SettingsFile = $adjacentSettings
    }

    $configPath = Join-Path $PSScriptRoot '..\victory.toml'
    if (Test-Path -LiteralPath $configPath -PathType Leaf) {
        $dataLine = Get-Content -LiteralPath $configPath |
            Where-Object { $_ -match '^\s*data_dir\s*=' } |
            Select-Object -Last 1
        if ($dataLine -match '^\s*data_dir\s*=\s*[''"]([^''"]+)[''"]') {
            $settingsRoots.Add($Matches[1])
        }
    }
    if ($env:LOCALAPPDATA) {
        $settingsRoots.Add((Join-Path $env:LOCALAPPDATA 'victory\data'))
    }

    if (-not $SettingsFile) {
        $foundSettings = @()
        foreach ($root in ($settingsRoots | Select-Object -Unique)) {
            if (-not (Test-Path -LiteralPath $root -PathType Container)) { continue }
            $foundSettings += Get-ChildItem -LiteralPath $root -Filter 'settings.xml' -File -Recurse -ErrorAction SilentlyContinue |
                Select-Object -ExpandProperty FullName -First 20
        }
        $foundSettings = @($foundSettings | Select-Object -Unique)
        if ($foundSettings.Count -eq 1) {
            $SettingsFile = $foundSettings[0]
            Write-Host "Existing title settings detected: $SettingsFile" -ForegroundColor Green
        } elseif ($foundSettings.Count -gt 1) {
            Write-Warning ("Found multiple settings.xml files; not changing any of them. Pass -SettingsFile explicitly to choose one. Candidates: " + ($foundSettings -join '; '))
        }
    }
}
if ($SettingsFile) { $SettingsFile = (Resolve-Path -LiteralPath $SettingsFile -ErrorAction Stop).Path }
if ($PrepareOnly) {
    [pscustomobject]@{
        executable = (Resolve-Path -LiteralPath $victory).Path
        upscaler = $settings.VICTORY_FFX_UPSCALER
        sdk = $settings.VICTORY_FFX_DIR
        frame_generation = $settings.VICTORY_FRAMEGEN -eq '1'
        warm_shaders = [bool]$WarmShaders
        display_mode = $settings.VICTORY_DISPLAY_MODE
        window_max = $settings.VICTORY_WINDOW_MAX
        memory_window_kib = $settings.VICTORY_WINDOW_KB
        compact_tails = $settings.VICTORY_WINDOW_TAILS -eq '1'
        late_wait = $settings.VICTORY_LATE_WAIT
        in_place = $settings.VICTORY_INPLACE
        recorded_buffers = $settings.VICTORY_RECORDED_BUFFERS -eq '1'
        upload_ahead = $settings.VICTORY_UPLOAD_AHEAD -eq '1'
        partial_texture_uploads = $settings.VICTORY_PARTIAL_TEXTURE_UPLOADS -eq '1'
        settings_file = $SettingsFile
        hardware_profile = $HardwareProfile
        cpu_worker_landing = $settings.VICTORY_LAND_THREADS
        cpu_worker_under = $settings.VICTORY_UNDER_THREADS
        cpu_worker_views = $settings.VICTORY_VIEW_THREADS
        cpu_worker_wide = $settings.VICTORY_WIDE_THREADS
        card_buffer_min_kib = $settings.VICTORY_CARD_BUFFERS_MIN_KB
        card_buffer_max_mib = $settings.VICTORY_CARD_BUFFERS_MB
        card_small_max_mib = $settings.VICTORY_CARD_SMALL_MB
        graphics_preset = if ($performanceProfile -and $SettingsFile) { $GraphicsPreset } else { 'unchanged' }
        hud_enabled = $false
        resolution = $Resolution
        port_constants = $settings.VICTORY_PORT_CONSTANTS -eq '1'
        window_kb = $settings.VICTORY_WINDOW_KB
        borderless = $settings.VICTORY_BORDERLESS -eq '1' -and $settings.VICTORY_FULLSCREEN -ne '1'
    } | ConvertTo-Json
    return
}
if ($performanceProfile -and -not $SettingsFile -and $GraphicsPreset -ne 'game-default') {
    Write-Warning 'The graphics preset was selected but no -SettingsFile was supplied; game XML graphics settings were left unchanged.'
}
if ($performanceProfile -and $SettingsFile) {
    switch ($GraphicsPreset) {
        'rx7600-balanced' {
            & (Join-Path $PSScriptRoot 'set-rx7600-balanced.ps1') -SettingsFile $SettingsFile
        }
        'ultra-low' {
            & (Join-Path $PSScriptRoot 'set-low-graphics.ps1') -SettingsFile $SettingsFile -ReduceSceneDetail -FsrQuality
        }
        'game-default' {
            Write-Host 'Leaving the session graphics settings unchanged.'
        }
    }
}

# (Other settings left over in this window go; where your files are stays.)
$paths = 'VICTORY_CONFIG', 'VICTORY_GAME_DIR', 'VICTORY_CACHE_DIR', 'VICTORY_DATA_DIR'
Get-ChildItem Env:VICTORY_* | Where-Object { $_.Name -notin $paths } | ForEach-Object { Remove-Item "Env:$($_.Name)" }
foreach ($k in $settings.Keys) { Set-Item "Env:$k" $settings[$k] }
$Exe = (Resolve-Path $Exe).Path
Push-Location (Join-Path $PSScriptRoot '..')   # victory.toml is looked for here
try {
    if ($WarmShaders) {
        & $victory warm --used --jobs 2 --limit 128
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    }
    & $victory run $Exe --execute --console $ConsoleProfile
} finally {
    Pop-Location
}
