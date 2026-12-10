#!/usr/bin/env bash
set -euo pipefail

geom="$(slurp -d 2>/dev/null)" || exit 0
[[ -z "$geom" ]] && exit 0

LANGS="eng"
if tesseract --list-langs 2>/dev/null | grep -qx "rus"; then
  LANGS="rus+eng"
fi

text="$(grim -g "$geom" - | tesseract stdin stdout -l "$LANGS" --psm 6 2>/dev/null | sed -e 's/[[:space:]]*$//' | awk 'NF {found=1} found')"

if [[ -z "$text" ]]; then
  notify-send -a "OCR" -t 2500 "OCR: текст не найден" "Попробуйте выделить более крупную область"
  exit 0
fi

printf '%s' "$text" | wl-copy
preview="$(printf '%s' "$text" | tr '\n' ' ' | cut -c1-120)"
notify-send -a "OCR" -t 3500 "Текст скопирован в буфер ($LANGS)" "$preview"
