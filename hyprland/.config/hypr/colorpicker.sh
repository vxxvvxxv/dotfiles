#!/usr/bin/env bash
set -euo pipefail

color="$(hyprpicker -a -f hex 2>/dev/null)" || exit 0
[[ -z "$color" ]] && exit 0

notify-send -a "Hyprpicker" -t 2500 "Цвет скопирован в буфер" "$color"
