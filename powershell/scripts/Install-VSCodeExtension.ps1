function Install-VSCodeExtension {
    $repository = Join-Path $HOME '.iffiles'
    $extensionsFile = Join-Path $repository 'vscode' 'extensions.json'

    if (-not (Test-Path $extensionsFile)) {
        throw "Extensions list not found at '$extensionsFile'. Clone the dotfiles repository to ~/.iffiles and try again."
    }

    if (-not (Get-Command code -ErrorAction SilentlyContinue)) {
        throw "The 'code' command isn't on PATH. In VS Code, run 'Shell Command: Install code command in PATH'."
    }

    $extensions = (Get-Content $extensionsFile -Raw | ConvertFrom-Json).extensions
    $installed = code --list-extensions | ForEach-Object { $_.ToLower() }

    foreach ($extension in $extensions) {
        if ($installed -contains $extension.id.ToLower()) {
            Write-Host "Skipping   $($extension.id) (already installed)" -ForegroundColor DarkGray
            continue
        }

        Write-Host "Installing $($extension.id) - $($extension.description)" -ForegroundColor Cyan
        code --install-extension $extension.id --force | Out-Null

        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Failed to install $($extension.id)"
        }
    }
}

Install-VSCodeExtension
