param(
    [string]$EntryName = "",
    [string]$TargetDir = "",
    [string]$ManifestPath = "",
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

if (-not $ManifestPath) {
    $ManifestPath = Join-Path $TargetDir "installed_manifest.json"
}

$EntryCommandMap = @{
    "nanocorp.ipget" = @("commands\ipg.ps1")
}

Write-Host "Running uninstall for entry: '$EntryName' (target: '$TargetDir')" -ForegroundColor Cyan

$filesToRemove = New-Object System.Collections.Generic.List[string]

$manifest = $null
if (Test-Path $ManifestPath) {
    try {
        $manifest = Get-Content -Path $ManifestPath -Raw | ConvertFrom-Json
        if ($EntryName -and $manifest.entries) {
            foreach ($prop in $manifest.entries.PSObject.Properties) {
                $shortName = ($prop.Name -split '\.')[-1]
                if ($prop.Name -ieq $EntryName -or $shortName -ieq $EntryName) {
                    foreach ($rel in $prop.Value.files) {
                        $filesToRemove.Add(($rel -replace '/', '\'))
                    }
                }
            }
        }
    } catch {
        Write-Warning "Could not parse manifest at $ManifestPath"
    }
}

if ($EntryName) {
    $shortKey = ($EntryName -split '\.')[-1].ToLowerInvariant()
    if ($EntryCommandMap.ContainsKey($shortKey)) {
        foreach ($rel in $EntryCommandMap[$shortKey]) {
            $filesToRemove.Add($rel)
        }
    }
}

foreach ($rel in ($filesToRemove | Select-Object -Unique)) {
    $fullPath = Join-Path $TargetDir $rel
    if (Test-Path $fullPath) {
        Remove-Item -Path $fullPath -Recurse -Force
        Write-Host "Removed $fullPath" -ForegroundColor Yellow
    }
}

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
    }
}

if ($manifest -and $EntryName -and $manifest.entries) {
    $toDelete = @()
    foreach ($prop in $manifest.entries.PSObject.Properties) {
        $shortName = ($prop.Name -split '\.')[-1]
        if ($prop.Name -ieq $EntryName -or $shortName -ieq $EntryName) {
            $toDelete += $prop.Name
        }
    }
    foreach ($k in $toDelete) {
        $manifest.entries.PSObject.Properties.Remove($k)
    }
    if ($toDelete.Count -gt 0) {
        ($manifest | ConvertTo-Json -Depth 6) | Set-Content -Path $ManifestPath -Encoding UTF8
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
