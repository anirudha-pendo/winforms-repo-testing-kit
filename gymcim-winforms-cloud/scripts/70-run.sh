#!/usr/bin/env bash
# Launches the built app under Wine on the desktop display, plus the Pendo event watcher.
# Logs:
#   /tmp/pendo-events.log  every Pendo event (page loads, clicks, identify, track) as it is queued
#   /tmp/pendo-diag.log    Pendo SDK diagnostics (Started, SendFailed, ...)
#   /tmp/gymcim-errors.log unhandled .NET exceptions from the app
#   /tmp/gymcim.log        Wine/stdout output
# Usage: 70-run.sh [--fresh]   --fresh also clears the logs and the SDK's queue/identity (new anonymous visitor)
set -euo pipefail
source "$(dirname "$0")/env.sh"

tmux kill-session -t gymcim-app 2>/dev/null || true
pkill -f Gymcim.FormUI.exe 2>/dev/null || true
sleep 1

if [ "${1:-}" = "--fresh" ]; then
  rm -f /tmp/pendo-events.log /tmp/pendo-diag.log /tmp/gymcim-errors.log
  rm -rf "$WINE_PENDO_DIR"
fi

tmux_bg pendo-watch "python3 '$KIT_DIR/scripts/pendo-watch.py' /tmp/pendo-events.log"

OUT="$GYMCIM_DIR/Gymcim.FormUI/bin/Debug"
tmux_bg gymcim-app "cd '$OUT' && DISPLAY=$DISPLAY WINEDEBUG=-all PENDO_DIAGNOSTICS_LOG='Z:\\tmp\\pendo-diag.log' GYMCIM_ERROR_LOG='Z:\\tmp\\gymcim-errors.log' wine Gymcim.FormUI.exe > /tmp/gymcim.log 2>&1"

for _ in $(seq 1 30); do
  sleep 1
  if "$KIT_DIR/scripts/appwin.sh" >/dev/null 2>&1; then
    echo "Gymcim login window is up on $DISPLAY: $("$KIT_DIR/scripts/appwin.sh")"
    cat /tmp/pendo-diag.log 2>/dev/null || true
    exit 0
  fi
done
echo "Login window not detected after 30s. Check /tmp/gymcim.log and /tmp/gymcim-errors.log."
exit 1
