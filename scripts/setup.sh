#!/usr/bin/env bash

# Helios setup launcher.
# Runs the package installer followed by the dotfiles installer.
# Run as a regular user, not as root.

set -euo pipefail

# Resolve the scripts directory relative to this file.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_SCRIPT="$SCRIPT_DIR/install-packages.sh"
DOTFILES_SCRIPT="$SCRIPT_DIR/install-dotfiles.sh"

# Verify that both installation scripts exist.
for script in "$PACKAGE_SCRIPT" "$DOTFILES_SCRIPT"; do
    if [[ ! -f "$script" ]]; then
        echo "Error: Required script not found: $script"
        exit 1
    fi
done

echo "================================"
echo "          PROJECT HELIOS"
echo "================================"
echo
echo "Starting Helios setup..."
echo

# Install official repository and AUR packages.
echo "Step 1/2: Package installation"
bash "$PACKAGE_SCRIPT"

# Deploy application configurations.
echo
echo "Step 2/2: Dotfiles deployment"
bash "$DOTFILES_SCRIPT"

echo
echo "================================"
echo "       HELIOS SETUP COMPLETE"
echo "================================"
