#!/usr/bin/env bash
# Builds the .NET 8 WinForms app as a self-contained win-x64 exe and runs it under Wine.
set -euo pipefail
cd "$(dirname "$0")"
export DOTNET_ROOT="${DOTNET_ROOT:-$HOME/.dotnet}"
export PATH="$DOTNET_ROOT:$PATH"
dotnet publish WinFormsDemo.csproj -c Release -o publish
WINEDEBUG=-all exec wine publish/WinFormsDemo.exe
