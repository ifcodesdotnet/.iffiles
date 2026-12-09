# Hides "Loading Linux ..." and "Loading initial ramdisk ..." at boot.
#
# Debian sets quiet_boot="0" directly in /etc/grub.d/10_linux, and no
# setting in /etc/default/grub controls it. This script changes it to
# "1" and then regenerates the GRUB menu.
#
# /etc/grub.d/10_linux is a config file of the grub-common package.
# When an upgrade changes it, apt asks whether to keep your version or
# install the new one. If you install the new one, this change is lost,
# so run this script again.
#
# Usage:  sudo pwsh ./Hide-GrubLoadingMessages.ps1

function Hide-GrubLoadingMessages {
    # --- Checks ------------------------------------------------------

    if (-not $IsLinux) {
        throw 'This script only works on Linux.'
    }

    if ((& id -u) -ne '0') {
        throw 'Run this script with sudo.'
    }

    if (-not (Test-Path -Path '/etc/grub.d/10_linux' -PathType Leaf)) {
        throw '/etc/grub.d/10_linux not found. Is grub-common installed?'
    }

    $content = [System.IO.File]::ReadAllText('/etc/grub.d/10_linux')

    # (?m) makes ^ and $ match at each line, because ReadAllText returns
    # the whole file as one string.
    if ($content -match '(?m)^quiet_boot="1"$') {
        Write-Host 'quiet_boot is already 1 in /etc/grub.d/10_linux. Nothing to do.'
        return
    }

    # Changing more than one line, or none, means the file isn't the
    # one this script was written for.
    $count = [regex]::Matches($content, '(?m)^quiet_boot="0"$').Count

    if ($count -ne 1) {
        throw "Expected one 'quiet_boot=`"0`"' line in /etc/grub.d/10_linux, found $count. The file may have changed in a GRUB upgrade. Check it by hand."
    }

    # --- Change ------------------------------------------------------

    # An older backup is the true original, so it must not be replaced
    # by a copy of a file that has already been changed.
    if (-not (Test-Path -Path '/etc/grub.d/10_linux.bak')) {
        Copy-Item -Path '/etc/grub.d/10_linux' -Destination '/etc/grub.d/10_linux.bak'

        # update-grub runs every executable file in /etc/grub.d/, so the
        # backup must not be executable or its menu entries would be
        # added too. 0644 (rw-r--r--) is the mode Debian gives non-script
        # files in /etc.
        [System.IO.File]::SetUnixFileMode('/etc/grub.d/10_linux.bak', 'UserRead, UserWrite, GroupRead, OtherRead')

        Write-Host 'Saved the original to /etc/grub.d/10_linux.bak'
    }

    # WriteAllText truncates the existing file instead of replacing it,
    # so its owner and permissions are kept.
    $newContent = [regex]::Replace($content, '(?m)^quiet_boot="0"$', 'quiet_boot="1"')
    [System.IO.File]::WriteAllText('/etc/grub.d/10_linux', $newContent)

    if ([System.IO.File]::ReadAllText('/etc/grub.d/10_linux') -notmatch '(?m)^quiet_boot="1"$') {
        throw "The change didn't apply. /etc/grub.d/10_linux is unchanged."
    }

    Write-Host 'Set quiet_boot="1" in /etc/grub.d/10_linux'

    # --- Apply -------------------------------------------------------

    & update-grub

    if ($LASTEXITCODE -ne 0) {
        throw "update-grub failed (exit code $LASTEXITCODE)."
    }

    Write-Host 'Done. The messages will be gone from the next boot.'
    Write-Host 'To undo, run Show-GrubLoadingMessages.ps1 from the same folder.'
}

Hide-GrubLoadingMessages
