#!/usr/bin/env bash
# backup-external.sh - started by backup-external.service when the backup disk is plugged in.
# Mounts the disk, runs backup.sh, always unmounts, and sends a push notification with the result.
set -euo pipefail

MOUNTPOINT="/mnt/eksterni"
NOTIFY="/usr/local/bin/notify.sh"

on_exit() {
    local rc=$?
    local unmounted=1
    if mountpoint -q "$MOUNTPOINT"; then
        if umount "$MOUNTPOINT"; then
            echo "Unmounted $MOUNTPOINT"
        else
            unmounted=0
        fi
    fi

    if [[ $rc -eq 0 && $unmounted -eq 1 ]]; then
        echo "Backup finished successfully - safe to unplug"
        "$NOTIFY" "Backup finished" "Backup completed successfully. Safe to unplug the disk." default white_check_mark
    elif [[ $unmounted -eq 0 ]]; then
        echo "ERROR: could not unmount $MOUNTPOINT" >&2
        "$NOTIFY" "Backup: DO NOT UNPLUG" "Disk could not be unmounted. Check: journalctl -u backup-external" urgent warning
    else
        echo "ERROR: backup failed with exit code $rc" >&2
        "$NOTIFY" "Backup FAILED" "Backup failed (exit code $rc). Check: journalctl -u backup-external" urgent warning
    fi
    exit "$rc"
}
trap on_exit EXIT

echo "Backup disk detected, mounting $MOUNTPOINT"
"$NOTIFY" "Backup started" "Backup disk detected, backup is running..." low floppy_disk
mount "$MOUNTPOINT"
/usr/local/bin/backup.sh
/usr/local/bin/restore-test.sh 20
/usr/local/bin/prune-versions.sh
