# .iffiles

.iffiles is my personal dotfiles repository for Windows, Debian, and macOS.

Instead of using symbolic links, I organize my configuration files with explicit manifests that define exactly what gets deployed and where it belongs. Everything is deployed using PowerShell Core, giving me a simple, predictable way to keep my development environment consistent across machines.

This repository is the source of truth for my development environment, while the files deployed to each machine remain independent copies.

## Design Principles

A few ideas guide how this repository is organized:

- **Explicit over implicit**: Every deployed file is listed in a manifest.
- **Copy, don't symlink**: Configuration files are copied to their destinations instead of being linked.
- **Cross-platform**: The same repository works across Windows, Debian, and macOS.
- **PowerShell first**: Deployment is handled entirely with PowerShell Core.

Nothing happens by convention or directory structure. If a file is deployed, it's because it was intentionally declared in a manifest.

## Quick Start

Follow these steps in order on any new machine. All commands are run from the root of this repository, using `pwsh` (not `powershell.exe`).

1. **Clone this repository to `~/.iffiles`**. The scripts, profile, and hotkeys expect this exact path:

   ```shell
   git clone git@github.com:ifcodesdotnet/.iffiles.git ~/.iffiles
   ```

2. **Install PowerShell Core**, if you don't already have it, with the install script for your OS — see [Prerequisites](#prerequisites). Then open a `pwsh` prompt in the repository's root folder.

3. **Run `Initialize-Environment.ps1`** to install the `Environment` helper module. This is a one-time setup step; after this, `Set-Dotfiles.ps1` keeps the module up to date:

   ```powershell
   pwsh ./powershell/scripts/Initialize-Environment.ps1
   ```

4. **Run `Set-Dotfiles.ps1`** to deploy every configuration file in the repository to its correct location for your OS:

   ```powershell
   pwsh ./powershell/scripts/Set-Dotfiles.ps1
   ```

That's it your environment is provisioned. Whenever you pull new changes from this repository, redeploy them by running step 4 again. Step 3 is never needed again.

## Repository Layout

Each application has its own directory containing its configuration files and a `manifest.json` file.

```text
.
├── autohotkey/
│   ├── manifest.json
│   └── ...
├── git/
│   ├── manifest.json
│   └── ...
├── powershell/
│   ├── manifest.json
│   └── ...
└── ...
```

Some files can never be deployed, because they don't belong at a path on disk. Their directories have no `manifest.json`, so `Set-Dotfiles.ps1` skips them. They are kept here only so they're versioned with everything else.

## Manifest Format

Each manifest explicitly declares every file that should be copied, and where it goes on each supported operating system.

Example:

```json
{
    "files": [
        {
            "source": "init.lua",
            "targets": {
                "macos": {
                    "path": "~/.hammerspoon/init.lua"
                }
            }
        }
    ]
}
```

### `source`

Path to the file, relative to the directory containing the manifest.

### `targets`

An object mapping operating system name (`windows`, `macos`, `linux`) to a destination configuration. Each configuration has a `path`, where `~` is resolved to the current user's home directory.

### `requiresElevation`

An optional boolean on a destination configuration. It defaults to `false`. Elevated deployment is supported only on Linux; do not set it for Windows or macOS. On Linux, `Set-Dotfiles.ps1` uses `sudo install` to create the destination directories and copy the file with mode `0644`.

`Update-Dotfiles.ps1` copies elevated destinations back like any other file, without `sudo`, because elevated files are deployed with mode `0644` and are readable by every user. For example, [grub/manifest.json](grub/manifest.json) uses `requiresElevation` to deploy the Linux GRUB configuration.

If an OS key is omitted, that file simply isn't deployed on that OS. For example, [autohotkey/manifest.json](autohotkey/manifest.json) only declares a `windows` destination, since AutoHotkey doesn't apply to macOS or Linux.

## Prerequisites

All scripts in this repository are written for **PowerShell Core (`pwsh`)**, not Windows PowerShell (`powershell.exe`). Install it before running anything here.

[powershell/install/](powershell/install/) has a bootstrap script for each OS. Each one installs PowerShell the way Microsoft recommends, so it stays updated with the system's package manager, and is safe to rerun. Run them from the root of the repository:

- **Windows** ([windows.ps1](powershell/install/windows.ps1)): installs through winget. Run it with the built-in Windows PowerShell 5.1, since `pwsh` isn't installed yet. Requires winget ("App Installer" from the Microsoft Store).

  ```powershell
  powershell -ExecutionPolicy Bypass -File .\powershell\install\windows.ps1
  ```

