# Undoes Hide-GrubLoadingMessages.ps1: shows "Loading Linux ..." and
# "Loading initial ramdisk ..." at boot again.
#
# Sets quiet_boot back to "0" in /etc/grub.d/10_linux instead of
# copying the backup over it. If a GRUB upgrade has replaced the file
# since the backup was made, copying the backup would bring back the
# old version of the script.
#
# Usage:  sudo pwsh ./Show-GrubLoadingMessages.ps1

function Show-GrubLoadingMessages {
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
    if ($content -match '(?m)^quiet_boot="0"$') {
        Write-Host 'quiet_boot is already 0 in /etc/grub.d/10_linux. Nothing to do.'
        return
    }

    # Changing more than one line, or none, means the file isn't the
    # one Hide-GrubLoadingMessages.ps1 changed.
    $count = [regex]::Matches($content, '(?m)^quiet_boot="1"$').Count

    if ($count -ne 1) {
        throw "Expected one 'quiet_boot=`"1`"' line in /etc/grub.d/10_linux, found $count. The file may have changed in a GRUB upgrade. Check it by hand."
    }

    # --- Change ------------------------------------------------------

    # WriteAllText truncates the existing file instead of replacing it,
    # so its owner and permissions are kept.
    $newContent = [regex]::Replace($content, '(?m)^quiet_boot="1"$', 'quiet_boot="0"')
    [System.IO.File]::WriteAllText('/etc/grub.d/10_linux', $newContent)

    if ([System.IO.File]::ReadAllText('/etc/grub.d/10_linux') -notmatch '(?m)^quiet_boot="0"$') {
        throw "The change didn't apply. /etc/grub.d/10_linux is unchanged."
    }

    Write-Host 'Set quiet_boot="0" in /etc/grub.d/10_linux'

    # update-grub only runs executable files in /etc/grub.d/, so make
    # sure the file is executable even if something cleared the bit.
    # 0755 (rwxr-xr-x) is the mode grub-common installs it with.
    [System.IO.File]::SetUnixFileMode('/etc/grub.d/10_linux', 'UserRead, UserWrite, UserExecute, GroupRead, GroupExecute, OtherRead, OtherExecute')

    # If the file differs from the backup in more than quiet_boot, it
    # changed some other way (for example a GRUB upgrade), so the backup
    # is kept for the user to compare.
    if (Test-Path -Path '/etc/grub.d/10_linux.bak') {
        $fileHash = (Get-FileHash -Path '/etc/grub.d/10_linux').Hash
        $backupHash = (Get-FileHash -Path '/etc/grub.d/10_linux.bak').Hash

        if ($fileHash -eq $backupHash) {
            Remove-Item -Path '/etc/grub.d/10_linux.bak'
            Write-Host 'Removed /etc/grub.d/10_linux.bak: the file matches it again.'
        } else {
            Write-Host 'Kept /etc/grub.d/10_linux.bak: it differs from /etc/grub.d/10_linux in more than quiet_boot.'
            Write-Host 'Compare them with:  diff /etc/grub.d/10_linux.bak /etc/grub.d/10_linux'
        }
    }

    # --- Apply -------------------------------------------------------

    & update-grub

    if ($LASTEXITCODE -ne 0) {
        throw "update-grub failed (exit code $LASTEXITCODE)."
    }

    Write-Host 'Done. The messages will be back from the next boot.'
}

Show-GrubLoadingMessages
