# Runs the windowed runtime benchmark (1920x1080, VSync off) and stores the log.
# Usage:
#   powershell -File tools/performance/run_bench.ps1
#   powershell -File tools/performance/run_bench.ps1 -Scenarios enemies100,enemies300,combat,wave8 -NoLod
# Scenarios: empty, enemies100, enemies300, combat, wave8 (comma list).
# -NoLod disables the enemy visual LOD for A/B comparisons; -NoShadow strips enemy shadows (diagnostic).
param(
    [string]$Scenarios = "enemies100,enemies300,combat,wave8",
    [double]$Seconds = 4.0,
    [double]$Warmup = 2.0,
    [switch]$NoLod,
    [switch]$NoShadow,
    [string]$OutLog = ""
)

. (Join-Path $PSScriptRoot "..\dev\common.ps1")
$tempDir = $env:TEMP
if (-not $tempDir) { $tempDir = "/tmp" }
if (-not $OutLog) { $OutLog = Join-Path $tempDir "eb_bench_last.log" }
$godot = Get-GodotPath
$saved = @{}
$envVars = @{
    EB_SETTINGS_PATH = (Join-Path $tempDir "eb_bench_settings.cfg")
    EB_PROGRESS_PATH = (Join-Path $tempDir "eb_bench_progress.json")
    EB_BENCH_SCENARIOS = $Scenarios
    EB_BENCH_SECONDS = [string]$Seconds
    EB_BENCH_WARMUP = [string]$Warmup
}
if ($NoLod) { $envVars["EB_BENCH_NO_LOD"] = "1" }
if ($NoShadow) { $envVars["EB_BENCH_NO_SHADOW"] = "1" }
foreach ($key in $envVars.Keys) {
    $saved[$key] = [Environment]::GetEnvironmentVariable($key, "Process")
    [Environment]::SetEnvironmentVariable($key, [string]$envVars[$key], "Process")
}
$started = Get-Date
try {
    & $godot --path $script:ProjectRoot --script res://tools/performance/bench_runtime.gd *> $OutLog
    $code = $LASTEXITCODE
} finally {
    foreach ($key in $saved.Keys) {
        [Environment]::SetEnvironmentVariable($key, $saved[$key], "Process")
    }
}
Select-String -LiteralPath $OutLog -Pattern "^BENCH_|SCRIPT ERROR|Parse Error" | ForEach-Object { Write-Host $_.Line }
$elapsed = [int]((Get-Date) - $started).TotalSeconds
Write-Host ("Benchmark finished in {0}s, exit={1}, log={2}" -f $elapsed, $code, $OutLog)
exit $code
