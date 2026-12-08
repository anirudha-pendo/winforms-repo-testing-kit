#!/usr/bin/env python3
"""Copies every event the Pendo desktop SDK writes to its on-disk queue into a readable log
(default /tmp/pendo-events.log). The SDK deletes events from the queue once Pendo accepts them
(batches go out about every 2 minutes), so this watcher is what keeps a full record of a test session.

Usage: pendo-watch.py [log-path]        (runs until killed; 70-run.sh starts it in tmux)
"""
import glob
import json
import os
import sys
import time

base = os.path.expanduser(f"~/.wine/drive_c/users/{os.environ.get('USER', 'ubuntu')}/AppData/Local/Pendo/Desktop")
out = sys.argv[1] if len(sys.argv) > 1 else "/tmp/pendo-events.log"
seen = set()


def describe(e):
    props = dict(e.get("props") or {})
    target = props.pop("target", None)
    props.pop("load_time", None)
    when = time.strftime("%H:%M:%S", time.gmtime(e.get("browser_time", 0) / 1000))
    screen = (e.get("url") or "").split("/")[-1]
    msg = f"{when} UTC {e.get('type', ''):8} visitor={e.get('visitor_id')} account={e.get('account_id')} screen={screen}"
    if e.get("track_event_name"):
        msg += f" event={e['track_event_name']}"
    if target:
        msg += f" target={target.get('id')} ({(target.get('txt') or '').strip()[:40]})"
    if props:
        msg += f" props={json.dumps(props, ensure_ascii=False)}"
    return msg


while True:
    for path in glob.glob(os.path.join(base, "*", "queue-*.jsonl")):
        try:
            with open(path, encoding="utf-8") as f:
                lines = f.read().splitlines()
        except OSError:
            continue
        for line in lines:
            parts = line.split("\t", 2)
            if len(parts) != 3:
                continue
            try:
                e = json.loads(parts[2])
            except ValueError:
                continue
            key = (e.get("sessionId"), e.get("sequence"), e.get("browser_time"), e.get("type"))
            if key in seen:
                continue
            seen.add(key)
            with open(out, "a", encoding="utf-8") as f:
                f.write(describe(e) + "\n")
    time.sleep(0.3)
