# Snapshots and rollback

How Veonar stores its snapshots. For using them, see [Updates and snapshots](updates.md).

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

The steps are in [Go back to an older system](updates.md#go-back-to-an-older-system). What happens in them:

- GRUB starts the snapshot read-only, with an overlay in memory on top; changes there are thrown away. Two messages are normal: "The root device is not configured to be mounted read-write" and "Failed to start Remount Root and Kernel File Systems".
- `sudo veonar-rollback` lists the snapshots, sees which one you booted (from the kernel command line) and offers it. `sudo veonar-rollback N` takes snapshot N without asking for the number, also from the normal system.
- It renames the current `@` to `@broken-<date>`, and makes a new `@` from the snapshot. `--cleanup` lists every `@broken-*` and deletes them after asking.

Snapshots don't include nested subvolumes (systemd's `/var/lib/machines`, `/var/lib/portables`): after a rollback those folders are empty, and systemd recreates what it needs. `--cleanup` deletes them along with the old root.

## The kernel

`/boot` is a normal folder in `@`, so every snapshot contains the kernel, its startup image and GRUB's menu from that time. The kernel and its modules always fit together, both when starting a snapshot and after a rollback. GRUB reads all of it from btrfs. Only GRUB's small start file is on the EFI partition, mounted at `/efi`.

`archinstall` mounts the EFI partition at `/boot` instead, which leaves the kernel out of the snapshots. `veonar-setup` (part `startup`) moves it: it copies the files, changes `/etc/fstab` and installs GRUB again. If a step fails, it puts everything back. The old files stay on the EFI partition, unused.

Snapshots from before that move have no kernel and can't be started. `veonar-rollback` refuses them.

## Converting an existing nested `.snapshots` by hand

This deletes the snapshots in it.

```bash
sudo btrfs subvolume delete /.snapshots/*/snapshot && sudo rm -rf /.snapshots/*
sudo btrfs subvolume delete /.snapshots
```
Then run `veonar-setup snapshots`; it creates `@snapshots` and the fstab entry. Same for `/home/.snapshots`.
