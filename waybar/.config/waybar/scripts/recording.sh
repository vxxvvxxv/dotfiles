#!/usr/bin/env bash
set -euo pipefail

if pgrep -x wf-recorder >/dev/null 2>&1; then
  echo '{"text": "󰑋 REC", "class": "recording", "tooltip": "Идёт запись экрана (клик — остановить)"}'
else
  echo '{"text": "", "class": "idle"}'
fi
