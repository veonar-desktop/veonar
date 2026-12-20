<img src="theme/logo/veonar.svg" alt="Veonar logo" width="96">

# Veonar

> A highly opinionated, batteries-included, Hyprland-based, keyboard-driven dynamic tiling desktop environment for Arch Linux.

Veonar turns an Arch Linux system into a complete desktop: Hyprland for the windows, its own shell built with Quickshell, one Gruvbox look everywhere, and system snapshots you can boot and roll back to. It is not a new distribution. It is a curated, reproducible and upgradeable personality for Arch.

The name comes from *carve* and *eon*: a timeless, handcrafted environment.

**Status:** version 1 works and runs daily on a desktop (Nvidia) and a laptop (integrated graphics). It comes as signed packages from its own repository, and the live ISO installs it in one step. There is no ISO to download yet, and Veonar hasn't been announced: see [Where it's going](#where-its-going).

## What you get

- **Desktop:** Hyprland with dynamic tiling, vim-style keys and magic workspaces, each one key away with its app already open
- **Veonar's shell:** bar, launcher (apps, clipboard history, emoji), notifications, lock screen, logout menu and login screen, all in one style
- **One look:** Gruvbox dark with a green accent for GTK, Qt and KDE apps, the terminal and the shell
- **Snapshots:** btrfs snapshots before and after every `pacman` run, bootable from GRUB, with `veonar-rollback` to go back for good ([how it works](docs/snapshots.md))
- **Firefox with profiles:** private by default, in Veonar's colors, and a window to create, clone, export and import profiles ([how it works](docs/firefox.md))
- **Terminal:** kitty, zsh, tmux and a configured Neovim
- **Containers and VMs**, if you want them: rootless containerd with `nerdctl`, and libvirt
- **No AUR:** everything comes from Arch's own repositories

## Install

### From the live ISO

The live ISO boots straight into Veonar, so you can try it without changing your computer. **Install Veonar** in the launcher installs it, in one step:

1. One menu asks everything: the disk, keyboard (and whether to swap Caps Lock and Escape), language, timezone, computer name, your account and the optional groups.
2. After a summary, the disk is erased and Arch and Veonar are installed together. Saved Wi-Fi connections come along.
3. Restart. The login screen comes up and nothing more is asked.

Veonar takes the whole disk, always in the same way: made for UEFI, btrfs with subvolumes and snapshots, GRUB, swap in zram, no encryption. Anything else is for later, with `veonar-setup`.

There is no download yet. You can build the ISO yourself in a container: [iso/README.md](iso/README.md). Nvidia cards run on the open-source driver in the live session; Nvidia's own driver is installed when the `nvidia` group is ticked.

### On an existing Arch system

You need Arch with a normal user that has `sudo`, and an internet connection. Veonar is tested with UEFI, **btrfs with subvolumes** and **GRUB**; without btrfs there are no snapshots. The [`archinstall` answers](docs/vm-test.md#2-archinstall) that fit are in the docs.

As your normal user:

```bash
curl -fsSL https://git.flouda.net/veonar/veonar/raw/branch/main/install.sh | bash
```

It adds Veonar's package repository and its key to pacman, then `veonar-setup install` shows the optional groups to tick, installs everything at once and sets it up, asking before each change. Then restart.

To read the script first, [open it](install.sh), or download it:

```bash
curl -fsSLO https://git.flouda.net/veonar/veonar/raw/branch/main/install.sh
less install.sh
bash install.sh
```

By hand, it's three steps: trust the key from [keys/](keys/README.md), add the repository from [conf/pacman.d/veonar.conf](conf/pacman.d/veonar.conf), then `sudo pacman -S veonar-keyring veonar-conf` and `veonar-setup install`. It's safe to run again; files it replaces are kept with the ending `.veonar-bak`.

### Groups

Both ways install the same groups. Always: the basic system tools, the apps, terminal tools, development tools, GRUB with snapshots, and the firewall. You can remove any of their packages. These are optional:

| Group | |
|---|---|
| `nvidia` | Nvidia driver and settings (ticked if an Nvidia card is found) |
| `ai` | AI and local models, needs `nvidia` |
| `containers` | Containers with `nerdctl`, without Docker |
| `virtualization` | Virtual machines with virt-manager |
| `creative` | Creative apps |
| `gaming` | Steam, Protontricks, MangoHud and LACT |
| `mail` | Mail |
| `tailscale` | Tailscale VPN |
| `fonts` | All Nerd Fonts, about 8 GB |

Add one later with `veonar-setup add containers`; without a name it lists them. `veonar-setup --help` lists everything it can do. `veonar-personal` adds your own packages and links, from a folder or git repository of your own: [docs/personal.md](docs/personal.md), with [an example](https://git.flouda.net/veonar/veonar-personal).

## First steps

**Caps Lock and Escape are swapped**, unless you said no when installing. The keyboard layout is the one you chose then. Both can be changed, see [below](#make-it-yours).

| Keys | |
|---|---|
| `Super` + `/` | **All shortcuts**, searchable. The one to remember |
| `Super` + `Enter` | Terminal |
| `Super` + `D` | Launcher; `Tab` switches between apps, clipboard and emoji |
| `Super` + `W` / `E` | Browser / files |
| `Super` + `Q` / `F` / `T` | Close / fullscreen / float a window |
| `Super` + `H` `J` `K` `L` | Move between windows |
| `Super` + `1`–`9` | Switch workspace; with `Shift`, move the window there |
| `Alt` + `1`–`4` | Magic workspaces, opened over the current one: browser, Markdown editor, text editor, files; with `Shift`, move the window there |
| `Alt` + `S` | The same with a terminal |
| `Super` + `.` | Emoji |
| `Super` + `P` | Screenshot of an area to the clipboard; with `Shift`, to a file; with `Ctrl`, copies the text in it |
| `Ctrl` + `Alt` + `L` / `Q` | Lock / logout menu |
| `Ctrl` + `Alt` + `U` | Upgrade the system |

All of them are in [core/hypr/config.lua](core/hypr/config.lua), section 8.

## Make it yours

Your own settings live in one folder, `~/.config/veonar/`. They are applied on top of Veonar's defaults, so updates don't overwrite them.

**Hyprland:** `hypr.lua` holds monitors, keys, default apps, what waits on the magic workspaces and startup programs. Start from the example:

```bash
mkdir -p ~/.config/veonar
cp /usr/share/veonar/hypr/personal-example.lua ~/.config/veonar/hypr.lua
hyprctl reload
```

**Keyboard layout:** this is a system setting, so the login screen uses it too. For a German layout with Caps Lock and Escape swapped:

```bash
localectl set-x11-keymap de "" "" caps:swapescape
```

Leave out `caps:swapescape` for a normal Caps Lock. `hyprctl reload` applies it to the desktop, the login screen uses it from the next time on.

**Terminal:** these use each program's normal syntax. Create the ones you need:

| File in `~/.config/veonar/` | Example | Applies |
|---|---|---|
| `zshrc` | `alias gs='git status -s'` | in new terminals |
| `kitty.conf` | `font_size 18` | in new terminals |
| `tmux.conf` | `set -g status-position top` | after `Ctrl` + `Space`, then `r` |
| `nvim.lua` | `vim.o.relativenumber = false` | when Neovim starts; plugins can be added with `vim.pack.add` |

**The bar and the rest of the shell:** `shell.json` sets which items the bar shows and in what order, its height, the text size, the clock and the colors. Changes apply when you save. Start from the example:

```bash
cp /usr/share/veonar/quickshell/shell-example.json ~/.config/veonar/shell.json
```

**Wallpaper:** put an image (or a link to one) at `~/.config/veonar/wallpaper`.

## Updates and packages

Veonar is a set of packages, updated by `pacman` together with the rest of the system: `Ctrl` + `Alt` + `U`, or `sudo pacman -Syu`. Every `pacman` run takes a snapshot before and after, so a bad update can be undone from GRUB ([snapshots](docs/snapshots.md)).

| Package | Contents |
|---|---|
| `veonar` | Pulls in what the desktop can't do without. The apps come as groups, and can be removed |
| `veonar-core` | Hyprland, shell, login screen, session |
| `veonar-dotfiles` | zsh, kitty, tmux, Neovim |
| `veonar-artwork` | Wallpaper, logo, cursor |
| `veonar-theme` | Colors, GTK, Qt, icons, GRUB theme |
| `veonar-conf` | System files in `/etc`, and `veonar-setup` |
| `veonar-boot` | GRUB, and starting into snapshots |
| `veonar-nvidia` | Nvidia driver and settings |
| `veonar-keyring` | The key Veonar's packages are signed with |

None of them needs an AUR helper. The defaults live in `/usr/share/veonar/`, and your own settings stay in `~/.config/veonar/`. Packages are built and signed automatically, and first go to `veonar-testing` before they reach everyone.

## What's in this repository

| Folder | |
|---|---|
| [`core/`](core) | Hyprland, the shell, the login screen and the session |
| [`dotfiles/`](dotfiles) | zsh, kitty, tmux, Neovim, VS Code, nerdctl |
| [`theme/`](theme) | GTK, Qt, cursor, GRUB theme, logo and wallpaper |
| [`skel/`](skel) | Starter files for new users, which load Veonar's settings |
| [`conf/`](conf/README.md), [`nvidia/`](nvidia) | System files for `/etc` |
| [`packages/`](packages) | Package lists: `desktop`, the default groups and the optional ones |
| [`bin/`](bin) | Veonar's commands, such as `veonar-upgrade` and `veonar-rollback` |
| [`install.sh`](install.sh) | Starts the installation: adds Veonar's repository, then `veonar-setup install` does the rest |
| [`iso/`](iso/README.md) | Builds the live ISO |
| [`pkgs/`](pkgs) | Build files for Veonar's packages |
| [`keys/`](keys/README.md) | The public key Veonar's packages are signed with |
| [`docs/`](docs) | Firefox, snapshots and rollback, your own additions, [working on Veonar](docs/development.md), testing in a virtual machine |
| [`licenses/`](licenses/README.md) | What comes from other projects, and its licenses |

## Principles

1. **Open source.** Veonar itself is free software, and so is every default app. Only hardware may need closed parts: CPU microcode, firmware and, if you choose it, Nvidia's driver.
2. **Opinionated by design.** Every choice, from keys to colors to default apps, is intentional. It is not a blank slate, it is a home.
3. **Composition over reinvention.** Veonar selects and assembles the best existing tools. It only builds what is missing.
4. **Batteries included.** Install it, log in, start working.
5. **Upgradeable.** Veonar is a living system that always follows the latest packages. No reinstalling.
6. **Try before you commit.** The live ISO shows you the real thing first.
7. **No bloat.** Every package earns its place.
8. **Everyday ready.** Browsing, creative work and deep productivity. Games are an optional group.
9. **GUI where it matters.** Not everything should require editing a config file.
10. **Well documented.** Decisions are written down, next to the files they are about.
11. **Honest about requirements.** Veonar is made for capable, modern hardware and is not a lightweight desktop.

**Veonar is for you** if you run Arch, like keyboard-driven tiling, and want a finished desktop with defaults you can trust and build on. **It isn't** if you want a minimal system to build up yourself, have low-end or old hardware, or prefer a traditional floating desktop.

## Where it's going

Still to come:

- A live ISO to download, built automatically, with checksum and signature
- A settings window, for what now needs a file or a command
- Documentation and downloads on veonar.io

The full list, with what's done, is in the [roadmap](ROADMAP.md).

## License

Copyright (C) 2026 flouda

Veonar is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version. It comes without any warranty. The full text is in [LICENSE](LICENSE).

Some files come from other projects and keep their own licenses. They are listed in [licenses/](licenses/README.md). The programs Veonar installs have their own licenses too.
