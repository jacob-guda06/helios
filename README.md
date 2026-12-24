# PROJECT HELIOS

A personal Arch Linux desktop environment built around Hyprland, Gruvbox aesthetics, and reproducible configuration.

![Helios desktop with a floating terminal running Fastfetch](docs/images/desktop.png)

## Overview

Helios is my personal Linux setup, designed to be clean, functional, consistent, and maintainable.

The project contains my application configurations, package manifests, wallpapers, and installation scripts. Its goal is to make the environment easier to maintain, recover, and reproduce on another Arch Linux installation.

## System

| Component | Configuration |
|---|---|
| OS | Arch Linux |
| Window Manager | Hyprland |
| Display Server | Wayland |
| Status Bar | Waybar |
| Terminal | Kitty |
| Shell | Bash with the Starship prompt |
| Launcher | Rofi |
| Notifications | Mako |
| File Manager | Yazi |
| Editor | Neovim |
| Theme | Gruvbox |
| Font | JetBrainsMono Nerd Font |

## Keybindings

`SUPER` is the Windows key.

| Keys | Action |
|---|---|
| `SUPER + Q` | Open the terminal (Kitty) |
| `SUPER + E` | Open the file manager (Yazi) |
| `SUPER + R` | Open the application launcher (Rofi) |
| `SUPER + SHIFT + V` | Open the clipboard history |
| `SUPER + .` | Open the emoji picker; Enter copies the emoji |
| `SUPER + Escape` | Open the power menu: lock, log out, reboot, shut down |
| `SUPER + C` | Close the active window |
| `SUPER + V` | Toggle floating for the active window |
| `SUPER + P` | Toggle pseudotiling |
| `SUPER + J` | Toggle the split direction |
| `SUPER + Arrow keys` | Move focus between windows |
| `SUPER + 1` to `0` | Switch to workspace 1 to 10 |
| `SUPER + SHIFT + 1` to `0` | Move the active window to workspace 1 to 10 |
| `SUPER + S` | Toggle the scratchpad workspace |
| `SUPER + SHIFT + S` | Move the active window to the scratchpad |
| `SUPER + Mouse wheel` | Cycle through workspaces |
| `SUPER + Left drag` | Move a window |
| `SUPER + Right drag` | Resize a window |
| `Print` | Copy a selected area to the clipboard |
| `SHIFT + Print` | Save a full screenshot to `~/Pictures/Screenshots` |
| `SUPER + SHIFT + C` | Pick a color from the screen and copy its code |
| `SUPER + M` | Exit Hyprland immediately, without confirmation |

Volume, microphone, brightness, and media keys also work. All shortcuts are defined in [keybindings.lua](config/hyprland/.config/hypr/modules/keybindings.lua).

## Repository Structure

    dotfiles/
    ├── config/       # Application configurations managed by GNU Stow
    ├── docs/         # Installation and project documentation
    ├── packages/     # Official repository and AUR package manifests
    ├── scripts/      # Installation and setup scripts
    ├── system/       # Login screen configuration
    └── wallpapers/   # Wallpapers used by Helios

## Installation

See the [Installation Guide](docs/installation.md) for instructions on setting up Helios on a fresh Arch Linux installation.

## Configuration Management

Helios uses [GNU Stow](https://www.gnu.org/software/stow/) to manage configuration symlinks.

Application configurations are stored inside `config/`, with each application maintained as a separate Stow package.

## Goals

- Maintain a consistent desktop environment.
- Keep configurations organized and documented.
- Make system setup reproducible.
- Track configuration changes with Git.
- Make future maintenance and recovery easier.

## Status

Helios is an evolving personal Linux setup. Configurations and installation procedures may change over time.
