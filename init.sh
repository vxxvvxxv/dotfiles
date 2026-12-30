#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

OS=""
if [ -f /etc/os-release ]; then
  . /etc/os-release
  OS="$ID"
fi

case "$OS" in
  arch|ubuntu) ;;
  *)
    echo "Unsupported OS: ${OS:-unknown}"
    exit 1
    ;;
esac

step_dependencies() {
  echo ""
  echo ">>> [1/5] Установка зависимостей ($OS)"
  bash "$SCRIPT_DIR/_scripts/$OS/install.sh"
}

step_printer() {
  echo ""
  echo ">>> [2/5] Установка и настройка принтера ($OS)"
  bash "$SCRIPT_DIR/_scripts/$OS/install_printer.sh"
}

step_stow() {
  echo ""
  echo ">>> [3/5] Применение конфигов (Stow)"
  bash "$SCRIPT_DIR/_scripts/stow.sh"
}

step_zsh() {
  echo ""
  echo ">>> [4/5] Настройка Zsh ($OS)"
  bash "$SCRIPT_DIR/_scripts/$OS/setup_zsh.sh"
}

step_services_and_theme() {
  echo ""
  echo ">>> [5/5] Активация user-сервисов и обновление темы"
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
}

run_all() {
  step_dependencies
  step_printer
  step_stow
  step_zsh
  step_services_and_theme
}

usage() {
  cat <<EOF
Использование: $(basename "$0") [ПУНКТ...]

Без аргументов открывает интерактивное меню.
Можно передать номера пунктов аргументами (например: ./init.sh 0 или ./init.sh 2 3):
  0, --all   Сделать всё сразу (1 -> 2 -> 3 -> 4 -> 5)
  1          Установить зависимости и пакеты
  2          Установить и настроить принтер (CUPS + Epson L8050)
  3          Установить конфиги (Stow)
  4          Настроить Zsh
  5          Активировать user-сервисы и обновить тему
  -h, --help Показать эту справку
EOF
}

execute_choices() {
  local raw="$*"
  local tokens
  raw="${raw//,/ }"
  read -r -a tokens <<< "$raw"

  if [ ${#tokens[@]} -eq 0 ]; then
    tokens=("0")
  fi

  local t
  for t in "${tokens[@]}"; do
    case "$t" in
      q|Q|exit|quit)
        echo "Выход."
        exit 0
        ;;
      0|--all|all)
        run_all
        return 0
        ;;
      1|2|3|4|5) ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        echo "Неизвестный пункт: $t"
        return 1
        ;;
    esac
  done

  for t in "${tokens[@]}"; do
    case "$t" in
      1) step_dependencies ;;
      2) step_printer ;;
      3) step_stow ;;
      4) step_zsh ;;
      5) step_services_and_theme ;;
    esac
  done
}

if [ $# -gt 0 ]; then
  execute_choices "$@"
  exit 0
fi

if [ ! -t 0 ]; then
  run_all
  exit 0
fi

echo "=== Dotfiles Setup ($OS) ==="
echo "  0) Сделать всё сразу (по умолчанию)"
echo "  1) Установить зависимости и пакеты"
echo "  2) Установить и настроить принтер (CUPS + Epson L8050)"
echo "  3) Установить конфиги (Stow)"
echo "  4) Настроить Zsh"
echo "  5) Активировать user-сервисы и обновить тему"
echo "  q) Выход"
echo ""

while true; do
  read -r -p "Выберите пункт(ы) через пробел или запятую [0]: " CHOICE
  CHOICE="${CHOICE:-0}"
  if execute_choices "$CHOICE"; then
    break
  fi
done
