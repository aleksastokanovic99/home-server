# home-server
[![CI](https://github.com/aleksastokanovic99/home-server/actions/workflows/ci.yml/badge.svg)](https://github.com/aleksastokanovic99/home-server/actions/workflows/ci.yml)

A power-efficient, headless home file server with automatic, versioned backups to a portable offline drive.
Fully reproducible from a fresh Debian install with Ansible.

**Stack:** Debian 13 · Bash · systemd · udev · rsync · Samba · smartmontools · ntfy · Ansible

## Overview

```mermaid
flowchart LR
    PC[Windows PC] -- "SMB share (Z:)" --> S
    PC -- "SSH / Ansible" --> S
    subgraph S[Debian server - headless, on demand]
        A[(Data disk<br/>ext4, /srv/data)]
    end
    S -- "rsync when plugged in<br/>(udev → systemd)" --> B[(Backup disk<br/>NTFS, kept offline)]
    S -- "push notifications" --> N[ntfy → phone]
```

- **Main storage:** an internal disk mounted at `/srv/data`, shared to Windows over Samba.
- **Backup on plug-in:** plugging in the backup drive triggers a udev rule that starts a systemd service.
  It mounts the drive, mirrors the data with rsync, verifies random files byte by byte, prunes old
  versions, unmounts the drive and sends a push notification when it is safe to unplug.
- **Versioned and readable anywhere:** files that a backup would delete or overwrite are moved to
  `_versions/<timestamp>/` on the backup drive instead. The drive is NTFS, so it can be plugged into
  any Windows PC and browsed as plain folders.
- **Disk health alerts:** smartd watches both internal disks and sends a push notification on any
  change in reallocated sectors, pending sectors, errors or health status.
- **On demand:** the server is started with the power button and powers itself off after
  30 minutes without activity (SSH sessions, open files on Samba, a running backup or disk I/O).
  It runs headless, without a GPU.

## Repository layout

| Path | Contents |
|---|---|
| `scripts/` | `backup.sh`, `backup-external.sh`, `restore-test.sh`, `prune-versions.sh`, `notify.sh`, `smartd-notify.sh`, `idle-shutdown.sh` |
| `systemd/` | backup service, idle-shutdown service and timer |
| `ansible/` | playbook and roles that configure the whole server |
| `docs/decisions/` | architecture decision records |
| `docs/disaster-recovery.md` | what to do when a disk or the server fails |

Ansible roles, in order: `base` → `network` → `ssh` → `storage` → `samba` → `backup` → `monitoring` → `power`.
Host-specific values (IP addresses, MAC, disk UUIDs, Samba password, ntfy topic) live in an
Ansible Vault encrypted file, `ansible/host_vars/homeserver/vault.yml`.

## Setting up the server from scratch

### Requirements
- A control machine with Ansible (here: WSL on the Windows PC) and an SSH key (`~/.ssh/id_ed25519`)
- The vault password in `~/.home-server-vault-pass`
- The data disk already partitioned and formatted (see `docs/disaster-recovery.md`);
  Ansible never formats disks

### 1. Install Debian
Minimal Debian 13 install: only **SSH server** and **standard system utilities**, no desktop.
Leave the root password empty so the admin user gets sudo.

### 2. First Ansible run
The fresh install gets a temporary DHCP address and still uses password login:

```bash
sudo apt install -y sshpass              # on the control machine, needed once for --ask-pass
ssh-keygen -R <server-ip>                # forget the old host key
cd ansible
ansible-playbook playbook.yml --ask-pass -e ansible_host=<temporary-dhcp-ip>
```

The playbook installs the SSH key and disables password login, configures the static IP,
mounts the disks and sets up Samba, backups, monitoring and idle shutdown.

### 3. Reboot and verify
Reboot the server to apply the network configuration, then check that a second run changes nothing:

```bash
ansible-playbook playbook.yml            # expected: changed=0
```

### 4. Clients
- **Samba password:** set from the vault when the Samba user is created.
- **Windows:** map `\\<server-ip>\data` as a network drive.
- **Phone:** subscribe to the ntfy topic in the ntfy app.
- **Backup drive:** NTFS with an empty `.backup-target` file in its root.
  The scripts refuse to back up to a drive without this marker.

## Day-to-day use

1. Press the power button. After about a minute the share is available.
2. Work with files on the network drive.
3. To back up, plug in the backup drive and wait for the "Backup finished" notification, then unplug it.
4. The server powers off after 30 minutes of inactivity, or press the power button briefly.

Logs: `journalctl -u backup-external`, `journalctl -u idle-shutdown`, `journalctl -u smartmontools`.

## Making changes

Scripts and configuration are edited in this repository, never directly on the server:

```bash
cd ansible
ansible-playbook playbook.yml --check --diff   # preview
ansible-playbook playbook.yml --diff           # apply
```

## Design decisions
- [ADR 0001: Plain minimal Debian instead of a NAS distribution](docs/decisions/0001-debian-minimal.md)
- [ADR 0002: rsync mirror with versions on NTFS instead of restic](docs/decisions/0002-rsync-ntfs-backup.md)
