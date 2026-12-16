# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Stow-based dotfiles for Linux (Arch and Ubuntu). Each top-level directory (except `_scripts`) is a stow package that gets symlinked into `$HOME`.

## Key Commands

```bash
# Full setup: install packages + set shell + symlink configs
./init.sh

# Just re-link configs (no installs)
bash _scripts/stow.sh

# OS-specific install only
bash _scripts/arch/install.sh
bash _scripts/ubuntu/install.sh

# Ubuntu Hyprland 0.57+ (Lua config) + desktop ecosystem only
bash _scripts/ubuntu/install_hyprland.sh

# Switch desktop theme (GTK4 applet / Wofi / CLI)
hyprtheme gui              # or Alt + Shift + T, or click 󰏘 in Waybar
hyprtheme list
hyprtheme set <theme-id>
hyprtheme new <my-theme> --base catppuccin-mocha
```

## Architecture

- **`init.sh`** — Entry point. Detects OS via `/etc/os-release`, runs the matching `_scripts/<os>/install.sh` and `setup_zsh.sh`, then runs `stow.sh`.
- **`_scripts/stow.sh`** — Iterates over a hardcoded `PACKAGES` array, checks if symlinks are already correct, and runs `stow -R` only when needed.
- **`_scripts/arch/install.sh`** — Single `yay -S` call for all packages.
- **`_scripts/ubuntu/install.sh`** — Per-tool sections with idempotent `command -v` checks and architecture detection (`amd64`/`arm64`). Tools come from apt, GitHub releases, curl installers, or snap. Calls `install_hyprland.sh` for the desktop environment.
- **`_scripts/ubuntu/install_hyprland.sh`** — Builds Hyprland 0.57+ (with native Lua config support) and its `hypr*` libraries into `/opt/hyprland`, registers the Wayland session, and installs all Hyprland companion packages (`hyprlock`, `hypridle`, `hyprpaper`, `swaync`, `swayosd`, `darkman`, `hyprshot`, `hyprcwd`, Catppuccin & Bibata cursors, Dolphin, Breeze themes, GTK4/Libadwaita Python bindings).
- **`hyprtheme/`** — Declarative desktop theme engine (`~/.local/bin/hyprtheme`) and GTK4/Libadwaita theme switcher applet (`~/.local/bin/hyprtheme-gui`) with 10 built-in themes in `~/.config/hyprtheme/themes/*.json`. Generates live runtime configs into `~/.local/state/hyprtheme/current/` so switching themes keeps `git status` clean.
- **`rclone/`** — User `systemd` service (`rclone-dropbox.service`) + mount wrapper (`~/.local/bin/rclone-dropbox-mount`) mounting `Dropbox:` to `~/Dropbox` with `--vfs-cache-mode full` for KeePassXC on ARM64/Ubuntu (automatically skipped on Arch where native `x86_64` `dropbox` is installed).

## Adding a New Tool

- **Arch**: Add the package name to the appropriate `yay -S` block in `_scripts/arch/install.sh`.
- **Ubuntu**: Add a new section following the existing pattern: echo header, `command -v` guard, download/install, cleanup temp files. Use the `$ARCH`/`$GOARCH` variables for architecture-specific URLs.

## Adding a New Stow Package

1. Create `<package>/.config/<tool>/` (or whatever path under `$HOME` the config belongs to).
2. Add the package name to the `PACKAGES` array in `_scripts/stow.sh`.

## Reserved Keybindings (Hyprland)

- **`ALT + O`** and **`ALT + U`** are reserved for **KeePassXC** autofill — NEVER bind them in `hyprland/.config/hypr/hyprland.lua`.

## Workflow Rules

- Whenever the user proposes or requests any new feature, tool, config, script, or tweak in `dotfiles`, **always explicitly ask** whether it should also be wired into `init.sh` (including Arch & Ubuntu install scripts, `stow.sh`, systemd user services, and post-init reload steps).
