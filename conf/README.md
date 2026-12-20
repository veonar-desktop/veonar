# conf/ — Veonar's system configuration

Files here mirror `/etc`: `conf/pacman.conf` → `/etc/pacman.conf`, `conf/pam.d/greetd` → `/etc/pam.d/greetd`, and so on.
They are root-owned system files, so the installer **copies** them (no symlinks).

Nvidia-specific files live in `nvidia/` (e.g. `nvidia/modprobe.d/nvidia.conf` → `/etc/modprobe.d/nvidia.conf`).

| File | Change from the package default | Notes |
|---|---|---|
| `pacman.conf` | `[multilib]` on; `NoExtract = /bin/vim /bin/vi /bin/nano` | `NoExtract` lets the installer link `vi`/`vim` to nvim |
| `xdg/veonar/qt.qss`, `arrow-down.svg` | Flat look for Qt 5/6 apps, matching the GTK ones | Loaded by `theme/qt/qt5ct.conf` and `qt6ct.conf`; colors are in `theme/qt/gruvbox.conf` |
| `xdg/kdeglobals`, `xdg/kdenliverc` | Gruvbox colors for KDE apps (Kdenlive) | Defaults; the files in `~/.config` win. Same colors as `theme/qt/VeonarGruvbox.colors` |
| `gtk-3.0/settings.ini` | Veonar GTK 3 theme for apps running as root (gparted) | System-wide; a user's own `settings.ini` wins |
| `firefox/policies/policies.json` | Firefox for every profile: no data collection or studies, Strict tracking protection, HTTPS-Only, AI off, DuckDuckGo, uBlock Origin, blank start page, no sponsored content, no question about the default browser | Data collection and tracking protection are locked, the rest can be changed in Firefox. What it does: `docs/firefox.md` |
| `xdg/mimeapps.list` | Veonar's default apps (Firefox, nemo, eog, mpv, Text Editor, File Roller, Thunderbird; PDFs in Firefox) | System-wide; `~/.config/mimeapps.list` overrides per user |
| `dconf/profile/user`, `dconf/db/local.d/00-veonar` | Desktop defaults (gsettings): GTK/icon/cursor theme, dark mode, kitty as nemo's terminal | System-wide; a user's own settings win. The installer runs `dconf update`. |
| `systemd/system/grub-btrfsd.service.d/veonar.conf` | Rebuilds GRUB's snapshot menu at every boot | Covers reboots right after a pacman run |
| `pacman.d/hooks/veonar-papirus-folders.hook` | Restores the folder color after `papirus-icon-theme` updates | Uses the bundled `bin/papirus-folders`; color is set by step `extras` |
| `mkinitcpio.d/linux.preset` | Classic `initramfs-linux.img`, no UKI | archinstall writes a UKI-only preset; GRUB snapshot entries need the image |
| `mkinitcpio.conf.d/veonar.conf` | Classic `udev`-based hooks + `grub-btrfs-overlayfs` (bootable snapshots) | Read after `/etc/mkinitcpio.conf`. Nvidia modules: `nvidia/mkinitcpio.conf.d/nvidia.conf` |
| `default/grub.d/veonar.cfg` | `GRUB_THEME` (poly-dark) | Read after `/etc/default/grub`, so kernel options there stay. Theme files: `theme/grub/poly-dark/` |
| `pam.d/greetd` | gnome-keyring unlocks at login | |
| `veonar/greetd.toml` | Starts Veonar's login screen (`bin/veonar-greeter`, `core/greeter/`) | Used instead of `/etc/greetd/config.toml`. Falls back to tuigreet; the file says how to switch back for good |
| `systemd/system/greetd.service.d/veonar.conf` | Starts greetd with `/etc/veonar/greetd.toml`; plain text login on the first screen if it can't start | |
| `snapper/configs/root`, `snapper/configs/home` | root: 20 pacman snapshots; home: timeline (24 hourly, 7 daily, 4 weekly); quotas off | Snapshots live in top-level subvolumes; rollback: `docs/snapshots.md` |
| `ufw/ufw.conf` | Firewall enabled | Your own rules (`ufw/user.rules`) stay out |
| `modules-load.d/i2c.conf` | Loads `i2c-dev` | Needed by ddcutil |

Not tracked on purpose:
- `locale.gen`, `locale.conf`, `vconsole.conf` — installer choices, not fixed files
- `/etc/zsh/zshrc` — Veonar ships user defaults via `/etc/skel` instead
- `default/ufw` (`IPV6=no`), `ufw/user.rules` — depends on your network
- fstab, passwd, group, hosts, resolv.conf, … — machine-specific

## How these files get into packages

Decided on 2026-12-20. Two packages can't own the same file, so there are three rules:

1. Files nobody else owns go into a Veonar package, marked as settings (`backup`): pacman then keeps a user's own changes.
2. Where a program also reads an extra file, Veonar ships that one and leaves Arch's alone.
3. For the rest, a Veonar command makes the change: once when installing, later only after asking. A package update never does it by itself.

`install.sh` follows rule 2 already. It still copies the files under rule 3, until that command exists. On systems set up before, it puts the originals back for the files it no longer replaces.

| File | Rule | How |
|---|---|---|
| Firefox policies, dconf, GTK, Qt, KDE, default apps, `modules-load.d`, the pacman hook, both systemd drop-ins | 1 | As they are |
| `mkinitcpio.conf` | 2 | `HOOKS` in `/etc/mkinitcpio.conf.d/veonar.conf`, which is read after the main file. Same package as the dependency on `grub-btrfs`: without its hook no initramfs can be built |
| `default/grub` | 2 | The theme in `/etc/default/grub.d/veonar.cfg`. Kernel options set by archinstall or the user stay |
| `greetd/config.toml` | 2 | A config of our own, named with `--config` in our drop-in for `greetd.service` |
| `pam.d/greetd` | 3 | Two lines for GNOME Keyring |
| `pacman.conf` | 3 | One line that includes `/etc/pacman.d/veonar.conf`, with `NoExtract` and our repository. `[multilib]` only if it isn't on yet: pacman refuses a repository that is listed twice |
| `ufw/ufw.conf` | 3 | `ufw enable`, ufw's own command |
| `mkinitcpio.d/linux.preset` | 3 | Made by mkinitcpio and changed by archinstall |
| `snapper/configs/*` | 3 | `snapper create-config`, then our values with `snapper set-config` |
| `conf.d/snapper` | not needed | `snapper create-config` adds the names itself |
| `snap-pac.ini` | not needed | Same as the defaults, except that their descriptions are better: they name the command and the packages |
| `libvirt/libvirtd.conf` | not needed | libvirt ignores both settings when started through its socket, as here. Its polkit rule already lets the group `libvirt` in |
