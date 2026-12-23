# Helios Installation Guide

This guide explains how to install the Helios configuration on a fresh Arch Linux system.

## Requirements

- A working Arch Linux installation.
- An internet connection.
- A regular user account with sudo privileges.
- Git.
- GNU Stow.
- yay (for AUR packages).

## 1. Update the System

Update the package databases and installed packages:

    sudo pacman -Syu

## 2. Install Git and GNU Stow

    sudo pacman -S --needed git stow

## 3. Install yay

The package installer uses yay for AUR packages.

If yay is not installed, install it manually before continuing.

See the official yay repository:
https://github.com/Jguer/yay

## 4. Clone Helios

Clone the repository:

    git clone <YOUR-REPOSITORY-URL> ~/dotfiles

Replace the placeholder with the actual Git repository URL.

## 5. Review Package Manifests

Review the package lists before installation:

- packages/official-repo.txt
- packages/aur.txt

The manifests contain explicitly installed packages from the original Helios system. Review package availability and compatibility before installing them on another machine.

## 6. Run the Setup Script

From the cloned repository:

    cd ~/dotfiles
    ./scripts/setup.sh

The setup process:

1. Installs official repository packages.
2. Installs AUR packages using yay.
3. Deploys application configurations using GNU Stow.

Both installation scripts ask for confirmation before making changes.

## 7. Reboot and Verify

After installation, reboot if necessary and verify that the desktop environment and applications work correctly.

## Notes

- Helios is designed for Arch Linux.
- Existing configuration files may cause GNU Stow conflicts. Review conflicts rather than deleting files blindly.
- The package manifests reflect one machine and may require adjustments for different hardware.
- Review configuration paths and hardware-specific settings before deploying to another system.
