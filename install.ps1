Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Installer = Join-Path $PSScriptRoot 'setup.exe'
if (-not (Test-Path -Path $Installer -PathType Leaf)) {
    throw "Installer not found: $Installer"
}

Start-Process -FilePath $Installer -ArgumentList '/S' -Wait
