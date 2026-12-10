#!/usr/bin/env bash
set -euo pipefail

entries=$(cat <<'EOF'
󰌾  Заблокировать
󰤄  Сон
󰜉  Перезагрузить
󰐥  Выключить
󰍃  Выйти из Hyprland
EOF
)

if command -v fuzzel >/dev/null 2>&1; then
  pkill -x fuzzel 2>/dev/null && exit 0
  choice="$(printf '%s\n' "$entries" | fuzzel --dmenu --prompt "Питание ❯  " --width 30 --lines 5)" || exit 0
else
  pkill -x wofi 2>/dev/null && exit 0
  choice="$(printf '%s\n' "$entries" | wofi --dmenu --insensitive --prompt "Питание" --width 320 --height 240 --cache-file /dev/null)" || exit 0
fi

case "$choice" in
  *"Заблокировать"*) exec hyprlock ;;
  *"Сон"*)           systemctl suspend ;;
  *"Перезагрузить"*) systemctl reboot ;;
  *"Выключить"*)     systemctl poweroff ;;
  *"Выйти"*)         hyprctl dispatch exit ;;
esac
