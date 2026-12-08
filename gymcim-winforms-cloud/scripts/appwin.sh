#!/usr/bin/env bash
# Prints the geometry of the app's largest mapped window (its outer frame) as "WIDTHxHEIGHT+X+Y" in real
# screen pixels. Under Wine only top-level windows are X windows (controls are not), so click targets must be
# computed from a screenshot relative to this rectangle. Exits 1 if no app window is mapped.
set -euo pipefail
source "$(dirname "$0")/env.sh"
xwininfo -root -tree 2>/dev/null | awk '
  /"gymcim.formui.exe"/ {
    split($(NF-1), g, "[x+]"); area = g[1] * g[2]
    if (g[1] >= 300 && g[2] >= 200 && area > best) { best = area; out = g[1] "x" g[2] $NF }
  }
  END { if (out == "") exit 1; print out }'
