# ADR 0002: rsync mirror with versions folder on an NTFS drive instead of restic

**Status:** Accepted (2026-11-29)

## Context
The backup target is a portable external drive. A key requirement is that the drive can be
plugged into any Windows computer and the files browsed directly, without special software
or passwords. restic was the initial candidate (snapshots, deduplication, encryption,
`restic check`), but its repository format is not browsable without restic and the password.

## Decision
- Backup drive stays NTFS (readable on any Windows machine; Linux writes via the `ntfs3` driver).
- `rsync -rt --delete --backup --backup-dir=_versions/<timestamp>` mirrors the data disk.
  Files that a backup would delete or overwrite are moved to `_versions/<timestamp>/` instead.
- Versions older than 365 days are pruned.
- After every backup, 20 random files are compared byte by byte with their backup copies.

## Consequences
+ Backup is plain folders, readable anywhere; restore = copy
+ Accidental deletion or modification is recoverable from `_versions`
- No encryption: a lost or stolen drive exposes all data
  (mitigation option: VeraCrypt container for sensitive documents)
- No deduplication and no full point-in-time snapshots
- Ransomware risk while the drive is attached to a Windows machine
- restic remains the plan for a future encrypted offsite copy
