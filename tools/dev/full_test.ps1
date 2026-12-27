# Full regression: runs every suite in tests/test_*.gd, writes a log, prints the result lines.
# Usage: powershell -File tools/dev/full_test.ps1 [-LogPath <file>] [-SkipImport]
param(
    [string]$LogPath = "",
    [switch]$SkipImport,
    [switch]$PassThru
)

. (Join-Path $PSScriptRoot "common.ps1")
Set-TestEnvironment
if (-not $LogPath) { $LogPath = Join-Path $env:TEMP "eb_full_test.log" }

if (-not $SkipImport) {
    Write-Host "Import/Syntax check..."
    $importCode = Invoke-GodotHeadless -GodotArgs @("--headless", "--path", $script:ProjectRoot, "--import")
    if ($importCode -ne 0) {
        Write-Host ("Import check FAILED (exit {0})" -f $importCode)
        exit $importCode
    }
}

Remove-Item Env:EB_TEST_SUITES -ErrorAction SilentlyContinue
Remove-Item Env:EB_TEST_FILTER -ErrorAction SilentlyContinue
$env:EB_TEST_REPORT = [System.IO.Path]::ChangeExtension($LogPath, ".json")
$godot = Get-GodotPath
$started = Get-Date
Write-Host "Full regression started (log: $LogPath)..."
# Native stderr (e.g. engine warnings) must not abort the wrapper under ErrorActionPreference=Stop.
$previousEap = $ErrorActionPreference
$ErrorActionPreference = "Continue"
$logLines = & $godot --headless --path $script:ProjectRoot --script res://tests/test_runner.gd 2>&1
$code = $LASTEXITCODE
$ErrorActionPreference = $previousEap
$logLines | ForEach-Object { "$_" } | Set-Content -LiteralPath $LogPath -Encoding UTF8
Remove-Item Env:EB_TEST_REPORT -ErrorAction SilentlyContinue
$elapsed = [int]((Get-Date) - $started).TotalSeconds
$resultLines = Select-String -LiteralPath $LogPath -Pattern "^=== (Result|Duration)|  FAIL " | ForEach-Object { $_.Line }
foreach ($line in $resultLines) { Write-Host $line }
$scriptErrors = Select-String -LiteralPath $LogPath -Pattern "SCRIPT ERROR|Parse Error" | Measure-Object
$leaks = Select-String -LiteralPath $LogPath -Pattern "leaked at exit" | Measure-Object
Write-Host ("Full regression finished in {0}s, exit={1}, script_errors={2}, leak_warnings={3}, log={4}" -f $elapsed, $code, $scriptErrors.Count, $leaks.Count, $LogPath)
if ($PassThru) { Write-Output $code }
exit $code
