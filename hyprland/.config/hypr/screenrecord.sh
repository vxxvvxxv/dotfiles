#!/usr/bin/env bash
set -euo pipefail

OUT_DIR="$HOME/Videos/Recordings"
STATE_FILE="/tmp/hypr-screenrecord-file"

signal_waybar() {
  pkill -RTMIN+9 -x waybar 2>/dev/null || true
}

if pgrep -x wf-recorder >/dev/null 2>&1; then
  pkill -INT -x wf-recorder 2>/dev/null || true
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    pgrep -x wf-recorder >/dev/null 2>&1 || break
    sleep 0.1
  done
  signal_waybar
  saved="$(cat "$STATE_FILE" 2>/dev/null || true)"
  rm -f "$STATE_FILE"
  if [[ -n "$saved" && -f "$saved" ]]; then
    printf '%s' "$saved" | wl-copy 2>/dev/null || true
    notify-send -a "Запись экрана" -t 4000 "Запись сохранена (путь в буфере)" "$saved"
  else
    notify-send -a "Запись экрана" -t 2500 "Запись экрана остановлена"
  fi
  exit 0
fi

mkdir -p "$OUT_DIR"
out_file="$OUT_DIR/rec-$(date +%Y%m%d-%H%M%S).mp4"

geom=""
if [[ "${1:-}" != "--full" ]]; then
  geom="$(slurp -d 2>/dev/null)" || exit 0
  [[ -z "$geom" ]] && exit 0
fi

printf '%s' "$out_file" > "$STATE_FILE"
if [[ -n "$geom" ]]; then
  wf-recorder -g "$geom" -f "$out_file" >/dev/null 2>&1 &
else
  wf-recorder -f "$out_file" >/dev/null 2>&1 &
fi

sleep 0.2
signal_waybar
notify-send -a "Запись экрана" -t 2000 "Запись началась" "Нажмите Super+R или кликните REC в Waybar для остановки"
