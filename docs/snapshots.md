# Snapshots and rollback

## Layout

| Subvolume | Mounted at | Snapshots |
|---|---|---|
| `@` | `/` | snapper `root`: pacman pre/post pairs (snap-pac) |
| `@home` | `/home` | snapper `home`: timeline (hourly/daily/weekly) |
| `@snapshots` | `/.snapshots` | — |
| `@home-snapshots` | `/home/.snapshots` | — |
| `@log`, `@pkg`, `@vms` | `/var/log`, `/var/cache/pacman/pkg`, `/var/lib/libvirt/images/pool` | none — excluded on purpose |

All subvolumes sit at the top level of the btrfs filesystem, side by side.
The snapshot subvolumes are **not** inside `@` / `@home`: replacing `@` during a rollback must not take the snapshot history with it.

`veonar-setup` (part `snapshots`) sets this up: after `snapper create-config`, it replaces the nested `.snapshots` with the top-level subvolume and adds an `/etc/fstab` line (backup: `/etc/fstab.veonar-bak`). It only does that while `.snapshots` is empty; an existing system with snapshots gets a warning instead — convert it by hand (below) or start fresh.

## Rolling back root

1. Reboot, pick **Arch Linux snapshots** in GRUB, boot the snapshot you want (read-only, with an overlay — changes there are thrown away). Two messages are normal here: "The root device is not configured to be mounted read-write" and "Failed to start Remount Root and Kernel File Systems".
2. Check that it works.
3. Run `sudo veonar-rollback`. It lists the snapshots, sees which one you booted (from the kernel command line) and offers it — or type another number. `sudo veonar-rollback N` skips the question. The current `@` is kept as `@broken-<date>`.
4. Reboot. When everything is fine, delete the old root: `sudo veonar-rollback --cleanup` (lists every `@broken-*` and asks).

Snapshots don't include nested subvolumes (systemd's `/var/lib/machines`, `/var/lib/portables`): after a rollback those folders are empty, and systemd recreates what it needs. `--cleanup` deletes them along with the old root.

`/boot` is the EFI partition, outside the snapshots: the kernel there doesn't roll back. If the snapshot is older than the last kernel update, the script warns — reinstall the kernel after the reboot (`sudo pacman -S linux`). The same applies when booting such a snapshot from GRUB.

## Converting an existing nested `.snapshots` by hand

This deletes the snapshots in it.

```bash
sudo btrfs subvolume delete /.snapshots/*/snapshot && sudo rm -rf /.snapshots/*
sudo btrfs subvolume delete /.snapshots
```
Then run `veonar-setup snapshots`; it creates `@snapshots` and the fstab entry. Same for `/home/.snapshots`.
