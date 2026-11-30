#!/usr/bin/env bash
# notify.sh - send a push notification via ntfy.
# Usage: notify.sh <title> <message> [priority] [tags]
# Reads NTFY_URL from /etc/home-server/notify.env. Never fails the caller.
CONFIG="/etc/home-server/notify.env"

if [[ ! -r "$CONFIG" ]]; then
    echo "notify: $CONFIG not readable, skipping notification" >&2
    exit 0
fi
# shellcheck source=/dev/null
source "$CONFIG"

curl -fsS --max-time 10 \
    -H "Title: $1" \
    -H "Priority: ${3:-default}" \
    -H "Tags: ${4:-}" \
    -d "$2" "$NTFY_URL" > /dev/null \
    || echo "notify: failed to send notification" >&2
exit 0
