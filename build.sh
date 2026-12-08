#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p bin
mcs -target:winexe -out:bin/WinFormsDemo.exe \
  -r:System.Windows.Forms.dll -r:System.Drawing.dll \
  src/Program.cs
echo "Built bin/WinFormsDemo.exe"
