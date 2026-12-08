#!/usr/bin/env bash
# One-time machine setup: Mono (build), Wine + wine-mono (run), SQL Server 2022 for Linux (database),
# Windows font aliases, and desktop automation tools. Safe to re-run.
set -euo pipefail
source "$(dirname "$0")/env.sh"

echo "==> apt packages (mono, wine, desktop tools)"
sudo apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
  mono-complete wine64 xdotool scrot x11-utils unzip curl gnupg tmux fontconfig fonts-liberation >/dev/null

echo "==> nuget.exe"
[ -f "$HOME/nuget.exe" ] || curl -fsSL -o "$HOME/nuget.exe" https://dist.nuget.org/win-x86-commandline/latest/nuget.exe

echo "==> Wine prefix + wine-mono (Wine's .NET Framework runtime)"
WINEDEBUG=-all wineboot -i >/dev/null 2>&1 || true
if [ ! -d "$HOME/.wine/drive_c/windows/mono" ]; then
  # wine-mono must match the Wine version: Wine 9.0 (Ubuntu 24.04) needs wine-mono 8.1.0.
  # Other Wine versions: see https://gitlab.winehq.org/wine/wine/-/wikis/Wine-Mono#versions
  WINE_MONO_VERSION="${WINE_MONO_VERSION:-8.1.0}"
  curl -fsSL -o /tmp/wine-mono.msi \
    "https://dl.winehq.org/wine/wine-mono/$WINE_MONO_VERSION/wine-mono-$WINE_MONO_VERSION-x86.msi"
  WINEDEBUG=-all wine msiexec /i /tmp/wine-mono.msi /qn >/dev/null 2>&1 || true
fi
[ -d "$HOME/.wine/drive_c/windows/mono" ] || { echo "wine-mono install failed"; exit 1; }

echo "==> Windows font aliases (Segoe UI, Microsoft Sans Serif)"
mkdir -p "$HOME/.config/fontconfig/conf.d"
cp "$KIT_DIR/config/50-windows-font-aliases.conf" "$HOME/.config/fontconfig/conf.d/"
fc-cache -f >/dev/null 2>&1

echo "==> SQL Server 2022 for Linux"
if [ ! -x /opt/mssql/bin/sqlservr ]; then
  curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | sudo gpg --dearmor --yes -o /usr/share/keyrings/microsoft-prod.gpg
  # Microsoft only publishes SQL Server 2022 for Ubuntu 22.04 (jammy); it runs on 24.04 with libldap 2.5 below.
  echo "deb [arch=amd64 signed-by=/usr/share/keyrings/microsoft-prod.gpg] https://packages.microsoft.com/ubuntu/22.04/mssql-server-2022 jammy main" \
    | sudo tee /etc/apt/sources.list.d/mssql-server-2022.list >/dev/null
  echo "deb [arch=amd64 signed-by=/usr/share/keyrings/microsoft-prod.gpg] https://packages.microsoft.com/ubuntu/22.04/prod jammy main" \
    | sudo tee /etc/apt/sources.list.d/mssql-prod.list >/dev/null
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive ACCEPT_EULA=Y apt-get install -y -qq mssql-server mssql-tools18 unixodbc-dev >/dev/null
fi

if ldd /opt/mssql/bin/sqlservr | grep -q "liblber-2.5.so.0 => not found"; then
  echo "==> libldap 2.5 from Ubuntu 22.04 (SQL Server needs it; 24.04 ships 2.6)"
  echo "deb http://archive.ubuntu.com/ubuntu jammy-updates main" | sudo tee /etc/apt/sources.list.d/jammy-tmp.list >/dev/null
  sudo apt-get update -qq -o Dir::Etc::sourcelist=sources.list.d/jammy-tmp.list -o Dir::Etc::sourceparts=- -o APT::Get::List-Cleanup=0
  (cd /tmp && apt-get download libldap-2.5-0)
  sudo rm /etc/apt/sources.list.d/jammy-tmp.list
  sudo apt-get update -qq
  sudo dpkg -i /tmp/libldap-2.5-0_*.deb >/dev/null
fi
if ldd /opt/mssql/bin/sqlservr | grep -q "not found"; then
  ldd /opt/mssql/bin/sqlservr | grep "not found"; echo "SQL Server still has missing libraries"; exit 1
fi

if [ ! -f /var/opt/mssql/mssql.conf ] || ! sudo grep -q "pid" /var/opt/mssql/mssql.conf 2>/dev/null; then
  # Fails at the very end because there is no systemd; the configuration it writes is what we need.
  sudo ACCEPT_EULA=Y MSSQL_PID=Developer MSSQL_SA_PASSWORD="$SQL_SA_PASSWORD" /opt/mssql/bin/mssql-conf -n setup >/dev/null 2>&1 || true
fi

echo "Install complete."
