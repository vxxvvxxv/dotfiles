#!/usr/bin/env bash
set -euo pipefail

if [[ "${1:-}" == "clear" ]]; then
  cliphist wipe
  notify-send -a "Clipboard" -t 2000 "Буфер обмена очищен"
  exit 0
fi

if command -v fuzzel >/dev/null 2>&1; then
  pkill -x fuzzel 2>/dev/null && exit 0
  sel="$(cliphist list | fuzzel --dmenu --prompt "Буфер ❯  " --width 66 --lines 16)" || exit 0
else
  pkill -x wofi 2>/dev/null && exit 0
  sel="$(cliphist list | wofi --dmenu --insensitive --prompt "Буфер обмена" --width 720 --height 480 --cache-file /dev/null)" || exit 0
fi

[[ -n "$sel" ]] && printf '%s' "$sel" | cliphist decode | wl-copy
