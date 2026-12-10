#!/usr/bin/env bash
set -euo pipefail

STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/dell-brightness.val"
val=""

if [[ -f "$STATE_FILE" ]] && (( $(date +%s) - $(stat -c %Y "$STATE_FILE") < 60 )); then
  val="$(tr -dc '0-9' <"$STATE_FILE" || true)"
fi

if [[ -z "$val" ]]; then
  val="$("$HOME/.config/hypr/brightness.sh" get 2>/dev/null || true)"
fi

if [[ -z "$val" || ! "$val" =~ ^[0-9]+$ ]]; then
  printf '{"text":""}\n'
  exit 0
fi

if (( val <= 33 )); then
  icon="󰃞"
elif (( val <= 66 )); then
  icon="󰃟"
else
  icon="󰃠"
fi

printf '{"text":"%s\\u2009 %s%%","tooltip":"Яркость: %s%%\\nКолесо: ±10%% · ЛКМ: автояркость"}\n' \
  "$icon" "$val" "$val"
