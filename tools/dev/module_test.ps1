# Module test: suites of one or more modules plus mapped file rules.
# Usage:
#   powershell -File tools/dev/module_test.ps1 -Module enemy
#   powershell -File tools/dev/module_test.ps1 -Module enemy,abilities -IncludeIntegration
#   powershell -File tools/dev/module_test.ps1 -Files scripts/entities/tower.gd -Tier integration
param(
    [string[]]$Module = @(),
    [string[]]$Files = @(),
    [ValidateSet("module", "integration")]
    [string]$Tier = "module",
    [switch]$IncludeIntegration,
    [switch]$SkipImport,
    [switch]$DryRun
)

. (Join-Path $PSScriptRoot "common.ps1")
Set-TestEnvironment
if ($IncludeIntegration) { $Tier = "integration" }
if (-not $Module -and -not $Files) {
    Write-Host "Bitte -Module <name> oder -Files <pfad> angeben. Module: core, enemy, combat, abilities, progression, waves, routes, events, objectives, world, audio, settings, ui, placement, visual, workflow"
    exit 2
}
$selectorArgs = @{ Tier = $Tier; Modules = $Module; Files = $Files }
$suiteLine = (& (Join-Path $PSScriptRoot "select_tests.ps1") @selectorArgs) -join ""
$suites = @()
if ($suiteLine) { $suites = $suiteLine -split "," | Where-Object { $_ } }
Write-Host ("Module test tier={0}: {1} suite(s): {2}" -f $Tier, $suites.Count, ($suites -join ", "))
if ($DryRun) { exit 0 }

$started = Get-Date
if (-not $SkipImport) {
    $importCode = Invoke-GodotHeadless -GodotArgs @("--headless", "--path", $script:ProjectRoot, "--import")
    if ($importCode -ne 0) {
        Write-Host ("Import check FAILED (exit {0})" -f $importCode)
        exit $importCode
    }
}
$env:EB_TEST_SUITES = ($suites -join ",")
$env:EB_TEST_REPORT = Join-Path $env:TEMP "eb_last_report.json"
$code = Invoke-GodotHeadless -GodotArgs @("--headless", "--path", $script:ProjectRoot, "--script", "res://tests/test_runner.gd")
Remove-Item Env:EB_TEST_SUITES -ErrorAction SilentlyContinue
Remove-Item Env:EB_TEST_REPORT -ErrorAction SilentlyContinue
$elapsed = [int]((Get-Date) - $started).TotalSeconds
Write-Host ("Finished in {0}s, exit={1}" -f $elapsed, $code)
exit $code
