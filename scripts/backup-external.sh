#!/usr/bin/env bash
# backup-external.sh - started by backup-external.service when the backup disk is plugged in.
# Mounts the disk, runs backup.sh, always unmounts. Output goes to the systemd journal.
set -euo pipefail

MOUNTPOINT="/mnt/eksterni"

echo "Backup disk detected, mounting $MOUNTPOINT"
mount "$MOUNTPOINT"
trap 'umount "$MOUNTPOINT" && echo "Unmounted $MOUNTPOINT - safe to unplug"' EXIT

/usr/local/bin/backup.sh
echo "Backup finished successfully"
