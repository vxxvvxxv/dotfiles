#!/usr/bin/env bash
set -euo pipefail

STATE_FILE="/tmp/hyprsunset-manual-warm"
WARM_TEMP="${2:-4200}"
TV_OUTPUT="HDMI-A-5"
action="${1:-toggle}"

if ! command -v hyprsunset >/dev/null 2>&1; then
  if [[ "$action" != "sync" ]]; then
    notify-send -a "Hyprsunset" -t 2500 "hyprsunset не установлен" "Установите пакет hyprsunset"
    exit 1
  fi
  exit 0
fi

if [[ "$action" == "sync" ]]; then
  if hyprctl monitors -j 2>/dev/null | grep -Eq "\"name\":[[:space:]]*\"${TV_OUTPUT}\""; then
    if pgrep -x hyprsunset >/dev/null 2>&1; then
      hyprctl hyprsunset identity >/dev/null 2>&1 || true
      sleep 0.1
      pkill -x hyprsunset >/dev/null 2>&1 || true
    fi
    rm -f "$STATE_FILE"
  else
    if ! pgrep -x hyprsunset >/dev/null 2>&1; then
      hyprsunset >/dev/null 2>&1 &
    fi
  fi
  exit 0
fi

if ! pgrep -x hyprsunset >/dev/null 2>&1; then
  hyprsunset >/dev/null 2>&1 &
  sleep 0.3
fi

case "$action" in
  on|warm)
    hyprctl hyprsunset temperature "$WARM_TEMP" >/dev/null 2>&1 || true
    echo "$WARM_TEMP" > "$STATE_FILE"
    notify-send -a "Ночной свет" -t 2000 "Тёплый режим включён (${WARM_TEMP}K)"
    ;;
  off|identity)
    hyprctl hyprsunset identity >/dev/null 2>&1 || true
    rm -f "$STATE_FILE"
    notify-send -a "Ночной свет" -t 2000 "Тёплый режим выключен (6500K)"
    ;;
  toggle)
    if [[ -f "$STATE_FILE" ]]; then
      hyprctl hyprsunset identity >/dev/null 2>&1 || true
      rm -f "$STATE_FILE"
      notify-send -a "Ночной свет" -t 2000 "Тёплый режим выключен (6500K)"
    else
      hyprctl hyprsunset temperature "$WARM_TEMP" >/dev/null 2>&1 || true
      echo "$WARM_TEMP" > "$STATE_FILE"
      notify-send -a "Ночной свет" -t 2000 "Тёплый режим включён (${WARM_TEMP}K)"
    fi
    ;;
esac
