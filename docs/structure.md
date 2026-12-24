# Helios Project Structure

This document explains how the Helios repository is organized.

## Root Directory

    dotfiles/
    ├── config/
    ├── docs/
    ├── packages/
    ├── scripts/
    ├── system/
    ├── wallpapers/
    └── README.md

## config/

Contains application configurations managed through GNU Stow.

Each application has its own package directory, preserving the original configuration paths.

| Package | Purpose |
|---|---|
| bash | Bash shell and Tab completion configuration |
| bat | File viewer theme |
| btop | System monitor configuration and theme |
| dolphin | File manager configuration |
| fastfetch | System information display |
| git | Git identity, defaults, delta colors, and GitHub credential helper |
| hyprland | Hyprland window manager, modules, wallpaper, lock screen, idle configuration, low battery alerts, and USB drive mounting |
| kitty | Terminal emulator configuration |
| lazygit | Git interface configuration |
| mako | Notification daemon configuration |
| mimeapps | Default application associations |
| nvim | Neovim configuration |
| rofi | Application launcher configuration, plus power, clipboard, emoji, Wi-Fi, and Bluetooth menus, and the sound and battery panels |
| starship | Shell prompt configuration |
| waybar | Status bar configuration and styling |
| yazi | Terminal file manager configuration and themes |
| zed | Zed editor configuration |

## system/

Contains configuration for system directories, which GNU Stow does not manage.

- greetd/ — Login screen: greetd configuration and the helios-greeter script that themes tuigreet.

## docs/

Contains project documentation.

- README.md — Project overview and introduction.
- installation.md — Installation instructions.
- structure.md — Repository organization.
- images/ — Screenshots used in the README.

## packages/

Contains package manifests used by the package installer.

| File | Purpose |
|---|---|
| official-repo.txt | Explicitly installed official repository packages |
| aur.txt | Explicitly installed foreign/AUR packages |

These lists are generated from the installed system using pacman queries.

## scripts/

Contains scripts for automating installation and deployment.

| Script | Purpose |
|---|---|
| install-packages.sh | Installs packages from both manifests |
| install-dotfiles.sh | Deploys configurations using GNU Stow |
| install-greeter.sh | Installs the login screen and unlocks the keyring at login (optional, needs sudo) |
| setup.sh | Runs the installation scripts in sequence |

The scripts include basic checks and confirmation prompts before making changes.

## wallpapers/

Contains wallpaper assets used by the Helios desktop environment.

Wallpapers are stored in the repository so configuration paths can reference files tracked alongside the dotfiles.

## Configuration Management

GNU Stow is used to create symbolic links from the repository into the user's home directory.

For example, the Hyprland package contains configuration files under:

    config/hyprland/.config/hypr/

Stowing the package links those files into:

    ~/.config/hypr/

This keeps the repository as the source of truth while allowing applications to use their normal configuration paths.
