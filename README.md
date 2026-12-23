# PROJECT HELIOS

A personal Arch Linux desktop environment built around Hyprland, Gruvbox aesthetics, and reproducible configuration.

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
| Shell | Bash |
| Launcher | Rofi |
| Notifications | Mako |
| File Manager | Yazi |
| Editor | Neovim |
| Theme | Gruvbox |
| Font | JetBrainsMono Nerd Font |

## Repository Structure

    dotfiles/
    ├── config/       # Application configurations managed by GNU Stow
    ├── docs/         # Installation and project documentation
    ├── packages/     # Official repository and AUR package manifests
    ├── scripts/      # Installation and setup scripts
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
