# Veonar live ISO

Built with Arch's `archiso` inside a container, from the same package lists and configs the
installer uses. Boots straight to the desktop as user `live` (password `live`, for the lock
and login screen).

Only want to use it? [Download the newest one](https://repo.veonar.io/iso/veonar-x86_64.iso), and follow the
[installation guide](../docs/install.md#from-the-live-iso). Building is for testing your own changes.

## Build

Needs `nerdctl`, `buildkit` and about 30 GB of free space. Real root is required, because
the build mounts `/proc`, `/dev` and so on inside the new system; rootless containers can't.

```bash
sudo systemctl start containerd buildkit
sudo nerdctl compose -f iso/compose.yaml build
sudo nerdctl compose -f iso/compose.yaml run --rm builder
```

The ISO lands in `iso/out/` (ignored by git). Downloaded packages are kept in a volume, so
later builds are faster. The `build` step is only needed the first time and after changing
`iso/builder/Dockerfile`; everything else is read from the repo each time.

| | |
|---|---|
| `… run --rm builder --packages` | Only print the package list |
| `… run --rm builder --with fonts,containers` | Add optional groups from `packages/` |
| `iso/run-vm.sh` | Boot the newest ISO in a virtual machine (`--disk` adds a test disk). It gets all keyboard shortcuts while the mouse is over it. `--arch` starts plain Arch instead, to test `install.sh` ([docs/vm-test.md](../docs/vm-test.md)) |

## Install from it

In the live session, start **Install Veonar** from the launcher (or run `veonar-install`).
One menu asks everything: the disk (Veonar takes all of it: btrfs with snapshots, GRUB), keyboard
with Caps Lock, language, timezone, computer name, your account and the optional groups. After
the summary, Arch and Veonar are installed together, and saved Wi-Fi connections are taken
along. After the restart comes the login screen; nothing is asked any more. What needs you
logged in (containers without root) is set up at the first login by itself. Change anything
later with `veonar-setup`.

`veonar-install` is built on archinstall's library. The ISO build runs `veonar-install --check`
and stops when it no longer fits the archinstall it gets.

Try it in a virtual machine first: `iso/run-vm.sh --disk`, then `iso/run-vm.sh --installed`.

## What goes in

| File | |
|---|---|
| `packages/` | `desktop` and the default groups: `system`, `apps`, `terminal`, `dev`, `boot`, `firewall` |
| `iso/packages-extra.txt` | Only on the ISO: boot files, `archinstall` |
| `iso/packages-exclude.txt` | Left out on the ISO: snapshots, kernel headers |
| `iso/pacman.conf` | pacman's settings while building and in the live system |
| `iso/services.txt` | Services that are enabled |
| `iso/live/` | `veonar-install` and its launcher entry |
| `conf/`, `core/`, `bin/` | Same files as on an installed system |
| `veonar-theme`, `veonar-artwork` | Theme, cursor and wallpaper, from Veonar's repository (`veonar`, not `veonar-testing`) |

Only files tracked by git are copied to the ISO (with uncommitted changes), so secrets and
local leftovers stay out. A new file has to be added with `git add` first.

`/etc/veonar/live` marks the live system: `veonar-install` only runs where it exists.

## How the builder works

`iso/builder/scripts/`: `build.sh` runs in the container and calls `make-profile.sh`, which
writes an archiso profile using `package-list.sh`; then `mkarchiso` builds it. What
`veonar-setup` sets up on an installed system is done again in `make-profile.sh`: change both.
