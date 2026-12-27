# Shared helpers for the PowerShell development tools (ASCII only for Windows PowerShell 5.1).
$ErrorActionPreference = "Stop"

$script:ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$script:DefaultGodot = "C:\Users\FynnKubat\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
$script:ProfilesPath = Join-Path $script:ProjectRoot "tests\test_profiles.json"

function Get-ProjectRoot {
    return $script:ProjectRoot
}

function Get-GodotPath {
    foreach ($candidate in @($env:EB_GODOT, $script:DefaultGodot)) {
        if ($candidate -and (Test-Path -LiteralPath $candidate)) {
            return $candidate
        }
    }
    throw "Godot executable not found. Set EB_GODOT to the Godot 4.8 console executable."
}

function Get-AllSuites {
    $testsDir = Join-Path $script:ProjectRoot "tests"
    $names = @()
    foreach ($file in Get-ChildItem -LiteralPath $testsDir -Filter "test_*.gd" -File) {
        if ($file.Name -eq "test_case.gd" -or $file.Name -eq "test_runner.gd") { continue }
        $names += $file.BaseName
    }
    $names = $names | Sort-Object
    return @($names)
}

function Get-TestProfiles {
    $raw = Get-Content -LiteralPath $script:ProfilesPath -Raw -Encoding UTF8
    return ($raw | ConvertFrom-Json)
}

function Set-TestEnvironment {
    $tempDir = $env:TEMP
    if (-not $tempDir) { $tempDir = "/tmp" }
    if (-not $env:EB_SETTINGS_PATH) { $env:EB_SETTINGS_PATH = Join-Path $tempDir "eb_settings_test.cfg" }
    if (-not $env:EB_PROGRESS_PATH) { $env:EB_PROGRESS_PATH = Join-Path $tempDir "eb_progress_test.json" }
}

function Invoke-GodotHeadless {
    param(
        [string[]]$GodotArgs,
        [hashtable]$ExtraEnv = @{}
    )
    $godot = Get-GodotPath
    $saved = @{}
    foreach ($key in $ExtraEnv.Keys) {
        $saved[$key] = [Environment]::GetEnvironmentVariable($key, "Process")
        [Environment]::SetEnvironmentVariable($key, [string]$ExtraEnv[$key], "Process")
    }
    try {
        # Native output must not mix with the function's return value (exit code).
        $previousEap = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        $null = & $godot @GodotArgs 2>&1
        $code = $LASTEXITCODE
        $ErrorActionPreference = $previousEap
        return $code
    } finally {
        foreach ($key in $saved.Keys) {
            [Environment]::SetEnvironmentVariable($key, $saved[$key], "Process")
        }
    }
}

function Invoke-ProjectImport {
    param([string]$LogPath = "")
    $argsList = @("--headless", "--path", $script:ProjectRoot, "--import")
    if ($LogPath) {
        $tmp = $LogPath + ".import.tmp"
        # Import output goes to console; callers only need the exit code and an error scan.
    }
    $code = Invoke-GodotHeadless -GodotArgs $argsList
    return $code
}
