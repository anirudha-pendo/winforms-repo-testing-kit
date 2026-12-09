# Run and test the Gymcim WinForms app (Pendo SDK branch) on a Cursor / Grok Build cloud agent

This guide is written for an AI agent on a cloud VM (Ubuntu 24.04 with a desktop on display `:1`).
It covers running the .NET Framework WinForms app
[`anirudha-pendo/Gymcim-WinForms-WebView`](https://github.com/anirudha-pendo/Gymcim-WinForms-WebView)
on Linux, on any branch, and using it to check Pendo desktop SDK events. The default branch under test is
`e2e/install-and-track-events`.

The scripts in `scripts/` do the setup. The rest of this file explains what they do, how to drive the app,
which events to expect, and what is known not to work.

---

## 0. For the human: what to send your agent

1. Start a cloud agent on **this repository**,
   [`anirudha-pendo/winforms-repo-testing-kit`](https://github.com/anirudha-pendo/winforms-repo-testing-kit).
   Ask its owner to add you as a collaborator first if it is private.
2. Nothing to upload: the Pendo SDK packages (`Pendo.Desktop`, `Pendo.Desktop.WinForms`,
   `Pendo.Desktop.WebView2`) restore from Pendo's public JFrog feed, which needs no sign-in:
   `https://pendo.jfrog.io/artifactory/api/nuget/v3/pendo-desktop-nuget-release/index.json`.
   To test an unreleased SDK build, upload its `.nupkg` files to the chat and tell the agent to use them.
3. Paste this prompt (change the branch if needed):

```text
Follow gymcim-winforms-cloud/GUIDE.md in this repo exactly.
Run the Gymcim WinForms app from https://github.com/anirudha-pendo/Gymcim-WinForms-WebView
on branch e2e/install-and-track-events, with the Pendo SDK from Pendo's JFrog feed.
When the login window is up on the desktop, sign in as the Ironworks admin and use the app to trigger
every event in the guide's event checklist. Report a table of each event: did it fire, and its properties,
taken from /tmp/pendo-events.log. Do not push anything to the Gymcim repo.
```

4. Open the **Desktop** panel in the agent view to watch. If it shows a spinner, close and reopen it.

---

## 1. How it works (read once)

| Windows piece | Replacement on the cloud VM | Why |
|---|---|---|
| Visual Studio / MSBuild | Mono `xbuild` | Builds .NET Framework 4.7.2 projects, including `.resx` files with images. The .NET 8 SDK's MSBuild cannot (`MSB3822`). |
| .NET Framework runtime | Wine 9 + **wine-mono 8.1.0** | MetroModernUI calls `user32.dll` directly (for example `ShowScrollBar`). Native Mono on Linux crashes on those calls; Wine provides them. |
| SQL Server LocalDB | SQL Server 2022 Developer for Linux on `127.0.0.1,1433`, user `sa` | LocalDB only exists on Windows. |
| Segoe UI font | Inter / Liberation Sans registered under the Windows names | MetroModernUI and the designer files ask for Segoe UI by name. |
| Pendo NuGet feed | Pendo's JFrog feed `pendo-desktop-nuget-release` (`$PENDO_NUGET_FEED` in `env.sh`), passed to `nuget restore` with `-Source` | The branch's `nuget.config` names `pendo-sdk-nuget-release`, which does not hold `Pendo.Desktop*`, so restore with the branch's own settings fails (section 6). |
| Pendo network calls | Real: events go to `https://data.pendo-dev.pendo-dev.com` | That host is reachable from the VMs. |

The Pendo SDK has no native (P/Invoke) code, so it runs unchanged under wine-mono.

The VM has **no hardware virtualization** (no `/dev/kvm`), so a Windows VM is not an option. Wine is a
compatibility layer, not an emulator, so it does not need virtualization.

---

## 2. Run it

All commands run from the repository root. Each script is safe to re-run.

```bash
cd gymcim-winforms-cloud/scripts
chmod +x *.sh *.py

# Optional: test another branch or fork
# export GYMCIM_BRANCH=novus/pendo-track-events-winforms
# export GYMCIM_REPO_URL=https://github.com/<owner>/<repo>

./run-all.sh
```

This restores the Pendo SDK from Pendo's JFrog feed and prints the SDK commit each package was built from.
Pendo has republished builds under the same version number, so the restore always deletes cached
`Pendo.Desktop*` packages first and fetches whatever is on the feed now.

To use unreleased SDK builds that the user uploaded to the chat instead (uploads land in
`~/.cursor/projects/<project>/uploads/`, with a random suffix in the file name, which the script removes):

```bash
UPLOADS=$(dirname "$(ls ~/.cursor/projects/*/uploads/Pendo.Desktop.*.nupkg | head -1)")
./run-all.sh "$UPLOADS"
```

If the uploaded version differs from `0.1.0-preview.1`, the branch's `packages.config` and `.csproj` must
reference that version too.

`run-all.sh` runs these steps in order. Run them one at a time when debugging:

| Script | What it does | Typical time |
|---|---|---|
| `00-install.sh` | apt: mono-complete, wine64, xdotool, scrot; nuget.exe; wine-mono; font aliases; SQL Server 2022 + mssql-tools18; libldap 2.5 from Ubuntu 22.04 (SQL Server needs it on 24.04) | 3 to 6 min the first time |
| `10-start-sql.sh` | Starts `sqlservr` detached (no systemd on the VM) and waits for logins | 10 to 20 s |
| `20-checkout.sh` | Clones the repo to `/agent/repos/Gymcim-WinForms-WebView` and checks out `origin/$GYMCIM_BRANCH` as the local branch `local/linux-run-<branch>` | seconds |
| `30-restore.sh [dir]` | Clears cached `Pendo.Desktop*` packages and runs `nuget restore` against Pendo's JFrog feed and nuget.org. With a folder of `.nupkg` files, uses those instead of the feed | seconds |
| `40-patch.py` | Linux-only test patches (section 3) | instant |
| `50-build.sh` | `xbuild` with two extra references (section 3) | about 10 s |
| `60-db.sh` | Drops and recreates the `Gymcim` database from `db_gymcim.sql`, widens `Logs.LogMessage`, seeds body parts, prints the logins | seconds |
| `70-run.sh --fresh` | Starts the Pendo event watcher and the app under Wine in tmux, then waits for the login window | about 15 s |

Success looks like:

```text
Built /agent/repos/Gymcim-WinForms-WebView/Gymcim.FormUI/bin/Debug/Gymcim.FormUI.exe
Pendo.Desktop.dll
Pendo.Desktop.WebView2.dll
Pendo.Desktop.WinForms.dll
...
Gymcim login window is up on :1: 372x492+774+368
10:44:06.154 Pendo Info Started: Pendo started.
```

To relaunch the app later without rebuilding, run `./70-run.sh`. Add `--fresh` to also clear the logs and
the SDK's saved queue and anonymous id. After changing code on the branch, run
`./50-build.sh && ./70-run.sh`. To start again from a clean database, run `./60-db.sh`.

### Seeded logins

| Gym | E-mail | Password | Access |
|---|---|---|---|
| Ironworks Fitness (account 1) | `admin@ironworks.example.com` | `admin123` | Full (visitor 1) |
| Ironworks Fitness (account 1) | `coach@ironworks.example.com` | `coach123` | Limited (visitor 2) |
| Peak Performance Gym (account 2) | `admin@peak.example.com` | `admin123` | Full (visitor 3) |

---

## 3. Local test patches (never push these)

`20-checkout.sh` puts the branch on a throwaway local branch. These are the only changes:

1. **`Gymcim.FormUI/App.config`**: the connection string becomes
   `server=127.0.0.1,1433; initial catalog=Gymcim; user id=sa; password=Gymcim!Local2026`.
2. **`Gymcim.FormUI/Program.cs`** (`40-patch.py`): `PendoWinForms.Initialize(key, host)` gets a third argument,
   `new PendoOptions { Diagnostics = ... }`, which appends SDK diagnostics to `$PENDO_DIAGNOSTICS_LOG`, plus an
   unhandled-exception logger that writes to `$GYMCIM_ERROR_LOG`. The branch's API key and data host are kept.
   Without these hooks, Pendo and WinForms errors only appear in a Visual Studio debugger.
3. **Build flags only** (`50-build.sh`): `AdditionalExplicitAssemblyReferences=System.Core;EntityFramework;Gymcim.Core`.
   Mono's compiler reports `CS0012` for assemblies that Roslyn lets through when they are only used indirectly.
   No project files are edited.
4. **Database only** (`60-db.sh`): `Logs.LogMessage` is widened from `varchar(50)` to `varchar(255)`, and six
   body parts are inserted. See the known bug in section 6.

On the default branch, the API key is `e9e30add-5a03-4d54-bbc3-9fdfbad91e20` and the data host is
`https://data.pendo-dev.pendo-dev.com`. Raw events for this key can be checked on the Pendo app admin page:
https://app.pendo-dev.pendo-dev.com/s/6232945718460416/admin/app/5488059650146304?tab=details

---

## 4. Driving the app

Under Wine, only top-level windows are X11 windows; the controls inside them are not. So drive the app with
screenshots and screen coordinates.

- `./screenshot.sh [path]` saves a full-resolution PNG and prints the screen size (normally `1920x1200`).
  An image viewer may show it downscaled. Multiply coordinates read off the image by
  `1920 / shown width` before passing them to xdotool.
- `./appwin.sh` prints the app's front window frame as `WxH+X+Y` in real pixels. Forms open centered but
  **move if you press the mouse on their header area** (MetroModernUI forms can be dragged from there).
  Re-read the position after every navigation.
- Click: `DISPLAY=:1 xdotool mousemove X Y sleep 0.2 click 1`. Type: `xdotool type --delay 30 "text"`.
- **Use Tab to move between text boxes.** Clicking a second text box often leaves focus in the first one.
  `Ctrl+A` does not select all in MetroTextBox; clear a field with `End` followed by repeated `BackSpace`.
- Dismiss the standard success or confirmation dialogs with `xdotool key Return`. In Yes/No delete
  confirmations, Return presses the default button (Yes). Take a screenshot to check.
- `./login.sh [email] [password]` signs in. By default it uses the Ironworks admin.

### Screen map

**Login** (frame 372x492): e-mail at frame offset (184, 253), then Tab to the password,
**Giriş Yap** (Sign in) at (105, 382), **Sıfırla** (Reset) at about (261, 382).

**Home, "Gymcim Yönetim Paneli - <gym>"** (frame about 812x427). Tile centres at these frame offsets:

| | column x ≈ 149 | column x ≈ 402 | column x ≈ 655 |
|---|---|---|---|
| row y ≈ 150 | MÜŞTERİ YÖNETİMİ (Customers) | ÇALIŞMA PROGRAMI (Schedules) | LOG KAYITLARI (Logs) |
| row y ≈ 314 | AYARLAR (Settings) | FİTNESS REHBERİ (Fitness guide, WebView2) | ÇIKIŞ YAP (Sign out) |

**List screens** (Customers, Schedules): **Ana Sayfa** (Home) link at the top left, a search box and
an add button (**Müşteri Ekle**, **Program Ekle**) at the top right, and a grid whose rows end in
**Detay** (Details), **Düzenle** (Edit), and **Sil** (Delete) cells.
The **Ana Sayfa** link on a sub-screen (for example Edit Schedule) goes back one level, not to Home.

Turkish words you will see: Kaydet = Save, Kapat = Close, Ekle = Add, Düzenle = Edit, Sil = Delete,
Ara = Search, Başarılı = Success, Hata = Error, Ad = First name, Soyad = Surname, Açıklama = Description,
Kayıt Süresi (Gün) = Membership length (days), Başlangıç Tarihi = Start date, İstatistik = Measurement,
Boy = Height, Kilo = Weight, Egzersiz = Exercise, Set Sayısı = Sets, Tekrar Sayısı = Reps,
Etkili Bölge = Body part, Egzersiz Günü = Exercise day, Yetkili = Staff user.

### Data dependencies

The seed data has gyms and users only. Work in this order:
1. Schedules → **Program Ekle**: create a schedule (name and description, each 50 characters or fewer).
2. Schedule row → **Düzenle** → **Ekle**: add an exercise (needs a body part; `60-db.sh` seeds them).
3. Customers → **Müşteri Ekle**: create a customer. It needs a schedule. The phone field has an input mask
   with a country code, so a partial number is accepted.
4. Customer row → **Düzenle**: add a measurement with **İstatistik Ekle**, then change fields and **Kaydet**.
5. Deletes last: measurement, customer, exercise, schedule.

---

## 5. Checking Pendo events

`70-run.sh` starts `pendo-watch.py` in tmux session `pendo-watch`. It copies every event from the SDK's
on-disk queue (`~/.wine/drive_c/users/$USER/AppData/Local/Pendo/Desktop/<hash>/queue-*.jsonl`) into
**`/tmp/pendo-events.log`**, one line per event:

```text
10:45:37 UTC identify visitor=1 account=1 screen=frmLogin props={"old_visitor_id": "_PENDO_T_...", "visitor_id": "1", "account_id": "1"}
10:45:37 UTC meta     visitor=1 account=1 screen=frmLogin props={"visitor": {"id": "1", "userName": "Ada", ...}, "account": {"id": "1", "gymName": "Ironworks Fitness"}, ...}
10:45:37 UTC load     visitor=1 account=1 screen=frmHome
10:23:52 UTC click    visitor=1 account=1 screen=frmCustomers target=btnAdd (Müşteri Ekle)
10:22:18 UTC track    visitor=1 account=1 screen=frmAddExercise event=exercise_saved props={"operation": "create", "ScheduleID": 1, ...}
```

- Each form is reported as a page with URL `https://gymcim.formui/<FormName>`. Clicks report the control's
  `Name` and text.
- The SDK sends batches about every 2 minutes and deletes them from the queue once Pendo accepts them. The
  watcher log keeps them. `/tmp/pendo-diag.log` shows `Started` and any `SendFailed` messages; no
  `SendFailed` means Pendo accepted the batch.
- Killing the app (as `70-run.sh` does) skips the SDK's 1-second flush at exit. Anything unsent goes out at
  the next launch.
- Use `grep track /tmp/pendo-events.log` for the track events alone.
- To confirm Pendo received the events, open the app's raw events in the Pendo admin (sign-in needed, so
  this is for the human; agents give the link):
  https://app.pendo-dev.pendo-dev.com/s/6232945718460416/admin/app/5488059650146304?tab=details
  Events appear there a few minutes after the SDK sends its batch, under the visitor and account IDs shown in
  the watcher log (`1` / `1` for the Ironworks admin).

### Event checklist for `e2e/install-and-track-events`

| Event | Screen and action | Expected properties | Verified on the VM |
|---|---|---|---|
| identify + meta | Successful sign-in | visitor `userId`, `userName`, `userMail`, `accessFlags`, `gymId`; account `gymId`, `gymName` | Yes |
| load / click | Any navigation or click | form name, control name and text | Yes |
| `login_failed` | Sign-in with a wrong password | `email_provided`, `password_provided` | Queued, but the app then freezes (section 6) |
| `customer_search_completed` | Type in the Customers search box; fires once about 750 ms after typing stops | `query_length`, `results_count` | Yes |
| `schedule_created` | Schedules → Program Ekle → Kaydet | `ScheduleID`, `description_length` | Yes (after the Logs fix) |
| `exercise_saved` | Schedule Düzenle → Ekle (or edit an exercise) → Kaydet | `operation` (create/update), `ScheduleID`, `PartID`, `ExerciseDay`, `ExerciseSet`, `ExerciseRep` | Yes |
| `exercise_deleted` | Edit Schedule → select an exercise → delete → Yes | exercise IDs | Not run yet |
| `schedule_deleted` | Schedules row → Sil → Yes | schedule IDs | Not run yet |
| `customer_created` | Customers → Müşteri Ekle → Kaydet | `ScheduleID`, `Duration`, `StarterDate` | Yes |
| `customer_updated` | Customer row → Düzenle → change → Kaydet | `CustomerID`, `ScheduleID`, `Duration`, `schedule_changed` | Yes |
| `body_measurement_saved` | Edit Customer → İstatistik Ekle → Kaydet | `operation`, `CustomerID`, `StatisticID`, `StatisticDate` | Yes |
| `body_measurement_deleted` | Edit Customer → select a measurement → delete → Yes | measurement IDs | Not run yet |
| `customer_deleted` | Customers row → Sil → Yes | `CustomerID`, `DaysLeft`, `Duration`, `ScheduleID`, `remaining_customer_count` | Not run yet |
| `staff_user_saved` | Ayarlar → add or edit a staff user → Kaydet | `operation`, ... | Not run yet |
| `staff_user_deleted` | Ayarlar → select a staff user → delete → Yes | ... | Not run yet |
| `account_details_updated` | Ayarlar → own account details → current password → Kaydet | ... | Not run yet |
| `plan_inquiry_submitted` | Fitness guide → plans page form (JavaScript, `pendo.track`) | `selected_plan` | Cannot run: WebView2 (section 6) |

Read the exact property names from the branch with:
`git -C /agent/repos/Gymcim-WinForms-WebView grep -n -A10 'PendoSdk.Track(' -- Gymcim.FormUI`

---

## 6. Known issues and limitations

1. **App bug, also happens on Windows: audit-log overflow.** `Logs.LogMessage` is `varchar(50)`, but the
   managers write messages like `admin@ironworks.example.com (Ada) Çalışma Programı eklendi.` (59 characters)
   after each save. The record is saved, the log insert fails, and the user sees
   "An error occurred while updating the entries". The `PendoSdk.Track` call after it is skipped, and a
   retry creates duplicate rows. `60-db.sh` widens the column so testing can continue. Use
   `KEEP_LOG_COLUMN=1 ./60-db.sh` to reproduce the bug.
2. **Failed login freezes the app under Wine.** The wrong-password path tracks `login_failed`, then shows a
   `MetroMessageBox`, which hangs under wine-mono. The form stops responding, so you have to relaunch
   (`./70-run.sh`). Standard `MessageBox` dialogs, which every other screen uses, work. To test
   `login_failed`, do it last, then check the log.
3. **The Fitness guide (WebView2) cannot run.** WebView2 needs the Microsoft Edge runtime, which Wine does not
   support. `PendoWebView2.Attach` and `plan_inquiry_submitted` need a real Windows machine.
4. **Dates default to 2020.** The start-date pickers on Add Customer and Add Measurement open on a 2020 date
   set in the designer, so `StarterDate` and `StatisticDate` are from 2020 unless changed, and "days left" is
   negative. This is app behaviour, not the SDK.
5. **Looks are close, not identical.** Fonts are substitutes and Wine draws some controls slightly
   differently. Use the VM for behaviour and event testing, and real Windows for pixel checks.
6. **Visitor identity.** Before sign-in, events use an anonymous id stored in the Wine profile. `--fresh`
   deletes it, so each fresh run is a new anonymous visitor.
7. **Branch bug, also happens on Windows: wrong NuGet feed.** The branch's `nuget.config` points at
   `pendo-sdk-nuget-release`, but the desktop SDK is published to `pendo-desktop-nuget-release` (the feed in
   the SDK's own README). A plain Visual Studio restore of the branch cannot find `Pendo.Desktop*`. The kit
   passes the right feed with `-Source`, so it is not affected; report it with your results.

---

## 7. Troubleshooting

| Symptom | Cause and fix |
|---|---|
| `Package 'Pendo.Desktop...' is not found` | The branch references a version that is not on the JFrog feed yet. Check with `curl -s "https://pendo.jfrog.io/artifactory/api/search/artifact?name=Pendo.Desktop*"`, or pass a folder with the right `.nupkg` files: `./30-restore.sh <folder>`. |
| `sqlservr: error while loading shared libraries: liblber-2.5.so.0` | Re-run `./00-install.sh` (it installs libldap 2.5). |
| App frozen; logs show nothing new | Usually a `MetroMessageBox` (see section 6.2) or SQL Server down. Check `./10-start-sql.sh`, then `./70-run.sh`. |
| "An error occurred while updating the entries" | The Logs column (section 6.1). Re-run `./60-db.sh` without `KEEP_LOG_COLUMN`. Other SQL errors: create an Extended Events session for `error_reported` and retry. |
| Login window never appears | `cat /tmp/gymcim.log /tmp/gymcim-errors.log`. If `~/.wine/drive_c/windows/mono` is missing, re-run `./00-install.sh`. |
| `FontFamilyNotFound` | You ran it with native `mono` instead of `wine`, or the font aliases are missing: `fc-list : family \| grep Segoe`. |
| `EntryPointNotFoundException: ShowScrollBar` | Native Mono again. Always launch with `wine` (via `70-run.sh`). |
| Desktop panel is blank or spinning | The VM display is fine (check `./screenshot.sh`). Close and reopen the Desktop panel. |
| Clicks land in the wrong place | The form moved, or the screenshot was downscaled. Re-run `./appwin.sh` and rescale. |

Useful tmux sessions: `gymcim-app` (the app), `pendo-watch` (watcher). SQL Server runs detached;
its log is `/tmp/sqlservr.log`.

---

## 8. Reporting

When asked to test a branch, report:
- the branch and commit (`git -C /agent/repos/Gymcim-WinForms-WebView log -1 --oneline`)
- the checklist table above with fired / not fired and the properties from `/tmp/pendo-events.log`
- any `SendFailed` lines from `/tmp/pendo-diag.log` and exceptions from `/tmp/gymcim-errors.log`
- app bugs found, kept separate from Linux or Wine limitations (section 6)
- the raw events link, so the human can confirm the events arrived in Pendo:
  https://app.pendo-dev.pendo-dev.com/s/6232945718460416/admin/app/5488059650146304?tab=details

Never commit or push to the Gymcim repo from this setup. The local branch carries Linux-only patches.
