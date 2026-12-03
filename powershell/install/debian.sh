#!/usr/bin/env bash

set -o errexit -o nounset -o pipefail

# Installs PowerShell on Debian.
#
# Follows Microsoft's recommended approach: register the Microsoft package
# repository (packages.microsoft.com) and install PowerShell through APT, so
# it stays updated alongside the rest of the system.
#
# The repository package is looked up by the Debian version in
# /etc/os-release ($VERSION_ID), as Microsoft's own install script does.
# This keeps the script working on future Debian releases without edits,
# provided Microsoft has published a repository for that release.
#
# Official documentation:
# https://learn.microsoft.com/en-us/powershell/scripting/install/install-debian

# Validate operating system.
source /etc/os-release

if [[ "$ID" != "debian" ]]; then
    echo "Error: This script requires Debian." >&2
    exit 1
fi

# Microsoft publishes one repository package per Debian release.
REPO_PACKAGE_URL="https://packages.microsoft.com/config/debian/$VERSION_ID/packages-microsoft-prod.deb"

# Install prerequisites.
echo "Installing prerequisites..."
sudo apt-get update
sudo apt-get install --yes wget ca-certificates

# Verify Microsoft publishes a repository for this Debian version. New
# Debian releases are usually added some time after they ship, so fail
# early with a clear message rather than a bare download error.
if ! wget --quiet --spider "$REPO_PACKAGE_URL"; then
    echo "Error: Microsoft does not publish a PowerShell repository for Debian $VERSION_ID yet." >&2
    echo "Check https://packages.microsoft.com/config/debian/ for supported versions." >&2
    exit 1
fi

# Create a temporary directory.
TEMP_DIR=$(mktemp --directory)
trap 'rm --recursive --force "$TEMP_DIR"' EXIT

# Download Microsoft's repository package.
echo "Downloading Microsoft repository package..."
wget --quiet \
    "$REPO_PACKAGE_URL" \
    --output-document="$TEMP_DIR/packages-microsoft-prod.deb"

# Register Microsoft's APT repository.
echo "Registering Microsoft repository..."
sudo dpkg --install "$TEMP_DIR/packages-microsoft-prod.deb"

# Install PowerShell.
echo "Installing PowerShell..."
sudo apt-get update
sudo apt-get install --yes powershell

# Verify installation.
echo "PowerShell installed successfully."
pwsh --version