# Selects test suites for changed files / modules using tests/test_profiles.json.
# Usage:
#   powershell -File tools/dev/select_tests.ps1 -Files "scripts/core/economy.gd" -Tier quick
#   powershell -File tools/dev/select_tests.ps1 -Modules enemy,abilities -Tier integration
#   powershell -File tools/dev/select_tests.ps1 -Tier full -List
# Output (default): one comma-separated line of suite names (empty = no tests needed).
# -List: one suite per line. -Json: JSON object {tier, suites, reasons}.
param(
    [string[]]$Files = @(),
    [string[]]$Modules = @(),
    [ValidateSet("quick", "module", "integration", "full")]
    [string]$Tier = "quick",
    [switch]$Json,
    [switch]$List
)

. (Join-Path $PSScriptRoot "common.ps1")

$profiles = Get-TestProfiles
$allSuites = @(Get-AllSuites)
$selected = New-Object System.Collections.Generic.HashSet[string]
$reasons = @()

function Add-Suites {
    param($Suites, [string]$Reason, [switch]$AllowSelf, [string]$SelfFile)
    if ($null -eq $Suites) { return }
    if ($Suites -is [string]) {
        if ($Suites -eq "ALL") {
            foreach ($s in $allSuites) { [void]$selected.Add($s) }
            $script:reasons += "$Reason -> ALL"
            return
        }
        $Suites = @($Suites)
    }
    foreach ($raw in $Suites) {
        $name = [string]$raw
        if ($name -eq "@self") {
            if ($AllowSelf -and $SelfFile) {
                $stem = [System.IO.Path]::GetFileNameWithoutExtension($SelfFile)
                if ($allSuites -contains $stem) { [void]$selected.Add($stem) }
            }
            continue
        }
        if ($name -eq "ALL") {
            foreach ($s in $allSuites) { [void]$selected.Add($s) }
            $script:reasons += "$Reason -> ALL"
            continue
        }
        if (-not $name.StartsWith("test_")) { $name = "test_" + $name }
        if ($allSuites -contains $name) {
            [void]$selected.Add($name)
        } else {
            Write-Warning "Unknown suite '$name' in profile rule for '$Reason' ignored."
        }
    }
}

$hasCodeInput = ($Modules.Count -gt 0)
foreach ($rawFile in $Files) {
    if ([string]::IsNullOrWhiteSpace($rawFile)) { continue }
    $probe = ($rawFile -replace "\\", "/").Trim()
    if ($probe -like "scripts/*" -or $probe -like "tests/*" -or $probe -like "tools/*" -or $probe -like "scenes/*" -or $probe -eq "project.godot") {
        $hasCodeInput = $true
    }
}
if ($Tier -eq "full" -or $hasCodeInput) {
    # Always suites (shared visual style checks) only for code changes, not for docs-only changes.
    Add-Suites -Suites $profiles.always -Reason "always"
}

if ($Tier -eq "full") {
    Add-Suites -Suites "ALL" -Reason "tier=full"
} else {
    # Module shortcuts.
    foreach ($moduleName in $Modules) {
        if ([string]::IsNullOrWhiteSpace($moduleName)) { continue }
        $module = $profiles.modules.$moduleName
        if ($null -eq $module) {
            Write-Warning "Unknown module '$moduleName'. Running full regression to stay safe."
            Add-Suites -Suites "ALL" -Reason "unknown module $moduleName"
        } else {
            Add-Suites -Suites $module.suites -Reason "module:$moduleName"
        }
    }
    # File rules: every matching rule contributes (union, never less testing).
    foreach ($rawFile in $Files) {
        if ([string]::IsNullOrWhiteSpace($rawFile)) { continue }
        $norm = ($rawFile -replace "\\", "/").Trim()
        if ($norm.StartsWith("./")) { $norm = $norm.Substring(2) }
        $matchedAny = $false
        $fallbackRules = @()
        foreach ($rule in $profiles.file_rules) {
            $pattern = [string]$rule.pattern
            if ($norm -like $pattern) {
                if ($rule.PSObject.Properties["fallback"] -and $rule.fallback -eq $true) {
                    $fallbackRules += $rule
                } else {
                    $matchedAny = $true
                    Add-Suites -Suites $rule.suites -Reason $norm -AllowSelf -SelfFile $norm
                }
            }
        }
        if (-not $matchedAny) {
            foreach ($rule in $fallbackRules) {
                $matchedAny = $true
                Add-Suites -Suites $rule.suites -Reason "$norm (fallback)" -AllowSelf -SelfFile $norm
            }
        }
        if (-not $matchedAny) {
            if ($norm -like "scripts/*") {
                Write-Warning "No rule for '$norm' -> full regression."
                Add-Suites -Suites "ALL" -Reason "unmatched script $norm"
            } elseif ($norm -like "tests/*") {
                $stem = [System.IO.Path]::GetFileNameWithoutExtension($norm)
                if ($allSuites -contains $stem) { [void]$selected.Add($stem) }
            }
            # Docs and other non-code files need no tests.
        }
    }
    if ($Tier -eq "integration") {
        Add-Suites -Suites $profiles.integration -Reason "tier=integration"
    }
}

$result = @($selected | Sort-Object)
if ($Json) {
    [pscustomobject]@{ tier = $Tier; suites = $result; reasons = $reasons } | ConvertTo-Json -Depth 4
} elseif ($List) {
    foreach ($s in $result) { Write-Output $s }
} else {
    Write-Output ($result -join ",")
}
