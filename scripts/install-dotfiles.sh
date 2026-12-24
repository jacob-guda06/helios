#!/usr/bin/env bash

# Helios dotfiles installer.
# Deploys application configurations from the repository using GNU Stow.
# Run as a regular user, not as root.

set -euo pipefail

# Resolve the repository and config directory from this script's location.
DOTFILES_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_DIR="$DOTFILES_DIR/config"

# Packages managed by GNU Stow.
PACKAGES=(
    bash
    bat
    btop
    dolphin
    fastfetch
    git
    hyprland
    kitty
    lazygit
    mako
    mimeapps
    nvim
    rofi
    starship
    waybar
    yazi
    zed
)

# Prevent running as root because configurations belong in the user's home.
if [[ "$EUID" -eq 0 ]]; then
    echo "Error: Do not run this script as root."
    exit 1
fi

# Check that GNU Stow is installed.
if ! command -v stow >/dev/null 2>&1; then
    echo "Error: GNU Stow is not installed."
    exit 1
fi

# Check that the configuration directory exists.
if [[ ! -d "$CONFIG_DIR" ]]; then
    echo "Error: Configuration directory not found: $CONFIG_DIR"
    exit 1
fi

# Verify that every listed Stow package exists.
for package in "${PACKAGES[@]}"; do
    if [[ ! -d "$CONFIG_DIR/$package" ]]; then
        echo "Error: Stow package not found: $package"
        exit 1
    fi
done

echo "================================"
echo "       HELIOS DOTFILES SETUP"
echo "================================"
echo
echo "Repository: $DOTFILES_DIR"
echo "Target:     $HOME"
echo
echo "Packages to deploy:"
printf '  - %s\n' "${PACKAGES[@]}"
echo

# Simulate deployment first to detect conflicts without changing files.
echo "Checking for Stow conflicts..."
stow --simulate --restow --dir="$CONFIG_DIR" --target="$HOME" "${PACKAGES[@]}"

echo
echo "No Stow conflicts detected."
read -r -p "Proceed with dotfiles deployment? [y/N] " answer

if [[ ! "$answer" =~ ^[Yy]$ ]]; then
    echo "Deployment cancelled."
    exit 0
fi

# Deploy all configuration packages.
stow --restow --dir="$CONFIG_DIR" --target="$HOME" "${PACKAGES[@]}"

echo
echo "Helios dotfiles deployment complete."
