#!/usr/bin/env bash
set -euo pipefail

# Универсальное управление яркостью:
# - на ноутбуке (есть /sys/class/backlight/*) — через brightnessctl;
# - на десктопе — внешний монитор Dell U3223QE через ddcutil (по серийному номеру).
SERIAL="H6S7FH3"
DDC_OPTS=(--sn "$SERIAL" --noverify --sleep-multiplier 0.1)
RUNTIME="${XDG_RUNTIME_DIR:-/tmp}"
LOCK_FILE="$RUNTIME/dell-brightness.lock"
STATE_FILE="$RUNTIME/dell-brightness.val"
MANUAL_FILE="$RUNTIME/dell-brightness.manual"

HAS_BACKLIGHT=false
if compgen -G "/sys/class/backlight/*" >/dev/null && command -v brightnessctl >/dev/null 2>&1; then
  HAS_BACKLIGHT=true
fi

action="${1:-get}"

exec 9>"$LOCK_FILE"
flock -w 5 -x 9 || exit 0

get_current() {
  if $HAS_BACKLIGHT; then
    local cur
    cur="$(brightnessctl -m 2>/dev/null | awk -F, 'NR==1 {gsub(/%/, "", $4); print $4+0}')"
    if [[ -n "$cur" ]]; then
      printf '%s\n' "$cur" >"$STATE_FILE"
      printf '%s\n' "$cur"
    fi
    return
  fi

  if [[ -f "$STATE_FILE" ]] && (( $(date +%s) - $(stat -c %Y "$STATE_FILE") < 10 )); then
    cat "$STATE_FILE"
    return
  fi
  local out cur
  out="$(ddcutil "${DDC_OPTS[@]}" getvcp 10 2>/dev/null || true)"
  cur="$(awk -F'current value =[[:space:]]*' 'NF>1 {split($2, a, ","); print a[1]+0}' <<<"$out")"
  if [[ -n "$cur" ]]; then
    printf '%s\n' "$cur" >"$STATE_FILE"
    printf '%s\n' "$cur"
  fi
}

set_brightness() {
  local val="$1"
  local notify="${2:-yes}"
  if $HAS_BACKLIGHT; then
    (( val < 2 )) && val=2
    brightnessctl -q set "${val}%" >/dev/null 2>&1
  else
    ddcutil "${DDC_OPTS[@]}" setvcp 10 "$val" >/dev/null 2>&1
  fi
  printf '%s\n' "$val" >"$STATE_FILE"
  pkill -RTMIN+8 waybar 2>/dev/null || true
  if [[ "$notify" == "yes" ]]; then
    date +%s >"$MANUAL_FILE"
    if command -v swayosd-server >/dev/null 2>&1 && ! pgrep -x swayosd-server >/dev/null 2>&1; then
      nohup swayosd-server >/dev/null 2>&1 9>&- &
      sleep 0.15
    fi
    local prog
    prog="$(LC_ALL=C awk -v v="$val" 'BEGIN {printf "%.2f", v / 100}')"
    swayosd-client \
      --custom-icon display-brightness-symbolic \
      --custom-progress "$prog" \
      --custom-progress-text "${val}%" >/dev/null 2>&1 || true
  fi
}

case "$action" in
  get)
    get_current
    ;;
  --auto)
    next="${2:-}"
    if [[ ! "$next" =~ ^([0-9]|[0-9][0-9]|100)$ ]]; then
      echo "Usage: $0 --auto <0..100>" >&2
      exit 1
    fi
    cur="$(get_current || true)"
    [[ -z "$cur" ]] && exit 0
    diff=$(( next - cur ))
    (( diff < 0 )) && diff=$(( -diff ))
    if (( diff <= 2 )); then
      exit 0
    fi
    set_brightness "$next" no
    ;;
  --auto-osd)
    next="${2:-}"
    if [[ ! "$next" =~ ^([0-9]|[0-9][0-9]|100)$ ]]; then
      echo "Usage: $0 --auto-osd <0..100>" >&2
      exit 1
    fi
    rm -f "$MANUAL_FILE"
    cur="$(get_current || true)"
    if [[ -z "$cur" ]] || (( cur != next )); then
      set_brightness "$next" no
    fi
    prog="$(LC_ALL=C awk -v v="$next" 'BEGIN {printf "%.2f", v / 100}')"
    swayosd-client \
      --custom-icon display-brightness-symbolic \
      --custom-progress "$prog" \
      --custom-progress-text "${next}% (авто)" >/dev/null 2>&1 || true
    ;;
  +[0-9]*|-[0-9]*)
    cur="$(get_current)"
    [[ -z "$cur" ]] && exit 1
    delta="$action"
    next=$(( cur + delta ))
    (( next < 0 )) && next=0
    (( next > 100 )) && next=100
    set_brightness "$next" yes
    ;;
  [0-9]|[0-9][0-9]|100)
    set_brightness "$action" yes
    ;;
  *)
    echo "Usage: $0 [get|+N|-N|0..100|--auto 0..100]" >&2
    exit 1
    ;;
esac
