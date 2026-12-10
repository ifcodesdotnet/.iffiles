Import-Module Environment

function Set-Dotfiles {
    $repositoryPath = Join-Path $HOME '.iffiles'

    if (-not (Test-Path $repositoryPath)) {
        throw "Dotfiles repository not found at '$repositoryPath'. Clone it to ~/.iffiles and try again."
    }

    $manifestFiles = Get-ChildItem -Path $repositoryPath -Recurse -Filter "manifest.json"

    $operatingSystem = Get-OperatingSystem

    foreach ($manifestFile in $manifestFiles) {

        $manifest = Get-Content $manifestFile.FullName | ConvertFrom-Json

        foreach ($entry in $manifest.files) {
            $target = $entry.targets.$operatingSystem

            if ($null -eq $target -or [string]::IsNullOrWhiteSpace($target.path)) {
                continue
            }

            $sourcePath = Join-Path $manifestFile.DirectoryName $entry.source
            $targetPath = Resolve-HomePath $target.path

            if ($target.requiresElevation) {
                if ($operatingSystem -ne 'linux') {
                    throw "Elevated deployment is only supported on Linux: '$targetPath'."
                }

                & sudo -- install -D -m '0644' -- $sourcePath $targetPath

                if ($LASTEXITCODE -ne 0) {
                    throw "Elevated deployment failed for '$targetPath' (exit code $LASTEXITCODE)."
                }

                continue
            }

            # Copy-Item fails when the target folder is missing, so create it first.
            $targetDirectory = Split-Path $targetPath -Parent

            if (-not (Test-Path $targetDirectory)) {
                New-Item -ItemType Directory -Path $targetDirectory -Force | Out-Null
            }

            Copy-Item -Path $sourcePath -Destination $targetPath -Force
        }
    }
}

Set-Dotfiles
