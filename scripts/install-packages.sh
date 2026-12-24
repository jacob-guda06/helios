#!/usr/bin/env bash

# Helios package installer.
# Installs explicitly listed official repository and AUR packages.
# Run as a regular user, not as root.

set -euo pipefail

# Resolve the repository location from this script's location.
DOTFILES_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

OFFICIAL_FILE="$DOTFILES_DIR/packages/official-repo.txt"
AUR_FILE="$DOTFILES_DIR/packages/aur.txt"

# Check required commands.
for cmd in pacman sudo; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Error: Required command '$cmd' is not installed."
        exit 1
    fi
done

# Check that both package manifests exist.
for file in "$OFFICIAL_FILE" "$AUR_FILE"; do
    if [[ ! -f "$file" ]]; then
        echo "Error: Package manifest not found: $file"
        exit 1
    fi
done

# Read package names while ignoring comments and blank lines.
mapfile -t OFFICIAL_PACKAGES < <(grep -Ev '^[[:space:]]*(#|$)' "$OFFICIAL_FILE" || true)
mapfile -t AUR_PACKAGES < <(grep -Ev '^[[:space:]]*(#|$)' "$AUR_FILE" || true)

echo "================================"
echo "       HELIOS PACKAGE SETUP"
echo "================================"
echo
echo "Official repository packages: ${#OFFICIAL_PACKAGES[@]}"
echo "AUR / foreign packages:       ${#AUR_PACKAGES[@]}"
echo

# Require yay before starting if AUR packages need installation.
# yay must run as a regular user, never through sudo.
if (( ${#AUR_PACKAGES[@]} > 0 )) && ! command -v yay >/dev/null 2>&1; then
    echo "Error: yay is required to install the AUR package list."
    echo "Install yay first, then run this script again."
    exit 1
fi

# Ask before making system changes.
read -r -p "Proceed with package installation? [y/N] " answer

if [[ ! "$answer" =~ ^[Yy]$ ]]; then
    echo "Installation cancelled."
    exit 0
fi

# Install official repository packages.
if (( ${#OFFICIAL_PACKAGES[@]} > 0 )); then
    echo
    echo "Installing official repository packages..."
    sudo pacman -S --needed "${OFFICIAL_PACKAGES[@]}"
fi

# Install AUR packages using yay as the regular user.
if (( ${#AUR_PACKAGES[@]} > 0 )); then
    echo
    echo "Installing AUR / foreign packages..."
    yay -S --needed "${AUR_PACKAGES[@]}"
fi

# TLP manages power; tlp-pd lets the battery panel switch power plans.
echo
echo "Enabling power management..."
sudo systemctl enable --now tlp.service tlp-pd.service

# paccache (from pacman-contrib) keeps the last 3 versions of each package.
echo
echo "Enabling weekly package cache cleanup..."
sudo systemctl enable --now paccache.timer

echo
echo "Helios package installation complete."
