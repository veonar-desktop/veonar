# Roadmap

Version 1 works and runs daily on a desktop and a laptop. This is the project's own list: what doesn't work well yet, what's open, and what's done. Without dates, because Veonar is made in small steps, and each one leaves a working desktop behind.

## Known issues

- Setups with several monitors have rough edges
- tmux: `Alt` + `1` to `4` don't switch windows, because Hyprland uses them for the magic workspaces. `Ctrl` + `Space`, then the number, works. To be solved when the terminal and Hyprland settings are gone through, after the first release
- Veonar's packages are on one server, `repo.veonar.io`. While it doesn't answer, `pacman -Sy` fails, so Arch can't be upgraded either. Until it's back, put a `#` before the line `Include = /etc/pacman.d/veonar*.conf` in `/etc/pacman.conf`. Accepted for the first release; the idea for later is a copy at another provider, as a second `Server` line
- Closing the lid turns the built-in screen off, also when it's the only one; untested with an external monitor

## Open

### Before the announcement

- [x] A public Matrix room, to ask questions and report problems: [`#veonar:veonar.io`](docs/community.md)
- [x] A [mirror on GitHub](https://github.com/veonar-desktop/veonar), for issues, forks and pull requests. Development stays on Veonar's own Forgejo
- [x] A [contribution guide](CONTRIBUTING.md) and issue templates: how to report a problem, what fits Veonar, and how a pull request gets in
- [ ] Setups with several monitors work well
- [x] Quick settings: one panel for Wi-Fi, VPN, Bluetooth and power profiles, `Super` + `N`
- [x] Settings window with a wallpaper picker, `Super` + `,`: also colors, bar, default apps, key repeat and pointer

### The desktop

- [ ] More pages for the settings window: monitors, shortcuts, login screen, keyboard layout
- [ ] Quick settings: pair Bluetooth devices that need a code, like many keyboards. Until then, `bluetoothctl` does it ([how](docs/problems.md#bluetooth))
- [ ] HDR for games and other programs that gain from it, without a fullscreen video making an external monitor go dark while it switches. Until then, the automatic switch to HDR is off (`cm_auto_hdr` in `core/hypr/config.lua`)
- [ ] Snapshot manager: a window for `veonar-rollback`
- [ ] Firewall window: turn it on or off, see what's allowed in, and allow something like SSH without a terminal. Before that, `ufw-manager`, which does it in the terminal, as a package
- [ ] Markdown editor: keep Apostrophe, or a lighter one? It brings 259 packages (576 MiB), mostly for `pandoc`
- [ ] Neovim: update the pinned plugins regularly
- [x] Show the cheatsheet at the first login
- [ ] Firefox profile manager: any `about:config` setting, name, icon and color per profile
- [ ] Documentation for users and for developers, reviewed as a whole

### Installer and ISO

- [ ] `install.sh` on a plain Arch: ask everything at the start, on one page. The settings questions still come one by one after the packages
- [ ] You choose the default apps and optional groups, and whether you want snapshots, GRUB and the firewall
- [ ] More choices for the disk: encryption, a second system next to Veonar, other layouts. The first public version supports only Veonar's own: the whole disk, btrfs, not encrypted
- [ ] A smaller ISO

### Packages and updates

- [ ] Hyprland with its libraries, and Quickshell, only in versions tested with Veonar. The rest always follows Arch
- [ ] `veonar-upgrade` shows known problems before upgrading
- [ ] An automatic test in a virtual machine: install, upgrade, go back to a snapshot, restart. Until then this is tested by hand

## Later

- The terminal setup (zsh, tmux, Neovim) as a package for any Arch system
- More wallpapers, if their license is clear

## Decided

| | Why |
|---|---|
| No AUR | Official packages first, then Flathub, then Veonar's own repository |
| No graphical installer | One good one in the terminal is enough |
| No automatic lock or suspend | You decide when |
| No night light, no upgrade window | Not needed, or done well by existing tools |
| `polkit-gnome`, `hyprshot`, `pavucontrol` stay | They work; Veonar only builds what is missing |
| Two ways to run it | Packages for users; links into this folder for developing, so a saved change is live at once |

## Done

### The basics

- The desktop: Hyprland, Veonar's own shell (bar, launcher, notifications, lock screen, logout menu, shortcut cheatsheet) and login screen
- One Gruvbox look for GTK, Qt, KDE apps, terminal and shell, with Veonar's own wallpaper and logo
- Installing: one line on a plain Arch (`install.sh`, then `veonar-setup install`), safe to run again
- Bootable snapshots and `veonar-rollback`
- Own settings in `~/.config/veonar/`, on top of defaults that updates can change
- Firefox with profiles and a profile manager
- A live ISO to download or build yourself, with `veonar-install`

### Packages

Installing and updating Veonar with `pacman`, from its own signed repository. The pipeline that builds and publishes the packages is kept outside this repository: [what it does](docs/development.md#how-packages-are-built-and-published).

- [x] Repository online, with the first package signed and published automatically
- [x] `veonar-keyring`: brings the signing key and its updates to users
- [x] Decide how to handle files in `/etc` that belong to other packages ([conf/README.md](conf/README.md#how-these-files-get-into-packages))
- [x] Move `mkinitcpio`, GRUB and greetd settings into files of our own, and drop the three that aren't needed
- [x] `veonar-setup`, a command for the changes no package can make. It shows them and asks first
- [x] `veonar-theme`, and the installer uses our packages for theme, cursor and wallpaper
- [x] `veonar-conf` and `veonar-nvidia`: the settings in `/etc`, and `veonar-setup`
- [x] `veonar-core`, with `veonar-dev`: get this repository and work on Veonar with live links, and go back to the packages
- [x] `veonar-dotfiles`, with `veonar-personal`: add your own folder or git repository to an installed system
- [x] `veonar-boot`: GRUB and bootable snapshots, apart from `veonar-conf`, so `veonar` doesn't need them
- [x] `veonar`, which brings all of them and what the desktop can't do without. Default apps come with the installation, but can be removed
- [x] Development tools, VS Code included, move from the optional group `dev` to the default apps, also on the ISO
- [x] Containers and virtual machines become optional groups
- [x] `veonar-setup add`, a command that adds an optional group to an installed system
- [x] A pipeline check that fails when a packaged file changed without a new version
- [x] New versions go to `veonar-testing` first, and from there to `veonar` as the same files

### Installer and ISO

- [x] One-step installer: `install.sh` adds the repository, `veonar-setup install` does the rest. The old installer's own copies of what the packages do are gone
- [x] The ISO installs the packages during `archinstall`. Only the questions are left for the first login
- [x] The ISO's installer in one step: one menu (disk, keyboard, language, timezone, name, account, groups), nothing asked after the restart
- [x] Optional groups: one list to tick, instead of a question for each
- [x] What needs a logged-in user (rootless containers, for example) is set up by itself at the first login
- [x] The kernel is part of every snapshot: `/boot` is on btrfs, and GRUB on the EFI partition at `/efi`
- [x] ISO built on the server, with checksum and signature, and tested before it's published
- [x] A new ISO automatically every month

### The desktop and the documentation

- [x] Neovim: go through the whole configuration
- [x] Cheatsheet: tabs for tmux and Neovim
- [x] README: rewritten for the packages and the one-step ISO
- [x] [veonar.io](https://veonar.io), showing the same documentation as `docs/`: built from `site/` after every push
