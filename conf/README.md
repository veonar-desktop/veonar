# conf/ — Veonar's system configuration

Files here mirror `/etc`: `conf/xdg/mimeapps.list` → `/etc/xdg/mimeapps.list`, `conf/pacman.d/veonar.conf` → `/etc/pacman.d/veonar.conf`, and so on.
They are root-owned system files, so they are **copies** (no symlinks): a change here reaches a system with the next version of the package `veonar-conf`. The three for starting up (`mkinitcpio.conf.d/`, `default/grub.d/`, `grub-btrfsd`) are in `veonar-boot`; greetd's two files are in `veonar-core`.

Nvidia-specific files live in `nvidia/`, package `veonar-nvidia` (e.g. `nvidia/modprobe.d/nvidia.conf` → `/etc/modprobe.d/nvidia.conf`).

| File | Change from the package default | Notes |
|---|---|---|
| `pacman.d/veonar.conf` | Veonar's package repository | Loaded by one line in `/etc/pacman.conf`, which `veonar-setup` adds after asking |
| `firefox/policies/policies.json` | Firefox for every profile: no data collection or studies, Strict tracking protection, HTTPS-Only, AI off, DuckDuckGo, uBlock Origin, blank start page, no sponsored content, no question about the default browser | Data collection and tracking protection are locked, the rest can be changed in Firefox. What it does: `docs/firefox.md` |
| `xdg/mimeapps.list` | Veonar's default apps (Firefox, nemo, eog, mpv, Text Editor, File Roller, Evolution; PDFs in Firefox) | System-wide; `~/.config/mimeapps.list` overrides per user |
| `dconf/profile/user`, `dconf/db/local.d/00-veonar` | Desktop defaults (gsettings): GTK/icon/cursor theme, dark mode, kitty as nemo's terminal, Evolution as a mail app only, Planify in the Gruvbox colors | System-wide; a user's own settings win. pacman compiles them after installing |
| `systemd/system/grub-btrfsd.service.d/veonar.conf` | Rebuilds GRUB's snapshot menu at every boot, once the EFI partition is mounted | Covers reboots right after a pacman run. Installed to `/usr/lib/systemd/system/` |
| `mkinitcpio.conf.d/veonar.conf` | Classic `udev`-based hooks + `grub-btrfs-overlayfs` (bootable snapshots) | Read after `/etc/mkinitcpio.conf`. Nvidia modules: `nvidia/mkinitcpio.conf.d/nvidia.conf` |
| `default/grub.d/veonar.cfg` | `GRUB_THEME` (poly-dark) | Read after `/etc/default/grub`, so kernel options there stay. Theme files: `theme/grub/poly-dark/` |
| `veonar/greetd.toml` | Starts Veonar's login screen (`bin/veonar-greeter`, `core/greeter/`) | Used instead of `/etc/greetd/config.toml`. Falls back to tuigreet; the file says how to switch back for good |
| `systemd/system/greetd.service.d/veonar.conf` | Starts greetd with `/etc/veonar/greetd.toml`; plain text login on the first screen if it can't start | |
| `systemd/user/veonar-first-login.service` | A service of every account: finishes what the ISO's installer left for the first login (`veonar-setup first-login`), such as containers without root | Runs once, only when `~/.config/veonar/first-login` exists. Installed to `/usr/lib/systemd/user/`; not in the live system |

Not tracked on purpose:
- `locale.gen`, `locale.conf`, `vconsole.conf`, `X11/xorg.conf.d/00-keyboard.conf` — installer choices, not fixed files (`veonar-setup` writes the keyboard ones)
- `/etc/zsh/zshrc` — Veonar ships user defaults via `/etc/skel` instead
- `default/ufw` (`IPV6=no`), `ufw/user.rules` — depends on your network
- fstab, passwd, group, hosts, resolv.conf, … — machine-specific

## How these files get into packages

Decided on 2026-12-20. Two packages can't own the same file, so there are three rules:

1. Files nobody else owns go into a Veonar package, marked as settings (`backup`): pacman then keeps a user's own changes.
2. Where a program also reads an extra file, Veonar ships that one and leaves Arch's alone.
3. For the rest, a Veonar command makes the change: once when installing, later only after asking. A package update never does it by itself.

For rule 3 the command is `veonar-setup`, which also does the installation (`veonar-setup install`).

| File | Rule | How |
|---|---|---|
| GTK, Qt, KDE | 1 | In `theme/etc/`, package `veonar-theme`. So is the pacman hook for the folder color |
| Firefox policies, dconf, default apps | 1 | Package `veonar-conf` |
| The drop-in for `grub-btrfsd` | 1 | Package `veonar-boot` |
| greetd's config and drop-in | 1 | Come with `veonar-core`, like the login screen they start |
| `nvidia/` | 1 | Package `veonar-nvidia` |
| `modules-load.d/i2c.conf` | not needed | ddcutil brings the same file |
| `mkinitcpio.conf` | 2 | `HOOKS` in `/etc/mkinitcpio.conf.d/veonar.conf`, which is read after the main file. In `veonar-boot`, the same package as the dependency on `grub-btrfs`: without its hook no initramfs can be built |
| `default/grub` | 2 | The theme in `/etc/default/grub.d/veonar.cfg`, also in `veonar-boot`. Kernel options set by archinstall or the user stay |
| `greetd/config.toml` | 2 | A config of our own, named with `--config` in our drop-in for `greetd.service` |
| `pam.d/greetd` | 3 | `veonar-setup login`: two optional lines for GNOME Keyring. If it fails, the login still works |
| `pacman.conf` | 3 | `veonar-setup pacman`: one line that loads `/etc/pacman.d/veonar*.conf`, and `[multilib]` if it isn't on yet |
| `ufw/ufw.conf` | 3 | `veonar-setup firewall`: `ufw enable`, ufw's own command |
| `mkinitcpio.d/linux.preset` | 3 | `veonar-setup startup`: a classic image instead of a unified one (UKI), which GRUB's snapshot entries need. Also switches GRUB's entries |
| `snapper/configs/*` | 3 | `veonar-setup snapshots`: creates them with our values (/: 20 pacman snapshots; /home: 24 hourly, 7 daily, 4 weekly). Existing ones stay as they are |
| `fstab`, for `@libvirt` | 3 | `veonar-setup machines`: moves libvirt's virtual machines to a subvolume of their own ([why](../docs/snapshots.md#virtual-machines)) |
| Files in a home folder | 3 | `veonar-setup home`: the files from `/etc/skel`, for accounts that exist already. Short ones load Veonar's settings; if you have your own, it asks and keeps yours as a backup. The others are copies that belong to you once they exist. It also offers newer tested versions of Neovim's plugins |
| VS Code's extensions | 3 | `veonar-setup code`: installs the missing ones from [`dotfiles/code/`](../dotfiles/code) for your account |
| Groups | 3 | `veonar-setup add GROUP`: installs the packages of a list in [`packages/`](../packages) and does what they need, such as a startup image with Nvidia's driver, containers without root, libvirt's socket and user group, or snapshots |
| `conf.d/snapper` | not needed | `snapper create-config` adds the names itself |
| `snap-pac.ini` | not needed | Same as the defaults, except that their descriptions are better: they name the command and the packages |
| `libvirt/libvirtd.conf` | not needed | libvirt ignores both settings when started through its socket, as here. Its polkit rule already lets the group `libvirt` in |
