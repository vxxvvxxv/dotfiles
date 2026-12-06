#!/usr/bin/env bash
set -euo pipefail

# Приятный мягкий «поп» из темы Ocean (fallback: стандартная тема freedesktop на Ubuntu)
SOUND="/usr/share/sounds/ocean/stereo/audio-volume-change.oga"
if [[ ! -f "$SOUND" ]]; then
  SOUND="/usr/share/sounds/freedesktop/stereo/audio-volume-change.oga"
fi

action="${1:-}"

case "$action" in
  +*)
    swayosd-client --output-volume "$action" --max-volume 100
    ;;
  -*)
    swayosd-client --output-volume "$action"
    ;;
  *)
    echo "Usage: $0 [+N|-N]" >&2
    exit 1
    ;;
esac

if [[ -f "$SOUND" ]]; then
  pkill -f "pw-play.*$(basename "$SOUND")" 2>/dev/null || true
  pw-play "$SOUND" >/dev/null 2>&1 &
fi
