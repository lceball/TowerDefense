# Lists changed project files (relative paths, forward slashes).
# Without -Base: working tree + untracked files from `git status --porcelain`.
# With -Base <ref>: files changed on HEAD since merge-base of <ref> plus local working tree changes.
# Usage: powershell -File tools/dev/changed_files.ps1 [-Base main] [-IncludeAll]
param(
    [string]$Base = "",
    [switch]$IncludeAll
)

. (Join-Path $PSScriptRoot "common.ps1")
Push-Location $script:ProjectRoot
try {
    $paths = New-Object System.Collections.Generic.HashSet[string]
    if ($Base) {
        $mergeBase = (& git merge-base $Base HEAD 2>$null)
        if ($LASTEXITCODE -eq 0 -and $mergeBase) {
            & git diff --name-only "$mergeBase" 2>$null | ForEach-Object {
                if ($_ -and $_.Trim()) { [void]$paths.Add(($_ -replace "\\", "/").Trim()) }
            }
        } else {
            Write-Warning "Could not resolve base '$Base'; using working tree status."
        }
    }
    $statusLines = & git status --porcelain 2>$null
    foreach ($line in $statusLines) {
        if (-not $line -or $line.Length -lt 4) { continue }
        $pathPart = $line.Substring(3).Trim()
        if ($pathPart -match " -> ") {
            $parts = $pathPart -split " -> "
            $pathPart = $parts[$parts.Length - 1]
        }
        $pathPart = $pathPart.Trim('"') -replace "\\", "/"
        if (-not $IncludeAll) {
            if ($pathPart -like ".godot/*") { continue }
            if ($pathPart -like "tmp_work/*") { continue }
        }
        [void]$paths.Add($pathPart)
    }
    $sorted = @($paths | Sort-Object)
    foreach ($p in $sorted) { Write-Output $p }
} finally {
    Pop-Location
}
