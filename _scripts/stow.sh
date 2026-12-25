#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

PACKAGES=(
  antigravity
  auto-brightness
  backgrounds
  darkman
  electron
  foot
  hyprcwd
  hypridle
  hyprland
  hyprlock
  hyprmocha
  hyprpaper
  hyprtheme
  kanshi
  kernel-mgr
  mpv
  nvim
  rclone
  swaync
  swayosd
  switch-theme
  waybar
  # wofi style.css is symlinked directly by hyprtheme -> ~/.local/state/hyprtheme/current/wofi.css
  zsh
)

has_symlink_ancestor() {
  local p
  p="$(dirname "$1")"
  while [ "$p" != "$HOME" ] && [ "$p" != "/" ]; do
    if [ -L "$p" ]; then
      return 0
    fi
    p="$(dirname "$p")"
  done
  return 1
}

echo "=== Applying stow ==="

# Clean broken symlinks in ~/.config/hypr (e.g. after migrating hyprland.conf -> hyprland.lua)
if [ -d "$HOME/.config/hypr" ] && [ ! -L "$HOME/.config/hypr" ]; then
  find "$HOME/.config/hypr" -maxdepth 1 -xtype l -delete
fi

for pkg in "${PACKAGES[@]}"; do
  if [ ! -d "$DOTFILES_DIR/$pkg" ]; then
    echo "-> $pkg (skipped, directory not found)"
    continue
  fi

  # Check if all files already resolve to this stow package AND stow dry-run has no conflicts
  already_linked=true
  while IFS= read -r -d '' file; do
    rel="${file#"$DOTFILES_DIR/$pkg/"}"
    target="$HOME/$rel"
    if ! [ -L "$target" ] && ! has_symlink_ancestor "$target"; then
      already_linked=false
      break
    fi
    if [ "$(readlink -f "$target" 2>/dev/null || true)" != "$(readlink -f "$file")" ]; then
      already_linked=false
      break
    fi
  done < <(find "$DOTFILES_DIR/$pkg" -type f -print0)

  if $already_linked && stow -n -d "$DOTFILES_DIR" -t "$HOME" -R "$pkg" &>/dev/null; then
    echo "-> $pkg (already linked)"
    continue
  fi

  echo "-> $pkg"

  # 1) If stow dry-run fails due to symlinks created from a relocated dotfiles path, remove those old symlinks
  if ! stow -n -d "$DOTFILES_DIR" -t "$HOME" -R "$pkg" &>/dev/null; then
    while IFS= read -r -d '' entry; do
      rel="${entry#"$DOTFILES_DIR/$pkg/"}"
      check_path="$HOME/$rel"
      while [ "$check_path" != "$HOME" ] && [ "$check_path" != "/" ]; do
        if [ -L "$check_path" ]; then
          rm -f "$check_path"
          break
        fi
        check_path="$(dirname "$check_path")"
      done
    done < <(find "$DOTFILES_DIR/$pkg" -type f -print0)
  fi

  # 2) If stow dry-run still fails, real non-symlink files/dirs exist in $HOME — back them up safely
  if ! stow -n -d "$DOTFILES_DIR" -t "$HOME" -R "$pkg" &>/dev/null; then
    BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
    if [ -d "$DOTFILES_DIR/$pkg/.config/$pkg" ] && [ -d "$HOME/.config/$pkg" ] && [ ! -L "$HOME/.config/$pkg" ]; then
      echo "   backing up existing $HOME/.config/$pkg -> $BACKUP_DIR/.config/$pkg"
      mkdir -p "$BACKUP_DIR/.config"
      mv "$HOME/.config/$pkg" "$BACKUP_DIR/.config/$pkg"
    else
      while IFS= read -r -d '' file; do
        rel="${file#"$DOTFILES_DIR/$pkg/"}"
        target="$HOME/$rel"
        if ! has_symlink_ancestor "$target" && [ -e "$target" ] && [ ! -L "$target" ]; then
          echo "   backing up existing $target -> $BACKUP_DIR/$rel"
          mkdir -p "$(dirname "$BACKUP_DIR/$rel")"
          mv "$target" "$BACKUP_DIR/$rel"
        fi
      done < <(find "$DOTFILES_DIR/$pkg" -type f -print0)
    fi
  fi

  stow -d "$DOTFILES_DIR" -t "$HOME" -R "$pkg"
done

# Ensure active desktop theme runtime files exist in ~/.local/state/hyprtheme/current/
if [ -x "$HOME/.local/bin/hyprtheme" ]; then
  "$HOME/.local/bin/hyprtheme" ensure --quiet || true
fi
