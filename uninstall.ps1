param(
    [string]$EntryName = "",
    [string]$TargetDir = "",
    [switch]$RemovePathEntry
)

$ErrorActionPreference = "Stop"

if (-not $TargetDir) {
    $existingCmd = Get-Command tfc -ErrorAction SilentlyContinue
    if ($existingCmd) {
        $TargetDir = Split-Path -Parent $existingCmd.Source
    } else {
        $TargetDir = Join-Path $env:LOCALAPPDATA "tfc"
    }
}

Write-Host "Running uninstall for entry: '$EntryName' (target: '$TargetDir')" -ForegroundColor Cyan

if ($EntryName -and ($EntryName -ieq "tfr" -or $EntryName -ieq "tfc")) {
    $tfrFiles = @(
        (Join-Path $TargetDir "tfr.py"),
        (Join-Path $TargetDir "tfr.cmd"),
        (Join-Path $TargetDir "commands\tfr.ps1")
    )
    foreach ($file in $tfrFiles) {
        if (Test-Path $file) {
            Remove-Item -Path $file -Force
            Write-Host "Removed $file" -ForegroundColor Yellow
        }
    }
} elseif ($EntryName) {
    $entryDir = Join-Path $TargetDir "entries\$EntryName"
    if (Test-Path $entryDir) {
        Remove-Item -Path $entryDir -Recurse -Force
        Write-Host "Removed entry directory: $entryDir" -ForegroundColor Yellow
    } else {
        Write-Host "No local directory found for '$EntryName' at $entryDir" -ForegroundColor DarkGray
    }
}

if ($RemovePathEntry -and (Test-Path $TargetDir)) {
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if ($userPath) {
        $parts = $userPath -split ";" | Where-Object { $_ -and ($_ -ne $TargetDir) }
        [Environment]::SetEnvironmentVariable("Path", ($parts -join ";"), "User")
        Write-Host "Removed $TargetDir from User PATH." -ForegroundColor Yellow
    }
}

Write-Host "Uninstall complete." -ForegroundColor Green
