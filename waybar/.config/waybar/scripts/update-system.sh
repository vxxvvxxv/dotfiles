#!/usr/bin/env bash
set -uo pipefail

OS=""
if [[ -f /etc/os-release ]]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  OS="${ID:-}"
fi

refresh_waybar() {
  rm -f /tmp/waybar-updates.cache
  pkill -RTMIN+11 -x waybar 2>/dev/null || true
}

trap refresh_waybar EXIT

case "$OS" in
  arch|endeavouros|cachyos|manjaro)
    echo "=== [1/2] Обновление официальных пакетов (sudo pacman -Syu) ==="
    if sudo pacman -Syu; then
      if command -v yay >/dev/null 2>&1; then
        echo ""
        echo "=== [2/2] Обновление AUR-пакетов (yay -Sua) ==="
        yay -Sua
      elif command -v paru >/dev/null 2>&1; then
        echo ""
        echo "=== [2/2] Обновление AUR-пакетов (paru -Sua) ==="
        paru -Sua
      fi
    else
      echo ""
      echo "⚠ Обновление pacman прервано или завершилось с ошибкой — этап AUR пропущен."
    fi
    ;;
  ubuntu|debian|pop|linuxmint)
    echo "=== [1/2] Обновление списков и пакетов (sudo apt update && sudo apt upgrade) ==="
    sudo apt update && sudo apt upgrade
    if command -v snap >/dev/null 2>&1 && snap list >/dev/null 2>&1; then
      echo ""
      echo "=== [2/2] Обновление snap-пакетов (sudo snap refresh) ==="
      sudo snap refresh
    fi
    ;;
  *)
    echo "Неподдерживаемая ОС: ${OS:-unknown}"
    ;;
esac

refresh_waybar
echo ""
read -rp "Готово. Нажмите Enter для закрытия окна..."
