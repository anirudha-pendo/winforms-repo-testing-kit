# WinForms Test Bench

A small Windows Forms app for trying out WinForms on Linux using [Mono](https://www.mono-project.com/).
It exercises common controls: menu strip, tabs, text box, combo box, check box, buttons, list box,
data grid, progress bar, timer, message boxes, and a status bar.

## Requirements

- Linux with a graphical display (X11)
- Mono: `sudo apt-get install -y mono-complete`

## Build and run

```bash
./build.sh
mono bin/WinFormsDemo.exe
```

## Notes

Mono implements the .NET Framework 4.x WinForms API, not modern .NET (6+). Controls render with
Mono's own drawing, so they look slightly different from real Windows. Use it for checking layout,
events, and logic; do final visual checks on Windows.
