#!/usr/bin/env bash
# (Re)creates the Gymcim database from the repo's db_gymcim.sql, then applies test-environment fixes:
#  - Logs.LogMessage varchar(50) -> varchar(255). The app writes audit messages such as
#    "admin@ironworks.example.com (Ada) Çalışma Programı eklendi." (59 chars); with varchar(50) every audited
#    save fails with "An error occurred while updating the entries" and the Pendo track call after it never runs.
#    This is a real app bug (it also happens on Windows). Set KEEP_LOG_COLUMN=1 to reproduce it.
#  - Seeds body parts (Chest, Back, ...). The app has no screen to add them and exercises need one.
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$GYMCIM_DIR"

sql -Q "IF DB_ID('Gymcim') IS NOT NULL BEGIN ALTER DATABASE Gymcim SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE Gymcim; END" >/dev/null
sql -i db_gymcim.sql > /tmp/dbload.log 2>&1 || { cat /tmp/dbload.log; exit 1; }

if [ "${KEEP_LOG_COLUMN:-0}" != "1" ]; then
  sql -d Gymcim -Q "ALTER TABLE Logs ALTER COLUMN LogMessage varchar(255)"
  echo "Logs.LogMessage widened to varchar(255) (test-only workaround)."
fi
sql -d Gymcim -Q "SET NOCOUNT ON; IF NOT EXISTS (SELECT 1 FROM Parts) INSERT INTO Parts (PartName) VALUES ('Chest'),('Back'),('Legs'),('Shoulders'),('Arms'),('Core')"

echo "Seeded logins:"
sql -d Gymcim -h -1 -W -Q "SET NOCOUNT ON; SELECT u.UserMail + '  /  ' + u.UserPassword + '  (' + g.GymName + ')' FROM Users u JOIN Gyms g ON g.GymID = u.GymID"
