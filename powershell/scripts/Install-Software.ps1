Import-Module Environment

function Install-Software {
    # Get-OperatingSystem (from the Environment module) tells us which
    # package manager branch below to run.
    $operatingSystem = Get-OperatingSystem

    switch ($operatingSystem) {
        'windows' { Install-WindowsSoftware }
        'macos' { Install-MacSoftware }
        'linux' { Install-LinuxSoftware }
    }
}

function Install-WindowsSoftware {
    # winget ships with Windows 10/11 out of the box, so there's nothing to
    # bootstrap here before installing packages.
    $packages = @(
        'Git.Git'
        'Microsoft.PowerShell'
        'Microsoft.VisualStudioCode'
        # Add more winget package IDs here.
        # Find IDs with: winget search <name>
    )

    foreach ($package in $packages) {
        winget install --id $package --source winget --accept-package-agreements --accept-source-agreements
    }
}

function Install-MacSoftware {
    # Unlike winget, Homebrew isn't preinstalled, and installing it from a
    # script means piping a remote script into a shell. That's a bigger
    # trust decision than this script should make silently, so it just
    # fails loudly instead and lets you install Homebrew yourself first.
    if (-not (Get-Command brew -ErrorAction SilentlyContinue)) {
        throw 'Homebrew is required but was not found. Install it from https://brew.sh, then rerun this script.'
    }

    $packages = @(
        'git'
        'powershell'
        # Add more brew formulae/casks here.
        # Find names with: brew search <name>
    )

    foreach ($package in $packages) {
        brew install $package
    }
}

function Install-LinuxSoftware {
    # Assumes a Debian-based distro (apt). If you ever target a
    # non-Debian distro, this function is the one to branch on distro.
    $packages = @(
        'git'
        # Desktop environment: XFCE plus the standard panel/session extras
        # ("goodies") that most XFCE installs expect (screensaver, taskmanager, etc).
        'xfce4'
        'xfce4-goodies'
        # A display manager is what actually shows the login screen and
        # starts the XFCE session on boot. Without one, XFCE would only be
        # reachable via `startx`.
        'lightdm'
        # Add more apt package names here.
        # Find names with: apt search <name>
    )

    # Refresh apt's package index before installing so we're not installing
    # against stale metadata.
    sudo apt update

    # -y auto-confirms prompts; $packages is expanded into one argument per
    # package by PowerShell when calling a native command like apt.
    sudo apt install -y $packages

    Write-Host 'XFCE installed. Reboot (or restart lightdm) to land on the XFCE login screen.'
}

Install-Software
