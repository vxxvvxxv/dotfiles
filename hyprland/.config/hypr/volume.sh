#!/usr/bin/env bash
set -euo pipefail

# Приятный мягкий «поп» из темы Ocean (fallback: стандартная тема freedesktop на Ubuntu)
SOUND="/usr/share/sounds/ocean/stereo/audio-volume-change.oga"
if [[ ! -f "$SOUND" ]]; then
  SOUND="/usr/share/sounds/freedesktop/stereo/audio-volume-change.oga"
fi

# Автовосстановление swayosd-server, если он не запущен
if command -v swayosd-server >/dev/null 2>&1 && ! pgrep -x swayosd-server >/dev/null 2>&1; then
  nohup swayosd-server >/dev/null 2>&1 &
  sleep 0.15
fi

action="${1:-}"
play_pop=true

case "$action" in
  +*)
    num="${action#+}"
    if ! swayosd-client --output-volume "$action" --max-volume 100 >/dev/null 2>&1; then
      wpctl set-mute @DEFAULT_AUDIO_SINK@ 0 >/dev/null 2>&1 || true
      wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ "${num}%+"
    fi
    ;;
  -*)
    num="${action#-}"
    if ! swayosd-client --output-volume "$action" >/dev/null 2>&1; then
      wpctl set-volume @DEFAULT_AUDIO_SINK@ "${num}%-"
    fi
    ;;
  mute)
    if ! swayosd-client --output-volume mute-toggle >/dev/null 2>&1; then
      wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
    fi
    play_pop=false
    ;;
  mic-mute)
    if ! swayosd-client --input-volume mute-toggle >/dev/null 2>&1; then
      wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
    fi
    play_pop=false
    ;;
  *)
    echo "Usage: $0 [+N|-N|mute|mic-mute]" >&2
    exit 1
    ;;
esac

if $play_pop && [[ -f "$SOUND" ]]; then
  pkill -f "pw-play.*$(basename "$SOUND")" 2>/dev/null || true
  pw-play "$SOUND" >/dev/null 2>&1 &
fi
