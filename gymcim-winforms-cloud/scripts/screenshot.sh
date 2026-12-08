#!/usr/bin/env bash
# Saves a full-resolution screenshot of the desktop display and prints its path and size.
# Image viewers that downscale it change the pixel scale: multiply what you read off a downscaled image by
# (real width / shown width) before passing coordinates to xdotool.
set -euo pipefail
source "$(dirname "$0")/env.sh"
out="${1:-/tmp/screen-$(date +%H%M%S).png}"
scrot -o "$out"
echo "$out $(xdpyinfo 2>/dev/null | awk '/dimensions/{print $2}')"