- **macOS** ([macos.sh](powershell/install/macos.sh)): installs through Homebrew. Requires [Homebrew](https://brew.sh).

  ```shell
  ./powershell/install/macos.sh
  ```

- **Debian** ([debian.sh](powershell/install/debian.sh)): registers Microsoft's APT repository and installs through APT. Uses `sudo`. It works on any Debian release Microsoft publishes a repository for, and stops with an error if there isn't one for yours yet.

  ```shell
  ./powershell/install/debian.sh
  ```

Verify it's installed and on your `PATH`:

```powershell
pwsh --version
```

Run every command in this README (and every script in the repository) with `pwsh`, not `powershell.exe`.

## The `Initialize-Environment` Script

[powershell/scripts/Initialize-Environment.ps1](powershell/scripts/Initialize-Environment.ps1) installs the `Environment` PowerShell module — a small helper module (`Get-OperatingSystem`, `Resolve-HomePath`) that `Set-Dotfiles.ps1` depends on to figure out which OS it's running on and to expand `~` in destination paths.

Run it with:

```powershell
pwsh ./powershell/scripts/Initialize-Environment.ps1
```

What it does:

1. Determines your OS-specific PowerShell user module directory (see below).
2. Creates that directory if it doesn't already exist.
3. Copies [powershell/modules/Environment.psm1](powershell/modules/Environment.psm1) into it.

From that point on, the module is loaded by name (`Import-Module Environment`) like any other installed module — it is **not** loaded from the repository path.

**You must run this before running `Set-Dotfiles.ps1` for the first time**, since `Set-Dotfiles.ps1` starts with `Import-Module Environment` and will fail if the module isn't installed yet.

After that first run you don't need `Initialize-Environment.ps1` again. `Environment.psm1` is also listed in [powershell/manifest.json](powershell/manifest.json), so it is deployed like any other configuration file:

- `Set-Dotfiles.ps1` copies the latest `Environment.psm1` from the repository over the installed module.
- `Update-Dotfiles.ps1` copies the installed module back into the repository. If you edit the installed copy, the change shows up in `git diff`.

User module install location:

- **Windows**: `C:\Users\<username>\Documents\PowerShell\Modules`
- **macOS / Linux**: `~/.local/share/powershell/Modules`

## Applying the Configuration

Once the `Environment` module is installed, deploy all configurations:

```powershell
pwsh ./powershell/scripts/Set-Dotfiles.ps1
```

The deployment script:

1. Discovers every `manifest.json` in the repository.
2. Determines the current operating system.
3. Resolves user-relative paths (such as `~`).
4. Copies each configured file to its destination, creating destination folders as needed.

## Deployment Model

Configuration files are **copied**, not linked.

Once deployed, the files on the target machine are independent from the repository. This allows me to experiment with or temporarily modify deployed configurations without affecting the source files stored in Git.

When I want to update my environment from the repository, I simply run `Set-Dotfiles.ps1` again to redeploy the latest versions.

## Saving Local Changes Back to the Repository

If I edit a deployed configuration directly on a machine (for example, tweaking VS Code settings through the UI) and want to keep the change, I copy it back into the repository:

```powershell
pwsh ./powershell/scripts/Update-Dotfiles.ps1
```

[powershell/scripts/Update-Dotfiles.ps1](powershell/scripts/Update-Dotfiles.ps1) is the reverse of `Set-Dotfiles.ps1`:

1. Discovers every `manifest.json` in the repository.
2. For each file with a destination on the current operating system, copies the deployed file **back over** its `source` in the repository.
3. Skips any file that hasn't been deployed on this machine.

Because it overwrites files in the repository, I review the result with `git diff` before committing, and discard anything I don't want with `git restore`.

Like `Set-Dotfiles.ps1`, it expects the repository at `~/.iffiles` and stops with an error if it isn't there.

## Inspiration

- [alrra/dotfiles](https://github.com/alrra/dotfiles): a clean, well-organized `.gitconfig` with readable multi-line alias functions.
- [jayharris/dotfiles-windows](https://github.com/jayharris/dotfiles-windows): a PowerShell-centric approach to managing dotfiles on Windows.
- [drmohundro/dotfiles](https://github.com/drmohundro/dotfiles): uses PowerShell Core to [bootstrap](https://github.com/drmohundro/dotfiles/blob/main/install.ps1) configuration and create symlinks.
