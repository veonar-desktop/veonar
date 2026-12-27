# Snapshots and rollback

How Veonar stores its snapshots. For using them, see [Updates and snapshots](updates.md).

## Layout

| Subvolume | Mounted at | Snapshots |
|---|---|---|
| `@` | `/` | snapper `root`: pacman pre/post pairs (snap-pac) |
| `@home` | `/home` | snapper `home`: timeline (hourly/daily/weekly) |
| `@snapshots` | `/.snapshots` | — |
| `@home-snapshots` | `/home/.snapshots` | — |
| `@log`, `@pkg` | `/var/log`, `/var/cache/pacman/pkg` | none — excluded on purpose |
| `@libvirt` | `/var/lib/libvirt`, and three folders in `/etc/libvirt` | none — [virtual machines](#virtual-machines) stay as they are |

All subvolumes sit at the top level of the btrfs filesystem, side by side.
The snapshot subvolumes are **not** inside `@` / `@home`: replacing `@` during a rollback must not take the snapshot history with it.

`veonar-setup` (part `snapshots`) sets this up: after `snapper create-config`, it replaces the nested `.snapshots` with the top-level subvolume and adds an `/etc/fstab` line (backup: `/etc/fstab.veonar-bak`). It only does that while `.snapshots` is empty; an existing system with snapshots gets a warning instead — convert it by hand (below) or start fresh.

## Rolling back root

The steps are in [Go back to an older system](updates.md#go-back-to-an-older-system). What happens in them:

- GRUB starts the snapshot read-only, with an overlay in memory on top; changes there are thrown away. Two messages are normal: "The root device is not configured to be mounted read-write" and "Failed to start Remount Root and Kernel File Systems".
- `sudo veonar-rollback` lists the snapshots, sees which one you booted (from the kernel command line) and offers it. `sudo veonar-rollback N` takes snapshot N without asking for the number, also from the normal system.
- It renames the current `@` to `@broken-<date>`, and makes a new `@` from the snapshot, without `pacman`'s lock file: `snap-pac` makes its snapshots while `pacman` runs. `--cleanup` lists every `@broken-*` and deletes them after asking, except one that is still in use: until you restart, that is the running system. If one has disks of virtual machines, it lists them and asks again.

Snapshots don't include nested subvolumes (systemd's `/var/lib/machines`, `/var/lib/portables`): after a rollback those folders are empty, and systemd recreates what it needs. `--cleanup` deletes them along with the old root.

## Virtual machines

With the group `virtualization`, `veonar-setup` (part `machines`) puts libvirt's virtual machines into `@libvirt`, so going back to an older system doesn't take them back too:

| Mounted at | What it has |
|---|---|
| `/var/lib/libvirt` | Disks, UEFI settings, TPM, saved states |
| `/etc/libvirt/qemu`, `storage`, `secrets` | How machines, networks and storage are defined. They are in `etc/` of the subvolume, with bind mounts |

The rest of `/etc/libvirt` are settings of the program, which belong to its version, so they go back with it.

- **Moving existing machines:** `veonar-setup machines`, with all of them shut down. The old copies of their disks stay in `@` until you run it again and agree to delete them.
- **If the subvolume can't be mounted,** the computer starts, but libvirt doesn't. Otherwise it would show an empty list, and make new machines in the wrong place.
- **When you only try a snapshot,** machines that you start in it use their real disks. What they change stays, as in `/home`.
- **After going back,** an older QEMU may refuse a machine made for a newer version, or a state it saved. Nothing is lost: it works again after the next upgrade.
- **A snapshot from before `@libvirt`:** `veonar-rollback` adds the mounts to it. But started in such a snapshot, you run its own, older `veonar-rollback`, which doesn't. Restart normally and use `sudo veonar-rollback N` instead, or upgrade afterwards and run `veonar-setup machines`, which finds them again.
- Not in it: disks that you keep elsewhere, and machines of a user session, which are in `/home` anyway.

## The kernel and GRUB

| | Where | In the snapshots |
|---|---|---|
| Kernel and startup image | `/boot`, a normal folder in `@` | yes |
| GRUB: its start file, modules, menu and theme | `/efi/grub` and `/efi/EFI`, on the EFI partition | no |
| `/boot/grub` | a link to `/efi/grub` | only the link |

So the kernel always fits the system around it, both when starting a snapshot and after a rollback; GRUB reads it from btrfs. GRUB's own parts always fit each other, and its menu with the list of snapshots is there even if the system is broken.

An upgrade of the package `grub` doesn't change the installed GRUB, which keeps working. `veonar-setup startup` offers to renew it. It always writes the menu again at the same time: a menu made by a newer `grub-mkconfig` can be too new for an older GRUB. If you run `grub-mkconfig` yourself after such an upgrade, do that instead.

`archinstall` mounts the EFI partition at `/boot`, which leaves the kernel out of the snapshots. `veonar-setup` (part `startup`) moves it: it copies the kernel files into the system, mounts the partition at `/efi`, changes `/etc/fstab` and writes the menu again. If a step fails, it puts everything back. Don't turn the computer off during these few seconds. The old kernel files stay on the partition, unused.

Then it makes a snapshot. Those from before the move have no kernel and can't be started. `veonar-rollback` refuses them.

## Converting an existing nested `.snapshots` by hand

This deletes the snapshots in it.

```bash
sudo btrfs subvolume delete /.snapshots/*/snapshot && sudo rm -rf /.snapshots/*
sudo btrfs subvolume delete /.snapshots
```
Then run `veonar-setup snapshots`; it creates `@snapshots` and the fstab entry. Same for `/home/.snapshots`.
