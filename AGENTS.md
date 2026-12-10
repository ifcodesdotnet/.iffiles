# AGENTS.md

Instructions for AI coding agents working in this repository. [README.md](README.md) explains how the repository works. This file covers the rules for changing it.

## Two rules that always apply

1. **Every commit must follow [Conventional Commits](#commits).** No exceptions, including small or "fixup" commits. The spec is saved at [documents/conventional-commits.pdf](documents/conventional-commits.pdf).
2. **Every PowerShell function and script must be named with an [approved verb](#powershell-naming).** The list is saved at [documents/approved-verbs-for-powershell-commands.pdf](documents/approved-verbs-for-powershell-commands.pdf).

The sections below explain both rules in detail.

## What this repository is

Personal dotfiles for Windows, Debian, and macOS. Configuration files are **copied** to their destinations by PowerShell scripts, never symlinked. Every deployed file is declared in a `manifest.json`. Nothing is deployed by convention or directory structure.

- Each application has its own directory, containing its configuration files and a `manifest.json`.
- Directories without a `manifest.json` are never deployed. Don't add manifests to them.
- The repository must live at `~/.iffiles`. The dotfiles scripts, the PowerShell profile, and the AutoHotkey hotkeys all hard-code that path.
- Deployed files are independent copies. Editing the repository changes nothing on a machine until `Set-Dotfiles.ps1` runs.

## Manifests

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

- `source` is relative to the directory containing the manifest.
- `targets` maps `windows`, `macos`, and `linux` to objects containing a `path` and an optional `requiresElevation` flag. `~` means the user's home directory. Leave out an OS key to skip that OS. `requiresElevation` defaults to `false`.
- The `requiresElevation` flag is supported only for Linux deployment by `Set-Dotfiles.ps1`; elevated deployment uses `sudo install` and creates files with mode `0644`. `Update-Dotfiles.ps1` copies elevated destinations back without `sudo`, which works because they are deployed with mode `0644`.
- When you add a file that should be deployed, add its manifest entry in the same change. When you rename or move one, update its entry.
- Only add a file to a manifest if it works from its destination. A script that finds other files relative to `$PSScriptRoot` usually only works from inside the repository.
- Removing an entry doesn't delete copies already deployed, because `Set-Dotfiles.ps1` never deletes files. Say so when you remove one.
- Keep manifests valid JSON with 4-space indentation.

## Scripts

Scripts that manage the dotfiles themselves are all in `powershell/`:

- `scripts/Set-Dotfiles.ps1` copies every manifest's files from the repository to their destinations on the current OS.
- `scripts/Update-Dotfiles.ps1` does the reverse: it copies deployed files back over their sources in the repository.
- `scripts/Initialize-Environment.ps1` installs the `Environment` module, once, on a new machine. It runs from the repository only. After that, the module's own manifest entry keeps it up to date.
- `modules/Environment.psm1` exports `Get-OperatingSystem` and `Resolve-HomePath`. Both dotfiles scripts start with `Import-Module Environment`.
- `scripts/Start-AutoHotkey.ps1`, `Stop-AutoHotkey.ps1`, and `Restart-AutoHotkey.ps1` manage the AutoHotkey scripts in the Windows Startup folder.
- `install/` holds one script per OS that installs PowerShell itself.

Scripts for one application live in that application's directory, such as `grub/scripts/`. They run from the repository and aren't deployed unless their manifest lists them.

Don't run `Set-Dotfiles.ps1` or `Update-Dotfiles.ps1` unless asked. The first overwrites files on the machine, and the second overwrites files in the repository.

## PowerShell naming

Name every function and script `Verb-Noun`, using a verb from the approved list:

- **Use only approved verbs.** Check with `Get-Verb`. For example: `Get`, `Set`, `New`, `Remove`, `Update`, `Initialize`, `Resolve`, `Start`, `Stop`, `Restart`, `Test`, `Invoke`.
- **Don't use synonyms.** Always `Remove`, never `Delete` or `Eliminate`. Always `New` for creating, never `Create` or `Make`.
- **Use the verb as listed.** `Get`, not `Gets` or `Getting`.
- **Don't use the reserved verbs:** `ForEach`, `Ping`, `Sort`, `Tee`, `Where`.
- **Pick the right verb from similar pairs:**
  - `New` creates a resource. `Add` adds to an existing one. `Set` modifies an existing one, creating it if needed.
  - `Get` obtains information about a resource. `Read` opens one and extracts its contents.
  - `Invoke` runs something and waits for it. `Start` begins something that runs on its own.
  - `Find` looks for an object. `Search` creates a reference to a resource in a container.
  - Use `Test`, never `Ping`.
- **The noun is PascalCase** and names the thing the command acts on, such as `Dotfiles`, `AutoHotkey`, or `HomePath`.
- **A script file is named after the function it defines**, such as `Set-Dotfiles.ps1` defining `Set-Dotfiles`.

The only exceptions are the two functions in the profile whose names are fixed by something else: `prompt`, which PowerShell calls by name, and `touch`, which mimics the Unix command. Don't add more exceptions without asking.

## Code conventions

- **PowerShell:** target PowerShell 7 (`pwsh`). Each file in `scripts/` defines one function and calls it at the bottom.
- **Windows PowerShell exception:** `powershell/install/windows.ps1` runs under Windows PowerShell 5.1, because it installs PowerShell 7. Keep it free of 7-only syntax and variables such as `$IsWindows`.
- **Shell:** `powershell/install/macos.sh` must run on macOS's bash 3.2 with BSD tools, so no bash 4+ features and no GNU-only long options. `debian.sh` may use GNU long options. Both start with `set -o errexit -o nounset -o pipefail`.
- **AutoHotkey:** v2 syntax. `.gitattributes` forces CRLF line endings for `*.ahk`.
- **Comments:** explain why, not what, in full sentences.

## Commits

Every commit uses the [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/) format:

```text
<type>(<scope>): <description>

<body>

<footers>
```

- **Type** (required):
  - `feat`: adds or extends a configuration or script.
  - `fix`: corrects something that was broken.
  - `refactor`: restructures without changing behavior.
  - `docs`: changes documentation only.
  - `style`: formatting only.
  - `chore`: maintenance that fits none of the above.
  - `revert`: undoes earlier commits. Add a `Refs:` footer with their hashes.
- **Scope** (always used here): the directory the change is in, with these exceptions:
  - `ahk` for `autohotkey/`
  - `karabiner` for `karabiner-elements/`
  - `readme` for `README.md`
  - `agents` for `AGENTS.md` and `CLAUDE.md`
- **Description:** lowercase, imperative mood ("add", not "added" or "adds"), no trailing period.
- **Body:** one blank line after the description. Explain why the change was made and what was wrong before, not only what changed.
- **Breaking changes:** add `!` before the colon, such as `feat(powershell)!: ...`, when a change requires manual steps on existing machines. Examples are removing a manifest entry or moving a destination. Describe the steps in a `BREAKING CHANGE:` footer.
- **One change per commit.** If a change fits more than one type, split it into separate commits.

Only commit when asked.

## Documentation

`README.md` describes how the scripts and manifests behave. If a change makes it wrong, update it in the same change.
