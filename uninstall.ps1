param(
    [string]$EntryName = "",
    [string]$SourceUrl = "",
    [string]$DataDir = ""
)

$ErrorActionPreference = "Stop"

if (-not $DataDir) {
    $DataDir = if ($env:TFR_HOME) { $env:TFR_HOME } else { Join-Path $env:LOCALAPPDATA "TFR" }
}

Write-Host "Uninstalling '$EntryName'..." -ForegroundColor Cyan

$safeName = ($EntryName -replace '[\\/:*?"<>|]', '_')
$entryDir = Join-Path $DataDir "entries\$safeName"
if (Test-Path $entryDir) {
    Remove-Item -Path $entryDir -Recurse -Force
    Write-Host "Removed $entryDir" -ForegroundColor Yellow
}

Write-Host "Uninstall script finished for '$EntryName'." -ForegroundColor Green
