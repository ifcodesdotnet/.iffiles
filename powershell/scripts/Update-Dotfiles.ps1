Import-Module Environment

function Update-Dotfiles {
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

            if (-not (Test-Path $targetPath)) {
                continue
            }

            Copy-Item -Path $targetPath -Destination $sourcePath -Force
        }
    }
}

Update-Dotfiles
