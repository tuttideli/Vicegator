# RX 7600 balanced visual preset for a 1080p Series S session.
# Keeps expensive ray-traced effects off while restoring selected detail
# that the Ultra Low preset removes. A timestamped backup is made first.
param(
    [Parameter(Mandatory)][string]$SettingsFile
)

$ErrorActionPreference = 'Stop'
$SettingsFile = (Resolve-Path -LiteralPath $SettingsFile).Path
$backup = '{0}.vicegator-{1}.bak' -f $SettingsFile, (Get-Date -Format 'yyyyMMdd-HHmmss')
Copy-Item -LiteralPath $SettingsFile -Destination $backup -ErrorAction Stop

$document = [System.Xml.XmlDocument]::new()
$document.PreserveWhitespace = $true
$document.Load($SettingsFile)

# Conservative 1080p settings for an 8 GB VRAM card. The values below use
# existing settings nodes already required by the Ultra Low profile.
$balancedSettings = @{
    'video/uiResolution/width' = '1920'
    'video/uiResolution/height' = '1080'
    'video/resolutionFullscreen/width' = '1920'
    'video/resolutionFullscreen/height' = '1080'
    'advancedGraphics/damageModelsEnabled' = 'true'
    'advancedGraphics/lensFlaresScreenResDivExponent' = '2'
    'advancedGraphics/motionBlur' = 'false'
    'advancedGraphics/rtDynamicShadows' = 'false'
    'advancedGraphics/shadowParticleShadows' = 'false'
    'advancedGraphics/sharpenEnabled' = 'true'
    'advancedGraphics/fsrSharpen' = '0.250000'
    'advancedGraphics/ssroSampleCount' = '2'
    'advancedGraphics/waterReflectionResX' = '512'
    'advancedGraphics/waterReflectionResY' = '256'
    'advancedGraphics/waterReflectionSSR' = 'true'
    'advancedGraphics/grassLod' = '0.900000'
    'advancedGraphics/lodScale' = '1.000000'
    'advancedGraphics/manualMipBias' = '0.000000'
    'graphics/fsrQuality' = '0'
}

foreach ($setting in $balancedSettings.GetEnumerator()) {
    $element = $document.DocumentElement.SelectSingleNode($setting.Key)
    if ($null -eq $element -or -not $element.HasAttribute('value')) {
        throw "Missing graphics setting $($setting.Key) in $SettingsFile. Original file is backed up at $backup."
    }
    $element.SetAttribute('value', $setting.Value)
}

$document.Save($SettingsFile)
Write-Host "RX 7600 balanced preset applied. Backup: $backup"
