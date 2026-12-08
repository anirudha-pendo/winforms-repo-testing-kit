#!/usr/bin/env bash
# Does every step, in order: install, start SQL Server, check out the branch, restore (with the Pendo
# .nupkg folder), patch, build, load the database, launch.
# Usage: run-all.sh [folder-with-pendo-nupkgs]   (default: the kit's pendo-nupkgs/ folder)
# Branch/repo: export GYMCIM_BRANCH / GYMCIM_REPO_URL first to test something other than the defaults in env.sh.
set -euo pipefail
dir="$(cd "$(dirname "$0")" && pwd)"
"$dir/00-install.sh"
"$dir/10-start-sql.sh"
"$dir/20-checkout.sh"
"$dir/30-restore.sh" "${1:-}"
python3 "$dir/40-patch.py"
"$dir/50-build.sh"
"$dir/60-db.sh"
"$dir/70-run.sh" --fresh
