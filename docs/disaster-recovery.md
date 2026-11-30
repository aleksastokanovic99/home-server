# Disaster recovery

What to do when something fails. Data lives on two disks:
- **Disk A** (internal, ext4, `/srv/data`) - main copy, shared as `Z:` over Samba
- **Disk B** (external USB, NTFS) - backup mirror + `_versions/<timestamp>/` with deleted/changed files

## A file was deleted or overwritten by mistake
1. Plug disk B into any Windows PC (or mount it on the server).
2. Look in `_versions/` - folders are named by backup time (`YYYY-MM-DD_HHMMSS`).
   The newest folder after the mistake holds the old copy.
3. Copy the file back to `Z:`.
If no backup ran since the mistake, the file is still in its normal place on disk B.

## Disk A failed
1. Do NOT run a backup - disk B now holds the only copy.
2. Replace disk A, then create the partition and filesystem:
   `parted /dev/sdX --script mklabel gpt mkpart data ext4 0% 100%`
   `mkfs.ext4 -L data -m 0 /dev/sdX1`
3. Update the UUID in `/etc/fstab`, mount `/srv/data`.
4. Mount disk B **read-only** and copy everything back:
   `mount -t ntfs3 -o ro,uid=1000,gid=1000 /dev/sdY1 /mnt/eksterni`
   `rsync -rt --info=progress2 --exclude='_versions' --exclude='.backup-target' --exclude='System Volume Information' --exclude='$RECYCLE.BIN' /mnt/eksterni/ /srv/data/`
5. Verify: same command with `-c -n --stats` must report 0 files transferred.
6. Only then resume normal backups.

## Disk B failed
No data is lost. Replace it, format as NTFS, create the `.backup-target` marker file,
update the UUID in the udev rule and `/etc/fstab`, then run a full backup.

## System SSD or the server itself failed
Data on disks A and B is untouched.
- Need the files right now: plug disk B into any Windows PC, or read disk A via WSL
  (`wsl --mount`), DiskInternals Linux Reader, or a Linux live USB.
  Never let Windows "initialize" or "format" disk A.
- Rebuild: install minimal Debian, then apply the configuration from this repository.

## Warning signs
- Push notification "Disk warning" (smartd) - check `smartctl -a`, plan a replacement.
- Push notification "Backup FAILED" - check `journalctl -u backup-external`.
