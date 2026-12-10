#!/usr/bin/env bash
set -euo pipefail

if ! command -v rofimoji >/dev/null 2>&1; then
  notify-send -a "Emoji" -t 2500 "rofimoji не установлен" "Установите пакет rofimoji"
  exit 1
fi

selector="wofi"
if command -v fuzzel >/dev/null 2>&1; then
  pkill -x fuzzel 2>/dev/null && exit 0
  selector="fuzzel"
else
  pkill -x wofi 2>/dev/null && exit 0
fi

action="copy"
if command -v wtype >/dev/null 2>&1; then
  action="type"
fi

exec rofimoji --selector "$selector" --action "$action" --clipboarder wl-copy
