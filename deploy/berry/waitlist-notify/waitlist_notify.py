#!/usr/bin/env python3
"""Email Snoutbook's own inbox about new Android beta sign-ups.

Play Console has no API for a tester email list, so Vortex adds each address by
hand. This sends one branded email with the new addresses and a button to the
tester page (Vortex, 2026-12-30; before that it was a quiet phone notice without
the address). It goes only to the inbox in the config, through Resend, like the
notices of new accounts.

Runs every minute as vortex: snoutbook-waitlist-notify.timer. Nothing is sent
23:00-08:00; the 08:00 run sends the night's sign-ups in one email. After
BURST emails in a day the rest go at most once an hour, because Resend's 100 a
day are shared with the sign-up and password emails.

Config, mode 600, never in the repo: ~/.config/snoutbook-ops/waitlist-notify.json
    {"to": "<inbox>", "testers_url": "https://play.google.com/console/..."}
Reads the service key and the Resend key beside it, and never prints them or an
address. State: ~/.local/state/snoutbook-waitlist-notify/state.json, the last
waitlist id told, rewritten only after an email was accepted.

    waitlist_notify.py          run once (what the timer does)
    waitlist_notify.py --dry    say how many would be sent; send and record nothing

Install (install.sh does it): this file and ai-service/app/mail/layout.py go to
~/.local/share/snoutbook-waitlist-notify/, so a checkout's branch doesn't matter.
"""

from __future__ import annotations

import datetime as dt
import json
import os
import pathlib
import sys
import time
import urllib.error
import urllib.request

HERE = pathlib.Path(__file__).resolve().parent
for _p in (HERE, HERE.parents[2] / "ai-service" / "app" / "mail"):  # installed, else the repo
    if (_p / "layout.py").exists():
        sys.path.insert(0, str(_p))
        break
import layout  # noqa: E402

URL = "https://lyjpasohztmhrnvsmomr.supabase.co/rest/v1"
RESEND_URL = "https://api.resend.com/emails"
FROM = "Snoutbook <no-reply@snoutbook.in>"
KEYS = pathlib.Path(os.environ.get("WAITLIST_KEYS", "/srv/appdata/snoutbook-ai/supabase"))
CONFIG = pathlib.Path.home() / ".config/snoutbook-ops/waitlist-notify.json"
STATE = pathlib.Path.home() / ".local/state/snoutbook-waitlist-notify/state.json"
QUIET = (23, 8)  # local hours: from 23:00 to 08:00 nothing is sent
MAX_ROWS = 25  # addresses in one email; the next run sends the rest
BURST = 10  # emails a day before the hourly limit starts
IST = dt.timezone(dt.timedelta(hours=5, minutes=30))


def compose(rows: list[dict], total: int, testers_url: str) -> layout.Email:
    """The email. ``rows`` are waitlist rows: id, email, source, created_at."""
    n = len(rows)
    who = "1 new Android tester" if n == 1 else f"{n} new Android testers"

    def note(r: dict) -> layout.Note:
        at = dt.datetime.fromisoformat(r["created_at"]).astimezone(IST)
        return layout.Note(r["email"], f"Signed up {at:%d %b, %H:%M}, from {r['source'] or 'direct'}.")

    return layout.Email(
        subject=f"{who} to add",
        preheader=f"Add {'this address' if n == 1 else 'these addresses'} to the testers in Play Console.",
        label="Android beta",
        title=f"{who}.",
        blocks=(
            layout.Para(f"Add {'this address' if n == 1 else 'these addresses'} to the tester list:"),
            *(note(r) for r in rows),
            layout.Button("Open the tester list", testers_url),
            layout.Para(
                "Then tell General it's added, and the link to join goes out. "
                f"There {'is 1 person' if total == 1 else f'are {total} people'} on the waitlist."
            ),
        ),
        why="Sent to Snoutbook's own inbox because someone joined the Android beta list.",
    )


def due(now: float, state: dict) -> bool:
    """May an email go now? Not in quiet hours, and hourly after the day's first BURST."""
    t = time.localtime(now)
    if not QUIET[1] <= t.tm_hour < QUIET[0]:
        return False
    sent = state.get("sent", 0) if state.get("day") == time.strftime("%Y-%m-%d", t) else 0
    return sent < BURST or now - state.get("last", 0) >= 3600


def fetch(key: str, after: int) -> tuple[list[dict], int]:
    """Waitlist rows after id ``after``, oldest first, and how many are on the list."""
    req = urllib.request.Request(
        f"{URL}/android_waitlist?select=id,email,source,created_at&order=id&id=gt.{int(after)}&limit={MAX_ROWS}",
        headers={"apikey": key, "Authorization": f"Bearer {key}"},
    )
    with urllib.request.urlopen(req, timeout=20) as r:
        rows = json.loads(r.read())
    if not rows:
        return [], 0
    req = urllib.request.Request(
        f"{URL}/android_waitlist?select=id",
        headers={"apikey": key, "Authorization": f"Bearer {key}", "Prefer": "count=exact", "Range": "0-0"},
    )
    with urllib.request.urlopen(req, timeout=20) as r:
        return rows, int(r.headers["Content-Range"].rsplit("/", 1)[-1])


def send(mail: layout.Email, to: str, key: str, idempotency: str) -> None:
    body = {
        "from": FROM,
        "to": [to],
        "subject": mail.subject,
        "html": layout.html(mail),
        "text": layout.text(mail),
    }
    req = urllib.request.Request(
        RESEND_URL,
        data=json.dumps(body).encode(),
        headers={
            "Authorization": f"Bearer {key}",
            "Content-Type": "application/json",
            "Idempotency-Key": idempotency,
            "User-Agent": "snoutbook-waitlist-notify",  # urllib's own is refused
        },
        method="POST",
    )
    urllib.request.urlopen(req, timeout=20).read()


def load() -> dict:
    try:
        return json.loads(STATE.read_text())
    except FileNotFoundError:
        return {}


def main(argv: list[str]) -> int:
    dry = argv == ["--dry"]
    if argv and not dry:
        print(__doc__)
        return 2
    # A broken state file stops here: starting over would send every address again.
    state, now = load(), time.time()
    if not dry and not due(now, state):
        return 0
    cfg = json.loads(CONFIG.read_text())
    rows, total = fetch((KEYS / "service-key").read_text().strip(), state.get("row", 0))
    if not rows:
        return 0
    mail = compose(rows, total, cfg["testers_url"])
    if dry:
        print(f"would send {len(rows)} (due now: {due(now, state)}): {mail.subject}")
        return 0
    first, last = rows[0]["id"], rows[-1]["id"]
    try:
        send(mail, cfg["to"], (KEYS / "resend-key").read_text().strip(), f"waitlist-new-{first}-{last}")
    except Exception as e:  # keep the state: the next run's email carries these
        code = f" {e.code}" if isinstance(e, urllib.error.HTTPError) else ""
        print(f"not sent: {type(e).__name__}{code}", file=sys.stderr)
        return 1
    day = time.strftime("%Y-%m-%d", time.localtime(now))
    state["sent"] = state.get("sent", 0) + 1 if state.get("day") == day else 1
    state["row"], state["day"], state["last"] = last, day, now
    STATE.parent.mkdir(parents=True, exist_ok=True)
    tmp = STATE.with_suffix(".tmp")
    tmp.write_text(json.dumps(state))
    tmp.replace(STATE)
    print(f"sent {len(rows)}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
