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
| `mkinitcpio.conf` | Empty `MODULES` (GPU modules come from drop-ins); classic `udev`-based hooks + `grub-btrfs-overlayfs` (bootable snapshots) | Nvidia modules: `nvidia/mkinitcpio.conf.d/nvidia.conf` |
| `default/grub` | `GRUB_THEME` (poly-dark); graphical terminal | Theme files: `theme/grub/poly-dark/` |
| `pam.d/greetd` | gnome-keyring unlocks at login | |
| `greetd/config.toml` | Starts Veonar's login screen (`bin/veonar-greeter`, `core/greeter/`) | Falls back to tuigreet; the file says how to switch back for good |
| `systemd/system/greetd.service.d/veonar.conf` | Plain text login on the first screen if greetd can't start | |
| `conf.d/snapper` | `SNAPPER_CONFIGS="root home"` | |
| `snapper/configs/root`, `snapper/configs/home` | root: 20 pacman snapshots; home: timeline (24 hourly, 7 daily, 4 weekly); quotas off | Snapshots live in top-level subvolumes; rollback: `docs/snapshots.md` |
| `snap-pac.ini` | Snapshots for `root` before/after pacman | Covers `root` only |
| `ufw/ufw.conf` | Firewall enabled | Your own rules (`ufw/user.rules`) stay out |
| `libvirt/libvirtd.conf` | `libvirt` group gets socket access | |
| `modules-load.d/i2c.conf` | Loads `i2c-dev` | Needed by ddcutil |

Not tracked on purpose:
- `locale.gen`, `locale.conf`, `vconsole.conf` — installer choices, not fixed files
- `/etc/zsh/zshrc` — Veonar ships user defaults via `/etc/skel` instead
- `default/ufw` (`IPV6=no`), `ufw/user.rules` — depends on your network
- fstab, passwd, group, hosts, resolv.conf, … — machine-specific
