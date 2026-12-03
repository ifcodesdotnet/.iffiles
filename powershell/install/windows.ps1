#Requires -Version 5.1

# Installs PowerShell on Windows.
#
# Follows Microsoft's recommended approach: install PowerShell through winget,
# so it stays updated with `winget upgrade` alongside the rest of the system.
#
# This script targets Windows PowerShell 5.1, which ships with Windows, because
# PowerShell 7 is what it installs. Keep it free of PowerShell 7-only syntax.
# Run it with:
#
#   powershell -ExecutionPolicy Bypass -File .\windows.ps1
#
# winget itself is not installed here. It ships with Windows 10 and 11 as
# App Installer, so the script checks for it and stops with a pointer to the
# Microsoft Store if it is missing.
#
# Official documentation:
# https://learn.microsoft.com/en-us/powershell/scripting/install/installing-powershell-on-windows

$ErrorActionPreference = 'Stop'

# Validate operating system. $IsWindows does not exist in Windows PowerShell
# 5.1, so check the platform through .NET instead.
if ([System.Environment]::OSVersion.Platform -ne 'Win32NT') {
    Write-Error 'This script requires Windows.'
    exit 1
}

# Validate prerequisites.
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Error "winget is not installed. Install 'App Installer' from the Microsoft Store and try again."
    exit 1
}

# winget exit codes that mean PowerShell is already installed and up to date.
# winget reports these as failures, but there is nothing left to do.
$alreadyInstalledExitCodes = @(
    -1978335189 # 0x8A15002B: APPINSTALLER_CLI_ERROR_UPDATE_NOT_APPLICABLE
    -1978335135 # 0x8A150061: APPINSTALLER_CLI_ERROR_PACKAGE_ALREADY_INSTALLED
)

# Install PowerShell.
Write-Host 'Installing PowerShell...'
winget install `
    --id Microsoft.PowerShell `
    --source winget `
    --exact `
    --accept-package-agreements `
    --accept-source-agreements

# winget is a native command, so a failure sets $LASTEXITCODE instead of
# throwing an error.
if ($LASTEXITCODE -ne 0 -and $alreadyInstalledExitCodes -notcontains $LASTEXITCODE) {
    Write-Error "winget failed to install PowerShell (exit code $LASTEXITCODE)."
    exit 1
}

# Verify installation. PATH in this session predates the install, so call
# pwsh by its full path rather than by name.
Write-Host 'PowerShell installed successfully.'
& (Join-Path $env:ProgramFiles 'PowerShell\7\pwsh.exe') --version
