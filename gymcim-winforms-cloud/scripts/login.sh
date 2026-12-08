#!/usr/bin/env bash
# Signs in on the login form. Usage: login.sh [email] [password]
# Defaults to the Ironworks admin. Uses Tab between fields: clicking the password box does not move focus
# under Wine. Do NOT use a wrong password here: the "user not found" MetroMessageBox freezes the app under Wine.
set -euo pipefail
source "$(dirname "$0")/env.sh"
email="${1:-admin@ironworks.example.com}"
password="${2:-admin123}"

geo="$("$KIT_DIR/scripts/appwin.sh")"
read -r w h x y <<<"$(echo "$geo" | awk -F'[x+]' '{print $1, $2, $3, $4}')"
[ "$w" -lt 450 ] || { echo "Front window ($geo) is not the login form"; exit 1; }

# Offsets measured on the 372x492 login frame.
xdotool mousemove $((x + 184)) $((y + 253)) click 1
sleep 0.3
xdotool type --delay 30 "$email"
xdotool key Tab
xdotool type --delay 30 "$password"
xdotool mousemove $((x + 105)) $((y + 382)) sleep 0.2 click 1
sleep 4
echo "Front window now: $("$KIT_DIR/scripts/appwin.sh" || echo none)"
tail -3 /tmp/pendo-events.log 2>/dev/null || true
