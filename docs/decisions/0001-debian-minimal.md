# ADR 0001: Plain minimal Debian instead of a NAS distribution

**Status:** Accepted (2026-11-28)

## Context
An old desktop (Ryzen 5 2600X, 8 GB RAM) is reused as a home file and backup server.
Options considered: OpenMediaVault, TrueNAS SCALE, Unraid, Proxmox, plain Debian.

## Decision
Plain Debian stable (13 "trixie"), minimal install (SSH server + standard utilities),
no desktop environment, managed over SSH. All services are configured by hand first
and later captured as code (Ansible).

## Consequences
+ Full understanding and control of every component (systemd, udev, Samba, rsync)
+ Minimal resource and power usage, no unused services
+ Doubles as hands-on practice for embedded Linux topics
- More manual work than a NAS distribution with a web UI
- No web dashboard; status is checked via logs and push notifications
