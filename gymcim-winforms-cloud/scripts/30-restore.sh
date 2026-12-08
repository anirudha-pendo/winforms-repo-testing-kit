#!/usr/bin/env bash
# Restores NuGet packages. Pendo.Desktop* preview packages are not on any public feed, so they are
# read from a local folder of .nupkg files: the kit's pendo-nupkgs/ folder by default, or a folder you pass
# (for example chat uploads of a newer SDK build).
# Usage: 30-restore.sh [folder-containing-nupkgs]
set -euo pipefail
source "$(dirname "$0")/env.sh"

SRC="${1:-$KIT_DIR/pendo-nupkgs}"
mkdir -p "$PENDO_FEED_DIR"
if [ -n "$SRC" ]; then
  # Chat uploads get a random suffix (Pendo.Desktop.0.1.0-preview.1_9f13.nupkg); NuGet needs the plain name.
  for f in "$SRC"/*.nupkg; do
    [ -e "$f" ] || continue
    name="$(basename "$f" | sed -E 's/_[0-9a-zA-Z]{4}\.nupkg$/.nupkg/')"
    cp "$f" "$PENDO_FEED_DIR/$name"
  done
fi
ls "$PENDO_FEED_DIR"/*.nupkg >/dev/null 2>&1 || { echo "No .nupkg files in $PENDO_FEED_DIR. Pass the upload folder."; exit 1; }
echo "Local feed: $(ls "$PENDO_FEED_DIR")"

cd "$GYMCIM_DIR"
mono "$HOME/nuget.exe" restore Gymcim.sln -NonInteractive \
  -Source "$PENDO_FEED_DIR" -Source https://api.nuget.org/v3/index.json 2>&1 \
  | grep -vE "MSBUILD0005|xbuild tool is deprecated|^\s*$" | tail -3
# (nuget.exe first probes for msbuild and prints a harmless MSBUILD0005 error from xbuild; it then restores anyway.)

missing=0
for pkg in $(grep -ohE 'package id="[^"]+" version="[^"]+"' */packages.config | sed -E 's/package id="([^"]+)" version="([^"]+)"/\1.\2/' | sort -u); do
  [ -d "packages/$pkg" ] || { echo "MISSING package: $pkg"; missing=1; }
done
[ "$missing" = 0 ] && echo "All packages restored." || exit 1
