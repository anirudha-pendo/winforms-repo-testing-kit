#!/usr/bin/env bash
# Restores NuGet packages. Pendo.Desktop* come from Pendo's public JFrog feed ($PENDO_NUGET_FEED, no sign-in);
# everything else from nuget.org. The branch's own nuget.config is not used, because -Source replaces it.
# Usage: 30-restore.sh [folder-containing-nupkgs]
#   Pass a folder of .nupkg files (for example chat uploads of an unreleased SDK build) to use those instead.
set -euo pipefail
source "$(dirname "$0")/env.sh"

cd "$GYMCIM_DIR"
# Pendo has republished builds under the same version number, and NuGet never replaces a package it already
# has, so drop any cached Pendo.Desktop* first to get the build that is on the feed now.
rm -rf packages/Pendo.Desktop* "$HOME"/.nuget/packages/pendo.desktop* "$HOME"/.local/share/NuGet/*/pendo.desktop*

PENDO_SOURCE="$PENDO_NUGET_FEED"
if [ -n "${1:-}" ]; then
  rm -rf "$PENDO_FEED_DIR" && mkdir -p "$PENDO_FEED_DIR"
  # Chat uploads get a random suffix (Pendo.Desktop.0.1.0-preview.1_9f13.nupkg); NuGet needs the plain name.
  for f in "$1"/*.nupkg; do
    [ -e "$f" ] || continue
    name="$(basename "$f" | sed -E 's/_[0-9a-zA-Z]{4}\.nupkg$/.nupkg/')"
    cp "$f" "$PENDO_FEED_DIR/$name"
  done
  ls "$PENDO_FEED_DIR"/*.nupkg >/dev/null 2>&1 || { echo "No .nupkg files in $1."; exit 1; }
  echo "Local feed: $(ls "$PENDO_FEED_DIR")"
  PENDO_SOURCE="$PENDO_FEED_DIR"
else
  echo "Pendo feed: $PENDO_NUGET_FEED"
fi

mono "$HOME/nuget.exe" restore Gymcim.sln -NonInteractive \
  -Source "$PENDO_SOURCE" -Source https://api.nuget.org/v3/index.json 2>&1 \
  | grep -vE "MSBUILD0005|xbuild tool is deprecated|^\s*$" | tail -3
# (nuget.exe first probes for msbuild and prints a harmless MSBUILD0005 error from xbuild; it then restores anyway.)

missing=0
for pkg in $(grep -ohE 'package id="[^"]+" version="[^"]+"' */packages.config | sed -E 's/package id="([^"]+)" version="([^"]+)"/\1.\2/' | sort -u); do
  [ -d "packages/$pkg" ] || { echo "MISSING package: $pkg"; missing=1; }
done
[ "$missing" = 0 ] && echo "All packages restored." || exit 1
for p in packages/Pendo.Desktop*/; do
  commit="$(unzip -p "$p"/*.nupkg '*.nuspec' 2>/dev/null | grep -oE 'commit="[0-9a-f]{12}' | cut -d'"' -f2 || true)"
  echo "  $(basename "$p")  SDK commit ${commit:-unknown}"
done
