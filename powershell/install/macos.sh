#!/usr/bin/env bash

set -o errexit -o nounset -o pipefail

# Installs PowerShell on macOS.
#
# Follows Microsoft's recommended approach: install PowerShell through
# Homebrew, so it stays updated with `brew upgrade` alongside the rest of the
# system.
#
# Homebrew itself is not installed here. It is a prerequisite, so the script
# checks for it and stops with a pointer to https://brew.sh if it is missing.
#
# macOS ships bash 3.2 and BSD tools, so this script avoids bash 4+ features
# and GNU-only long options.
#
# Official documentation:
# https://learn.microsoft.com/en-us/powershell/scripting/install/install-powershell-on-macos

# Validate operating system.
if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "Error: This script requires macOS." >&2
    exit 1
fi

# Validate prerequisites.
if ! command -v brew > /dev/null 2>&1; then
    echo "Error: Homebrew is not installed or not on PATH." >&2
    echo "Install it from https://brew.sh and try again." >&2
    exit 1
fi

# Install PowerShell.
echo "Installing PowerShell..."
brew update
brew install --cask powershell

# Verify installation.
echo "PowerShell installed successfully."
pwsh --version
