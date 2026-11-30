# home-server

Power-efficient home file server with versioned backups to a portable offline drive.
Debian 13, Bash, systemd, udev, rsync, Samba.

**Status:** work in progress.

## Current features
- Main storage: ext4 disk mounted at `/srv/data`, shared to Windows over Samba
- `scripts/backup.sh`: rsync mirror to an external NTFS drive; deleted or changed files
  are kept in `_versions/<timestamp>/`; refuses to run if the drive is not mounted
  or lacks the `.backup-target` marker file
