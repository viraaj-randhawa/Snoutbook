#!/bin/bash
# Install or update the waitlist email on berry, as vortex. The config must exist first.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
to=~/.local/share/snoutbook-waitlist-notify
test -s ~/.config/snoutbook-ops/waitlist-notify.json || { echo "no config, see waitlist_notify.py" >&2; exit 1; }
install -D -m 644 "$here/waitlist_notify.py" "$to/waitlist_notify.py"
install -D -m 644 "$here/../../../ai-service/app/mail/layout.py" "$to/layout.py"
install -m 644 "$here"/snoutbook-waitlist-notify.{service,timer} ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now snoutbook-waitlist-notify.timer
