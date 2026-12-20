$existingCmd = Get-Command tfc -ErrorAction SilentlyContinue
$installDir = if ($existingCmd) {
    Split-Path -Parent $existingCmd.Source
} else {
    Join-Path $env:LOCALAPPDATA "tfc"
}

if (-not (Test-Path $installDir)) {
    New-Item -ItemType Directory -Path $installDir -Force | Out-Null
}

$commandsDir = Join-Path $installDir "commands"
if (-not (Test-Path $commandsDir)) {
    New-Item -ItemType Directory -Path $commandsDir -Force | Out-Null
}

$psScriptPath = Join-Path $installDir "tfc.ps1"
$cmdWrapperPath = Join-Path $installDir "tfc.cmd"
$ipgModulePath = Join-Path $commandsDir "ipg.ps1"

$ipgCode = @'
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$SubArgs
)

$subnet = $null

for ($i = 0; $i -lt $SubArgs.Count; $i++) {
    if ($SubArgs[$i] -eq "--subnet" -and ($i + 1) -lt $SubArgs.Count) {
        $subnet = $SubArgs[$i + 1].TrimEnd('.')
        break
    }
    elseif ($SubArgs[$i] -like "--subnet=*") {
        $subnet = ($SubArgs[$i] -split "=", 2)[1].TrimEnd('.')
        break
    }
}

if (-not $subnet) {
    $subnet = (Read-Host "Enter the first three octets of your subnet (e.g., 192.168.1)").TrimEnd('.')
}

if ($subnet -notmatch '^\d{1,3}\.\d{1,3}\.\d{1,3}$') {
    Write-Error "Invalid subnet format '$subnet'. Expected format: 192.168.1"
    exit 1
}

1..254 | ForEach-Object {
    $ip = "$subnet.$_"
    $ping = ping.exe -a -n 1 -w 100 $ip | Select-String "Pinging"
    if ($ping) {
        $ping.Line
    }
}
'@

Set-Content -Path $ipgModulePath -Value $ipgCode -Encoding UTF8

$dispatcherCode = @'
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Arguments
)

$commandsDir = Join-Path $PSScriptRoot "commands"

if ($Arguments.Count -ge 1) {
    $cmdName = $Arguments[0]
    $subArgs = if ($Arguments.Count -gt 1) { $Arguments[1..($Arguments.Count - 1)] } else { @() }
    $modulePath = Join-Path $commandsDir "$cmdName.ps1"

    if (Test-Path $modulePath) {
        & $modulePath @subArgs
        exit $LASTEXITCODE
    }
}

$available = if (Test-Path $commandsDir) {
    (Get-ChildItem -Path $commandsDir -Filter "*.ps1" | ForEach-Object { $_.BaseName }) -join ", "
} else { "none" }

Write-Host "Usage: tfc <command> [options]"
Write-Host "Available commands: $available"
'@

if (-not (Test-Path $psScriptPath)) {
    Set-Content -Path $psScriptPath -Value $dispatcherCode -Encoding UTF8
} else {
    $currentContent = Get-Content -Path $psScriptPath -Raw
    if ($currentContent -notmatch 'commandsDir') {
        Copy-Item -Path $psScriptPath -Destination "$psScriptPath.bak" -Force
        Set-Content -Path $psScriptPath -Value $dispatcherCode -Encoding UTF8
        Write-Host "Backed up previous tfc.ps1 to tfc.ps1.bak and upgraded dispatcher." -ForegroundColor Yellow
    }
}

if (-not (Test-Path $cmdWrapperPath)) {
    $cmdCode = "@echo off`r`npowershell -NoProfile -ExecutionPolicy Bypass -File `"%~dp0tfc.ps1`" %*"
    Set-Content -Path $cmdWrapperPath -Value $cmdCode -Encoding ASCII
}

if (-not $existingCmd) {
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if ($userPath -notlike "*$installDir*") {
        $newPath = if ($userPath) { "$userPath;$installDir" } else { $installDir }
        [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
        Write-Host "Added $installDir to your User PATH." -ForegroundColor Green
    }
    Write-Host "Installed! Restart your terminal, then run: tfc ipg --subnet 192.168.1" -ForegroundColor Cyan
} else {
    Write-Host "Added 'ipg' subcommand to existing tfc at $installDir" -ForegroundColor Green
}
