#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

OS=""
if [ -f /etc/os-release ]; then
  . /etc/os-release
  OS="$ID"
fi

case "$OS" in
  arch)
    bash "$SCRIPT_DIR/_scripts/arch/install.sh"
    bash "$SCRIPT_DIR/_scripts/arch/setup_zsh.sh"
    ;;
  ubuntu)
    bash "$SCRIPT_DIR/_scripts/ubuntu/install.sh"
    bash "$SCRIPT_DIR/_scripts/ubuntu/setup_zsh.sh"
    ;;
  *)
    echo "Unsupported OS: $OS"; exit 1
    ;;
esac

bash "$SCRIPT_DIR/_scripts/stow.sh"

# Activate user systemd services/timers (darkman + auto-brightness + rclone-dropbox) when a user bus is active
if command -v systemctl &>/dev/null && systemctl --user show-environment &>/dev/null; then
  systemctl --user daemon-reload || true
  systemctl --user enable --now auto-brightness.timer 2>/dev/null || true
  systemctl --user enable --now rclone-dropbox.service 2>/dev/null || true
  if systemctl --user list-unit-files darkman.service &>/dev/null; then
    systemctl --user enable --now darkman.service 2>/dev/null || true
  fi
fi

# Refresh generated theme configs (waybar.css, fuzzel.ini, hypr.lua) and reload live Waybar/Hyprland if running
rm -f /tmp/waybar-updates.cache /tmp/waybar-updates.notified
if [ -x "$HOME/.local/bin/hyprtheme" ]; then
  "$HOME/.local/bin/hyprtheme" refresh || true
fi
pkill -RTMIN+11 -x waybar 2>/dev/null || true
