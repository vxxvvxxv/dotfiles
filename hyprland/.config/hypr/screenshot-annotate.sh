#!/usr/bin/env bash
set -euo pipefail

OUT_DIR="$HOME/Pictures/Screenshots"
mkdir -p "$OUT_DIR"
OUT_FILE="$OUT_DIR/screenshot-$(date +%Y%m%d-%H%M%S).png"

geom="$(slurp -d 2>/dev/null)" || exit 0
[[ -z "$geom" ]] && exit 0

if command -v satty >/dev/null 2>&1; then
  grim -g "$geom" - | satty \
    --filename - \
    --output-filename "$OUT_FILE" \
    --copy-command wl-copy \
    --early-exit
else
  grim -g "$geom" "$OUT_FILE"
  wl-copy < "$OUT_FILE"
  notify-send -a "Screenshot" -t 2500 "Скриншот сохранён и скопирован" "$OUT_FILE"
fi
