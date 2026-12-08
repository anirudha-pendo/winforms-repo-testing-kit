# WinForms on Linux cloud agents

This repo has two parts:

- **[`gymcim-winforms-cloud/`](gymcim-winforms-cloud/GUIDE.md)**: a guide and scripts for running the
  Gymcim .NET Framework WinForms app (any branch, including the Pendo desktop SDK branches) on a
  Cursor / Grok Build cloud agent with Wine, wine-mono and SQL Server for Linux, and for checking the Pendo
  events it sends. Start with [`GUIDE.md`](gymcim-winforms-cloud/GUIDE.md). To start a new agent, paste
  the prompt in [`init-prompt.md`](init-prompt.md).
- **WinForms Test Bench** (below): a small sample app used to check that WinForms runs at all.

## WinForms Test Bench

A small Windows Forms app for trying out WinForms on Linux. It exercises common controls: menu strip,
tabs, text box, combo box, check box, buttons, list box, data grid, progress bar, timer, message boxes,
and a status bar.

The same `src/Program.cs` runs two ways:

| Runtime | How | Notes |
|---|---|---|
| .NET 8 (modern WinForms) | Self-contained `win-x64` build run under Wine | Real Microsoft WinForms code, so behavior matches Windows closely |
| Mono (.NET Framework 4.x) | Native Linux build | Mono's own WinForms reimplementation; older API, looks different |

## Modern WinForms (.NET 8) under Wine

Requirements:

- Linux with an X11 display
- Wine 9+: `sudo apt-get install -y wine64`
- The official .NET 8 SDK from Microsoft (distro source-built SDKs omit the Windows Desktop targets):
  ```bash
  curl -sSL https://dot.net/v1/dotnet-install.sh | bash -s -- --channel 8.0 --install-dir ~/.dotnet
  ```

Run:

```bash
./run-wine.sh
```

This publishes `publish/WinFormsDemo.exe` with the .NET runtime bundled, so nothing needs installing
inside Wine. To test another modern WinForms project the same way, publish it with
`-r win-x64 --self-contained -p:EnableWindowsTargeting=true` and run the exe with `wine`.

Wine does not support WebView2, so apps that embed it will fail on those screens.

## Mono (.NET Framework 4.x)

```bash
sudo apt-get install -y mono-complete
./build.sh
mono bin/WinFormsDemo.exe
```
