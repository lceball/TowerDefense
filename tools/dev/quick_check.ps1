# Quick check: project import/syntax check + only the suites mapped to the changed files.
# Usage:
#   powershell -File tools/dev/quick_check.ps1                 # uses git status
#   powershell -File tools/dev/quick_check.ps1 -Files scripts/core/economy.gd
#   powershell -File tools/dev/quick_check.ps1 -Modules enemy
#   powershell -File tools/dev/quick_check.ps1 -DryRun
param(
    [string[]]$Files = @(),
    [string[]]$Modules = @(),
    [ValidateSet("quick", "module", "integration")]
    [string]$Tier = "quick",
    [switch]$SkipImport,
    [switch]$DryRun,
    [switch]$List
)

. (Join-Path $PSScriptRoot "common.ps1")
Set-TestEnvironment

if (-not $Files -and -not $Modules) {
    $Files = @(& (Join-Path $PSScriptRoot "changed_files.ps1"))
    Write-Host ("Changed files: {0}" -f ($Files -join ", "))
}

$selectorArgs = @{ Tier = $Tier; Files = $Files; Modules = $Modules }
$suiteLine = (& (Join-Path $PSScriptRoot "select_tests.ps1") @selectorArgs) -join ""
if ($List) { Write-Output $suiteLine; exit 0 }

$suites = @()
if ($suiteLine) { $suites = $suiteLine -split "," | Where-Object { $_ } }

Write-Host ("Quick check tier={0}: {1} suite(s)" -f $Tier, $suites.Count)
if ($DryRun) {
    if ($suites.Count -gt 0) { Write-Host ("Suites: " + ($suites -join ", ")) }
    exit 0
}

$started = Get-Date
if (-not $SkipImport) {
    Write-Host "[1/2] Import/Syntax check..."
    $importCode = Invoke-GodotHeadless -GodotArgs @("--headless", "--path", $script:ProjectRoot, "--import")
    if ($importCode -ne 0) {
        Write-Host ("Import check FAILED (exit {0})" -f $importCode)
        exit $importCode
    }
}

if ($suites.Count -eq 0) {
    Write-Host "No test suites mapped (e.g. docs-only change). Import check done."
    exit 0
}

Write-Host "[2/2] Running suites..."
$runnerArgs = @("--headless", "--path", $script:ProjectRoot, "--script", "res://tests/test_runner.gd")
$env:EB_TEST_SUITES = ($suites -join ",")
$reportPath = Join-Path $env:TEMP "eb_last_report.json"
$env:EB_TEST_REPORT = $reportPath
$code = Invoke-GodotHeadless -GodotArgs $runnerArgs
Remove-Item Env:EB_TEST_SUITES -ErrorAction SilentlyContinue
Remove-Item Env:EB_TEST_REPORT -ErrorAction SilentlyContinue
$elapsed = [int]((Get-Date) - $started).TotalSeconds
Write-Host ("Finished in {0}s, exit={1}" -f $elapsed, $code)
exit $code
