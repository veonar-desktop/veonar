<img src="theme/logo/veonar.svg" alt="Veonar logo" width="96">

# Veonar

> A highly opinionated, batteries-included, Hyprland-based, keyboard-driven dynamic tiling desktop environment for Arch Linux.

![Veonar's desktop: Neovim, a terminal and the file manager, tiled below the bar](site/screenshot.webp)

**[veonar.io](https://veonar.io)** · [Download the ISO](https://repo.veonar.io/iso/veonar-x86_64.iso) · [Documentation](https://veonar.io/docs/) · [Matrix room](docs/community.md) · [Report a problem](https://github.com/veonar-desktop/veonar/issues/new/choose)

Veonar turns an Arch Linux system into a complete desktop: Hyprland for the windows, its own shell built with Quickshell, one Gruvbox look everywhere, and system snapshots you can boot and roll back to. It is not a new distribution. It is a curated, repeatable and upgradeable personality for Arch.

The name comes from *carve* and *eon*: a timeless, handcrafted environment.

**Status:** version 1 works and runs daily on a desktop (Nvidia) and a laptop (integrated graphics). It comes as signed packages from its own repository, and the live ISO installs it in one step. Veonar hasn't been announced yet: see [Where it's going](#where-its-going).

## What you get

- **Desktop:** Hyprland with dynamic tiling, vim-style keys and magic workspaces, each one key away with its app already open
- **Veonar's shell:** bar, launcher (apps, clipboard history, emoji), notifications, lock screen, logout menu and login screen, all in one style
- **One look:** Gruvbox dark with a green accent for GTK, Qt and KDE apps, the terminal and the shell
- **Snapshots:** btrfs snapshots before and after every `pacman` run, bootable from GRUB, with `veonar-rollback` to go back for good ([how it works](docs/updates.md))
- **Firefox with profiles:** private by default, in Veonar's colors, and a window to create, clone, export and import profiles ([how it works](docs/firefox.md))
- **Terminal:** kitty, zsh, tmux and a configured Neovim
- **Containers and VMs**, if you want them: rootless containerd with `nerdctl`, and libvirt
- **No AUR:** everything comes from Arch's own repositories

## Install

**From the live ISO** ([download](https://repo.veonar.io/iso/veonar-x86_64.iso), 3.4 GB, and [how to check it](docs/install.md#1-get-the-iso)): it boots straight into Veonar, so you can try it without changing your computer. **Install Veonar** in the launcher then installs it in one step: one menu asks for the disk, which is erased, your account and a few other things. After the restart you log in, and nothing more is asked. You can also [build the ISO](iso/README.md) yourself.

**On an existing Arch system**, as your normal user:

```bash
curl -fsSL https://git.flouda.net/veonar/veonar/raw/branch/main/install.sh | bash
```

It adds Veonar's package repository and key to pacman, installs everything and sets it up, asking before each change.

Nvidia's driver, containers, virtual machines, gaming and more are optional groups. You tick them while installing, or add them later with `veonar-setup add`.

**[The installation guide](docs/install.md)** has every step, what's needed, the list of groups, and how to do it by hand.

## First steps

| Keys | |
|---|---|
| `Super` + `/` | **All shortcuts**, searchable. The one to remember |
| `Super` + `D` | Launcher: apps, clipboard, emoji |
| `Super` + `Enter` | Terminal |
| `Super` + `W` / `E` | Browser / files |
| `Super` + `Q` / `F` / `T` | Close / fullscreen / float a window |
| `Super` + `H` `J` `K` `L` | Move between windows |
| `Super` + `1`–`9` | Switch workspace; with `Shift`, move the window there |
| `Alt` + `1`–`4`, `S` | Magic workspaces, opened over the current one: browser, Markdown editor, text editor, files, terminal |
| `Super` + `P` | Copy an area of the screen |
| `Ctrl` + `Alt` + `L` / `Q` / `U` | Lock / logout menu / upgrade the system |

**Caps Lock and Escape are swapped**, unless you said no when installing.

**[First steps](docs/first-steps.md)** explains all of this: windows, workspaces, the launcher, the bar, screenshots and the terminal.

## Make it yours

Your own settings live in one folder, `~/.config/veonar/`. They are applied on top of Veonar's defaults, so updates don't overwrite them. For monitors, shortcuts and default apps, start from the example:

```bash
mkdir -p ~/.config/veonar
cp /usr/share/veonar/hypr/personal-example.lua ~/.config/veonar/hypr.lua
hyprctl reload
```

**[Make it yours](docs/make-it-yours.md)** explains this file, the keyboard layout, the bar, the wallpaper, the terminal programs, and adding or removing apps. To have the same on every computer, there is `veonar-personal`: [your own additions](docs/personal.md).

## Updates and packages

Veonar is a set of packages, updated by `pacman` together with the rest of the system: `Ctrl` + `Alt` + `U`, or `sudo pacman -Syu`. Every `pacman` run takes a snapshot before and after, so you can go back to an older system from GRUB: [updates and snapshots](docs/updates.md).

| Package | Contents |
|---|---|
| `veonar` | Pulls in what the desktop can't do without. The apps come as groups, and can be removed |
| `veonar-core` | Hyprland, shell, login screen, session |
| `veonar-dotfiles` | zsh, kitty, tmux, Neovim |
| `veonar-artwork` | Wallpapers, logo, cursor |
| `veonar-theme` | Colors, GTK, Qt, icons, GRUB theme |
| `veonar-conf` | System files in `/etc`, and `veonar-setup` |
| `veonar-boot` | GRUB, and starting into snapshots |
| `veonar-nvidia` | Nvidia driver and settings |
| `veonar-keyring` | The key Veonar's packages are signed with |

None of them needs an AUR helper. The defaults live in `/usr/share/veonar/`, and your own settings stay in `~/.config/veonar/`. Packages are built and signed automatically, and first go to `veonar-testing` before they reach everyone. The pipeline that does this runs on Veonar's own server and isn't part of this repository: [what it does](docs/development.md#how-packages-are-built-and-published).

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
| [`docs/`](docs/README.md) | [Installing](docs/install.md), [first steps](docs/first-steps.md), [your own settings](docs/make-it-yours.md), [Firefox](docs/firefox.md), [updates and snapshots](docs/updates.md), [when something goes wrong](docs/problems.md) and more |
| [`site/`](site/README.md) | The website [veonar.io](https://veonar.io) |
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

**Veonar is for you** if you run Arch, like keyboard-driven tiling, and want a complete desktop with defaults you can trust and build on. **It isn't** if you want a minimal system to build up yourself, have low-end or old hardware, or prefer a traditional floating desktop.

## Where it's going

Still to come:

- A smaller ISO
- More pages in the settings window: monitors, shortcuts and the login screen

The full list, with what's done, is in the [roadmap](ROADMAP.md). To help with it: [taking part](CONTRIBUTING.md).

## Contributors

- flouda
- [Claude](https://claude.com/claude-code), Anthropic's AI assistant

## License

Copyright (C) 2026 flouda

Veonar is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version. It comes without any warranty. The full text is in [LICENSE](LICENSE).

Some files come from other projects and keep their own licenses. They are listed in [licenses/](licenses/README.md). The programs Veonar installs have their own licenses too.
