#!/usr/bin/env bash
# idle-shutdown.sh - power off the server after IDLE_MINUTES without activity.
# Run every 5 minutes by idle-shutdown.timer.
# Activity = SSH login, running backup, mounted backup disk, files (not folders) open on Samba,
# or read/write I/O on the data disk since the previous check.
set -euo pipefail

IDLE_MINUTES="${IDLE_MINUTES:-30}"
DATA_MOUNT="/srv/data"
BACKUP_MOUNT="/mnt/eksterni"
STATE_DIR="/run/idle-shutdown"     # tmpfs: reset on every boot
mkdir -p "$STATE_DIR"

# True if a regular file is open over Samba. Open folders are ignored:
# Windows Explorer keeps a handle on every folder window it shows.
samba_open_files() {
    local path
    while IFS= read -r path; do
        [[ -d "$path" ]] || return 0
    done < <(smbstatus -L 2>/dev/null |
        awk '/^[0-9]/ { name = $8; for (i = 9; i <= NF - 5; i++) name = name " " $i; print $7 "/" name }')
    return 1
}

now=$(date +%s)
reason=""

if [[ -n "$(who)" ]]; then
    reason="SSH session"
elif [[ "$(systemctl is-active backup-external.service || true)" == "activating" ]]; then
    reason="backup running"
elif mountpoint -q "$BACKUP_MOUNT"; then
    reason="backup disk mounted"
elif samba_open_files; then
    reason="files open on Samba"
fi

# Sectors read + written on the data disk (fields 3 and 7 of /sys/block/<disk>/stat)
disk=$(lsblk -no PKNAME "$(findmnt -no SOURCE "$DATA_MOUNT")")
io_now=$(awk '{print $3 + $7}' "/sys/block/$disk/stat")
io_last=$(cat "$STATE_DIR/io" 2>/dev/null || echo "$io_now")
echo "$io_now" > "$STATE_DIR/io"
if [[ -z "$reason" && "$io_now" != "$io_last" ]]; then
    reason="disk I/O on $DATA_MOUNT"
fi

if [[ -n "$reason" || ! -f "$STATE_DIR/last_active" ]]; then
    echo "$now" > "$STATE_DIR/last_active"
    echo "Active: ${reason:-first check after boot}"
    exit 0
fi

idle=$(( (now - $(cat "$STATE_DIR/last_active")) / 60 ))
echo "Idle for $idle min (limit $IDLE_MINUTES)"
if (( idle >= IDLE_MINUTES )); then
    /usr/local/bin/notify.sh "Server shutting down" "No activity for $idle minutes." low zzz
    systemctl poweroff
fi
