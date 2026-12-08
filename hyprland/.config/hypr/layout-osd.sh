#!/usr/bin/env bash
set -euo pipefail

sock="$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock"
last=""

socat -U - "UNIX-CONNECT:$sock" | while IFS= read -r line; do
  [[ "$line" == activelayout\>\>* ]] || continue
  layout="${line#*,}"
  [[ "$layout" == "$last" ]] && continue
  last="$layout"

  case "$layout" in
    English*) label="EN" ;;
    Russian*) label="RU" ;;
    *)        label="$layout" ;;
  esac

  if command -v swayosd-server >/dev/null 2>&1 && ! pgrep -x swayosd-server >/dev/null 2>&1; then
    nohup swayosd-server >/dev/null 2>&1 &
    sleep 0.15
  fi
  swayosd-client \
    --custom-icon input-keyboard-symbolic \
    --custom-message "$label" >/dev/null 2>&1 || true
done
