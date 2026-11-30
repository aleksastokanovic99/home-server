#!/usr/bin/env bash
# prune-versions.sh - delete _versions/<timestamp> folders and their .log files
# older than KEEP_DAYS (default: 365).
set -euo pipefail

DEST="${BACKUP_DEST:-/mnt/eksterni}"
KEEP_DAYS="${KEEP_DAYS:-365}"
CUTOFF="$(date -d "-$KEEP_DAYS days" +%F)"

if ! mountpoint -q "$DEST"; then
    echo "ERROR: $DEST is not mounted" >&2
    exit 1
fi
[[ -d "$DEST/_versions" ]] || exit 0

for entry in "$DEST"/_versions/*; do
    [[ -e "$entry" ]] || continue
    name="$(basename "$entry")"
    # only touch entries named like 2026-11-30_120115 or 2026-11-30_120115.log, older than the cutoff
    if [[ "$name" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}_ && "${name:0:10}" < "$CUTOFF" ]]; then
        echo "Pruning old versions: $name"
        rm -rf -- "$entry"
    fi
done
