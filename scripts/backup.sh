#!/usr/bin/env bash
# backup.sh - mirror /srv/data to the external backup disk.
# Deleted or changed files are kept in _versions/<timestamp>/ on the backup disk,
# and the list of changes is written next to them to _versions/<timestamp>.log.
# Usage: backup.sh [extra rsync options, e.g. -n for a dry run]
set -euo pipefail

SRC_MOUNT="/srv/data"
DEST="${BACKUP_DEST:-/mnt/eksterni}"
MARKER=".backup-target"
STAMP="$(date +%F_%H%M%S)"

if ! mountpoint -q "$SRC_MOUNT"; then
    echo "ERROR: source $SRC_MOUNT is not mounted" >&2
    exit 1
fi
if ! mountpoint -q "$DEST"; then
    echo "ERROR: $DEST is not mounted" >&2
    exit 1
fi
if [[ ! -f "$DEST/$MARKER" ]]; then
    echo "ERROR: $DEST/$MARKER not found - is this the backup disk?" >&2
    exit 1
fi

mkdir -p "$DEST/_versions"
LOG="$DEST/_versions/$STAMP.log"
echo "Backup $STAMP: $SRC_MOUNT -> $DEST" > "$LOG"

# shellcheck disable=SC2016  # $RECYCLE.BIN is a literal Windows folder name
rsync -rt --delete \
    --backup --backup-dir="_versions/$STAMP" \
    --exclude='System Volume Information' \
    --exclude='$RECYCLE.BIN' \
    --exclude='bootTel.dat' \
    --exclude='msdownld.tmp' \
    --exclude='lost+found' \
    --exclude='_versions' \
    --exclude="$MARKER" \
    --itemize-changes --stats \
    "$@" \
    "$SRC_MOUNT/" "$DEST/" 2>&1 | tee -a "$LOG"
