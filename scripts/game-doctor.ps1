# Vicegator Game Doctor - Windows PowerShell 5.1
# Creates a shareable session report. It does not change game or launcher settings.
[CmdletBinding()]
param(
    [string]$ProcessName = 'game_scarlett_master',
    [string]$TelemetryCsv = (Join-Path $PSScriptRoot '..\logs\performance-lab.csv'),
    [string]$OutputDirectory = (Join-Path $PSScriptRoot '..\reports')
)

$ErrorActionPreference = 'Continue'
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
if (!(Test-Path $OutputDirectory)) {
    New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
}

function Ask([string]$Question, [string]$Default = '') {
    if ($Default) { $answer = Read-Host "$Question [$Default]" } else { $answer = Read-Host $Question }
    if ([string]::IsNullOrWhiteSpace($answer)) { return $Default }
    return $answer.Trim()
}
function Escape-Md([string]$Value) {
    if ($null -eq $Value) { return '' }
    return $Value.Replace('|','\|').Replace([string][char]13,'').Replace([string][char]10,'<br>')
}

Write-Host ''
Write-Host '=== VICEGATOR GAME DOCTOR ===' -ForegroundColor Cyan
Write-Host 'Relatorio da sessao. Deixe em branco para pular uma pergunta.' -ForegroundColor Gray
Write-Host ''

$location = Ask 'Onde voce estava? (ex.: cidade, interior, dirigindo, combate)' 'Nao informado'
$scenario = Ask 'O que estava fazendo quando percebeu o problema?' 'Nao informado'
$fpsIdle = Ask 'FPS parado' 'Nao medido'
$fpsMoving = Ask 'FPS em movimento' 'Nao medido'
$fpsWorst = Ask 'Menor FPS observado' 'Nao medido'
$stutter = Ask 'Travamentos/engasgos (nunca, leves, frequentes, graves)' 'Nao informado'
$visual = Ask 'Qualidade visual (nitidez, luz, texturas, sombras etc.)' 'Nao informado'
$controls = Ask 'Problemas de controles/camera' 'Nenhum relatado'
$other = Ask 'Outros problemas ou mensagens de erro' 'Nenhum relatado'
$notes = Ask 'Descreva com suas palavras o que aconteceu' 'Sem observacoes'
$settings = Ask 'Configuracoes relevantes (resolucao, FSR, frame generation, preset)' 'Nao informado'
$screenshot = Ask 'Caminho de uma captura de tela (opcional)' ''

$game = Get-Process -Name $ProcessName -ErrorAction SilentlyContinue |
    Sort-Object WorkingSet64 -Descending | Select-Object -First 1
$gameStatus = if ($game) { "Em execucao (PID $($game.Id))" } else { 'Nao detectado no momento da coleta' }
$os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
$cpu = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
$gpu = Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue |
    ForEach-Object { "$($_.Name) (driver $($_.DriverVersion))" }
$ramGb = if ($os) { [math]::Round($os.TotalVisibleMemorySize / 1MB, 1) } else { 'Desconhecida' }

$reportPath = Join-Path $OutputDirectory "game-doctor-$stamp.md"
$lines = @(
    '# Vicegator Game Doctor - Relatorio de sessao',
    '',
    "- Data: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss K')",
    "- Computador: $env:COMPUTERNAME",
    "- Windows: $(if ($os) { $os.Caption + ' build ' + $os.BuildNumber } else { 'Desconhecido' })",
    "- CPU: $(if ($cpu) { $cpu.Name } else { 'Desconhecida' })",
    "- GPU(s): $($gpu -join '; ')",
    "- RAM instalada visivel: $ramGb GB",
    "- Processo do jogo: $gameStatus",
    '',
    '## Contexto da sessao',
    "- Local/cena: $(Escape-Md $location)",
    "- Acao no momento: $(Escape-Md $scenario)",
    "- Configuracoes: $(Escape-Md $settings)",
    '',
    '## Desempenho informado',
    '| Medida | Resultado |',
    '|---|---|',
    "| FPS parado | $(Escape-Md $fpsIdle) |",
    "| FPS em movimento | $(Escape-Md $fpsMoving) |",
    "| Menor FPS | $(Escape-Md $fpsWorst) |",
    "| Travamentos | $(Escape-Md $stutter) |",
    '',
    '## Problemas observados',
    "- Visual: $(Escape-Md $visual)",
    "- Controles/camera: $(Escape-Md $controls)",
    "- Outros/erros: $(Escape-Md $other)",
    '',
    '## Relato do jogador',
    (Escape-Md $notes),
    '',
    '## Evidencias',
    "- Captura informada: $(if ($screenshot) { Escape-Md $screenshot } else { 'Nenhuma informada' })",
    "- CSV de telemetria: $(if (Test-Path $TelemetryCsv) { (Resolve-Path $TelemetryCsv).Path } else { 'Nao encontrado' })",
    '',
    '## Observacoes para analise',
    '- FPS digitado pelo jogador e estimativa; validar com PresentMon/frametime.',
    '- Correlacionar a cena e os sintomas com a telemetria antes de recomendar mudancas.',
    '- Nao alterar clocks, tensao, registro ou configuracoes automaticamente.'
)
$lines | Set-Content -LiteralPath $reportPath -Encoding UTF8

if (Test-Path -LiteralPath $TelemetryCsv) {
    $telemetryCopy = Join-Path $OutputDirectory "telemetry-$stamp.csv"
    Copy-Item -LiteralPath $TelemetryCsv -Destination $telemetryCopy -Force
    Write-Host "Telemetria copiada: $telemetryCopy" -ForegroundColor Green
}

Write-Host ''
Write-Host "Relatorio criado: $reportPath" -ForegroundColor Green
Write-Host 'Abra o arquivo e envie-o nesta conversa junto com capturas de tela, se houver.' -ForegroundColor Cyan
