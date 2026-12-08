#!/usr/bin/env python3
"""Applies the Linux-only test patches to the checked-out WinForms repo (idempotent):

1. App.config: LocalDB (Windows-only) -> SQL Server for Linux on 127.0.0.1 with SQL auth.
2. Program.cs: adds a Pendo Diagnostics hook (to the file in PENDO_DIAGNOSTICS_LOG) and an
   unhandled-exception logger (to GYMCIM_ERROR_LOG). Without these, Pendo and WinForms errors are invisible
   because nothing is attached as a debugger. The API key and data host on the branch are kept as they are.
"""
import os
import re
import sys

repo = os.environ.get("GYMCIM_DIR", "/agent/repos/Gymcim-WinForms-WebView")
password = os.environ.get("SQL_SA_PASSWORD", "Gymcim!Local2026")
marker = "GYMCIM_ERROR_LOG"

app_config = os.path.join(repo, "Gymcim.FormUI", "App.config")
program_cs = os.path.join(repo, "Gymcim.FormUI", "Program.cs")


def read(path):
    with open(path, encoding="utf-8-sig") as f:
        return f.read()


def write(path, text):
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


config = read(app_config)
new_conn = f'connectionString="server=127.0.0.1,1433; initial catalog=Gymcim; user id=sa; password={password}"'
config, n = re.subn(r'(<add\s+name="GymcimContext"[^>]*?)connectionString="[^"]*"', r"\1" + new_conn, config, flags=re.S)
if n != 1:
    sys.exit("App.config: GymcimContext connection string not found")
write(app_config, config)
print("App.config: connection string -> 127.0.0.1,1433 (sa)")

program = read(program_cs)
if marker in program:
    print("Program.cs: already patched")
    sys.exit(0)

error_hook = """var errorLog = Environment.GetEnvironmentVariable("GYMCIM_ERROR_LOG");
            if (!string.IsNullOrEmpty(errorLog))
            {
                Application.SetUnhandledExceptionMode(UnhandledExceptionMode.CatchException);
                Application.ThreadException += (s, e) => System.IO.File.AppendAllText(errorLog, DateTime.UtcNow.ToString("HH:mm:ss.fff") + " " + e.Exception + Environment.NewLine);
                AppDomain.CurrentDomain.UnhandledException += (s, e) => System.IO.File.AppendAllText(errorLog, DateTime.UtcNow.ToString("HH:mm:ss.fff") + " " + e.ExceptionObject + Environment.NewLine);
            }
            """

init = re.search(r'PendoWinForms\.Initialize\(\s*("[^"]*")\s*,\s*("[^"]*")\s*\)\s*;', program)
if init:
    replacement = error_hook + """var pendoLog = Environment.GetEnvironmentVariable("PENDO_DIAGNOSTICS_LOG");
            PendoWinForms.Initialize(%s, %s, new Pendo.Desktop.PendoOptions
            {
                Diagnostics = d =>
                {
                    if (string.IsNullOrEmpty(pendoLog)) return;
                    try
                    {
                        System.IO.File.AppendAllText(pendoLog, DateTime.UtcNow.ToString("HH:mm:ss.fff") + " Pendo " + d.Level + " " + d.Code + ": " + d.Message + Environment.NewLine);
                    }
                    catch { }
                }
            });""" % (init.group(1), init.group(2))
    program = program[: init.start()] + replacement + program[init.end():]
    print(f"Program.cs: Pendo diagnostics hook added (key {init.group(1)}, host {init.group(2)})")
else:
    run = re.search(r"Application\.Run\(", program)
    if not run:
        sys.exit("Program.cs: Application.Run not found")
    program = program[: run.start()] + error_hook + program[run.start():]
    print("Program.cs: no 2-argument PendoWinForms.Initialize found; only the error logger was added")

write(program_cs, program)
