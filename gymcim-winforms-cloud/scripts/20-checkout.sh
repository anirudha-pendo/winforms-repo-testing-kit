#!/usr/bin/env bash
# Clones the WinForms repo (or updates it) and checks out the branch under test on a throwaway
# local branch "local/linux-run-<branch>", so the Linux-only patches never touch the real branch.
set -euo pipefail
source "$(dirname "$0")/env.sh"

if [ ! -d "$GYMCIM_DIR/.git" ]; then
  git clone -q "$GYMCIM_REPO_URL" "$GYMCIM_DIR"
fi
cd "$GYMCIM_DIR"
git fetch -q origin "$GYMCIM_BRANCH"
LOCAL_BRANCH="local/linux-run-${GYMCIM_BRANCH//\//-}"
git checkout -q -f -B "$LOCAL_BRANCH" "origin/$GYMCIM_BRANCH"
echo "Checked out origin/$GYMCIM_BRANCH as $LOCAL_BRANCH at $(git rev-parse --short HEAD)."
echo "Do not push this local branch; it will carry Linux-only test patches."
