# Runs a windowed QA driver at 1920x1080 and lists the screenshots.
# Usage:
#   powershell -File tools/qa/run_qa.ps1                       # scenario smoke -> $env:TEMP\eb_qa
#   powershell -File tools/qa/run_qa.ps1 -Scenario smoke -OutDir C:\path\to\shots
# Scenarios: every tools/qa/qa_<name>.gd that extends qa_base.gd (smoke is included).
param(
    [string]$Scenario = "smoke",
    [string]$OutDir = ""
)

. (Join-Path $PSScriptRoot "..\dev\common.ps1")
$tempDir = $env:TEMP
if (-not $tempDir) { $tempDir = "/tmp" }
if (-not $OutDir) { $OutDir = Join-Path $tempDir "eb_qa" }
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
$scriptPath = "res://tools/qa/qa_$Scenario.gd"
$scriptFile = Join-Path $script:ProjectRoot ("tools\qa\qa_$Scenario.gd")
if (-not (Test-Path -LiteralPath $scriptFile)) {
    Write-Host "QA scenario not found: $scriptFile"
    exit 2
}
$godot = Get-GodotPath
$saved = @{}
# Phase 2: QA bekommt eigene, vor jedem Lauf geleerte Speicherplätze (nie echte user://-Daten).
$saveDir = Join-Path $tempDir "eb_qa_saves"
if (Test-Path -LiteralPath $saveDir) { Remove-Item -LiteralPath $saveDir -Recurse -Force }
$qaProgress = Join-Path $tempDir "eb_qa_progress.json"
if (Test-Path -LiteralPath $qaProgress) { Remove-Item -LiteralPath $qaProgress -Force }
$envVars = @{
    EB_QA_OUT = $OutDir
    EB_SETTINGS_PATH = (Join-Path $tempDir "eb_qa_settings.cfg")
    EB_PROGRESS_PATH = $qaProgress
    EB_SAVE_DIR = $saveDir
}
foreach ($key in $envVars.Keys) {
    $saved[$key] = [Environment]::GetEnvironmentVariable($key, "Process")
    [Environment]::SetEnvironmentVariable($key, [string]$envVars[$key], "Process")
}
$logPath = Join-Path $tempDir "eb_qa_$Scenario.log"
try {
    & $godot --path $script:ProjectRoot --script $scriptPath *> $logPath
    $code = $LASTEXITCODE
} finally {
    foreach ($key in $saved.Keys) {
        [Environment]::SetEnvironmentVariable($key, $saved[$key], "Process")
    }
}
Select-String -LiteralPath $logPath -Pattern "^QA_|SCRIPT ERROR|Parse Error" | ForEach-Object { Write-Host $_.Line }
$shots = @(Get-ChildItem -LiteralPath $OutDir -Filter "*.png" -File | Sort-Object Name)
Write-Host ("QA screenshots in {0}: {1}, exit={2}, log={3}" -f $OutDir, $shots.Count, $code, $logPath)
exit $code
