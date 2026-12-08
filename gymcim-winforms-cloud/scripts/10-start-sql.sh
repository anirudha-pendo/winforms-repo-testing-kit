#!/usr/bin/env bash
# Starts SQL Server in the background (no systemd on cloud agents) and waits until it accepts logins.
set -euo pipefail
source "$(dirname "$0")/env.sh"

if sql -Q "SELECT 1" >/dev/null 2>&1; then
  echo "SQL Server already running."
  exit 0
fi

# setsid + nohup: the server must survive the shell/tmux session that started it.
sudo -u mssql setsid nohup env ACCEPT_EULA=Y MSSQL_PID=Developer MSSQL_SA_PASSWORD="$SQL_SA_PASSWORD" \
  /opt/mssql/bin/sqlservr > /tmp/sqlservr.log 2>&1 < /dev/null &

for _ in $(seq 1 60); do
  if sql -Q "SELECT 1" >/dev/null 2>&1; then
    echo "SQL Server is ready."
    exit 0
  fi
  sleep 2
done
echo "SQL Server did not start. Last log lines:"; tail -20 /tmp/sqlservr.log; exit 1
