# Shared settings, sourced by every script. Override any of these by exporting them first.
export GYMCIM_REPO_URL="${GYMCIM_REPO_URL:-https://github.com/anirudha-pendo/Gymcim-WinForms-WebView}"
export GYMCIM_BRANCH="${GYMCIM_BRANCH:-e2e/install-and-track-events}"
export GYMCIM_DIR="${GYMCIM_DIR:-/agent/repos/Gymcim-WinForms-WebView}"
export PENDO_NUGET_FEED="${PENDO_NUGET_FEED:-https://pendo.jfrog.io/artifactory/api/nuget/v3/pendo-desktop-nuget-release/index.json}"
export PENDO_FEED_DIR="${PENDO_FEED_DIR:-$HOME/pendo-feed}"
export SQL_SA_PASSWORD="${SQL_SA_PASSWORD:-Gymcim!Local2026}"
export DISPLAY="${DISPLAY:-:1}"
export KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export SQLCMD=/opt/mssql-tools18/bin/sqlcmd
export WINE_PENDO_DIR="$HOME/.wine/drive_c/users/$USER/AppData/Local/Pendo/Desktop"

tmux_bg() {
  # tmux_bg <session-name> <command>: (re)start a detached tmux session running the command.
  local name="$1"; shift
  tmux kill-session -t "$name" 2>/dev/null || true
  tmux -f /exec-daemon/tmux.portal.conf new-session -d -s "$name" "$*" 2>/dev/null \
    || tmux new-session -d -s "$name" "$*"
}

sql() { "$SQLCMD" -S 127.0.0.1 -U sa -P "$SQL_SA_PASSWORD" -C "$@"; }
