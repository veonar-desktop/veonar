# Roadmap

What's done, what's next and what was decided against. Small steps: each one leaves a working desktop behind.

## Done

- The desktop: Hyprland, Veonar's own shell (bar, launcher, notifications, lock screen, logout menu, shortcut cheatsheet) and login screen
- One Gruvbox look for GTK, Qt, KDE apps, terminal and shell, with Veonar's own wallpaper and logo
- Installing: one line on a plain Arch (`install.sh`, then `veonar-setup install`), safe to run again
- Bootable snapshots and `veonar-rollback`
- Own settings in `~/.config/veonar/`, on top of defaults that updates can change
- Firefox with profiles and a profile manager
- A live ISO to download or build yourself, with `veonar-install`
- The first package, `veonar-artwork`, builds

## Next: packages

Installing and updating Veonar with `pacman`, from its own signed repository.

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
- [ ] Hyprland with its libraries, and Quickshell, only in versions tested with Veonar. The rest always follows Arch
- [ ] `veonar-upgrade` shows known problems before upgrading

## Then: installer and ISO

- [x] One-step installer: `install.sh` adds the repository, `veonar-setup install` does the rest. The old installer's own copies of what the packages do are gone
- [x] The ISO installs the packages during `archinstall`. Only the questions are left for the first login
- [x] The ISO's installer in one step: one menu (disk, keyboard, language, timezone, name, account, groups), nothing asked after the restart
- [x] Optional groups: one list to tick, instead of a question for each
- [ ] `install.sh` on a plain Arch: ask everything at the start, on one page. The settings questions still come one by one after the packages
- [ ] You choose the default apps and optional groups, and whether you want snapshots, GRUB and the firewall
- [x] What needs a logged-in user (rootless containers, for example) is set up by itself at the first login
- [x] The kernel is part of every snapshot: `/boot` is on btrfs, and GRUB on the EFI partition at `/efi`
- [ ] More choices for the disk: encryption, a second system next to Veonar, other layouts. The first public version supports only Veonar's own: the whole disk, btrfs, not encrypted
- [x] ISO built on the server, with checksum and signature, and tested before it's published
- [ ] A new ISO automatically every month
- [ ] A smaller ISO

## The desktop

- [ ] Settings window for the shell: default apps such as the terminal, shortcuts, wallpaper, login screen and more. It writes to `~/.config/veonar/`, so updates and your own files keep working
- [ ] Use the chosen terminal everywhere; some shortcuts and the update button still start kitty directly
- [ ] Quick settings: one panel for Wi-Fi, Bluetooth and power profiles
- [ ] Wallpaper picker in the launcher
- [ ] Snapshot manager: a window for `veonar-rollback`
- [ ] Markdown editor: keep Apostrophe, or a lighter one? It brings 259 packages (576 MiB), mostly for `pandoc`
- [x] Neovim: go through the whole configuration
- [ ] Neovim: update the pinned plugins regularly
- [x] Cheatsheet: tabs for tmux and Neovim
- [ ] Show the cheatsheet at the first login
- [ ] Firefox profile manager: any `about:config` setting, name, icon and color per profile
- [x] README: rewritten for the packages and the one-step ISO
- [ ] Documentation for users and for developers, reviewed as a whole
- [x] [veonar.io](https://veonar.io), showing the same documentation as `docs/`: built from `site/` after every push

## Known issues

- Setups with several monitors have rough edges
- tmux: `Alt` + `1` to `4` don't switch windows, because Hyprland uses them for the magic workspaces. `Ctrl` + `Space`, then the number, works. To be solved when the terminal and Hyprland settings are gone through, after the first release
- Veonar's packages are on one server, `repo.veonar.io`. While it doesn't answer, `pacman -Sy` fails, so Arch can't be upgraded either. Until it's back, put a `#` before the line `Include = /etc/pacman.d/veonar*.conf` in `/etc/pacman.conf`. Accepted for the first release; the idea for later is a copy at another provider, as a second `Server` line
- Closing the lid turns the built-in screen off, also when it's the only one; untested with an external monitor

## Decided

| | Why |
|---|---|
| No AUR | Official packages first, then Flathub, then Veonar's own repository |
| No graphical installer | One good one in the terminal is enough |
| No automatic lock or suspend | You decide when |
| No night light, no firewall panel, no upgrade window | Not needed, or done well by existing tools |
| `polkit-gnome`, `hyprshot`, `pavucontrol` stay | They work; Veonar only builds what is missing |
| Two ways to run it | Packages for users; links into this folder for developing, so a saved change is live at once |

## Later

- The terminal setup (zsh, tmux, Neovim) as a package for any Arch system
- More wallpapers, if their license is clear
