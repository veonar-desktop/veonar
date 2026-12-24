# Make it yours

## The settings window

`Super` + `,` opens it, and so does **Settings** in the launcher. Every change applies at once, and "Reset" brings back Veonar's default.

| Page | |
|---|---|
| Look | Wallpaper, accent color, size of text and icons |
| Bar | Its items and their order, height, clock |
| Apps | Terminal, browser and files for the shortcuts, and the apps on the magic workspaces |
| Input | Key repeat, pointer speed, scrolling |

It saves into `~/.config/veonar/settings.json`. Delete that file to undo everything.

For more than that, there are files to write by hand. The window never changes them, and **they win over it**: what one of them sets is marked in the window and can't be changed there.

## Files

Your own settings live in one folder, `~/.config/veonar/`. Veonar loads its defaults first and your settings after them, so yours win. Updates never touch this folder.

All of it is optional. Without any file, you have Veonar's defaults:

| File in `~/.config/veonar/` | For |
|---|---|
| [`hypr.lua`](#desktop) | Monitors, shortcuts, default apps, magic workspaces, what starts with the desktop |
| [`shell.json`](#bar) | The bar: what it shows, size, clock, colors |
| [`wallpaper`](#wallpaper) | Your wallpaper, instead of the one chosen in the window |
| [`zshrc`, `kitty.conf`, `tmux.conf`, `nvim.lua`](#terminal) | The programs in the terminal |

If you break something, delete the file or rename it, and the defaults are back.

## Desktop

Start from the example, which explains each part:

```bash
mkdir -p ~/.config/veonar
cp /usr/share/veonar/hypr/personal-example.lua ~/.config/veonar/hypr.lua
hyprctl reload
```

From then on, changes apply when you save. If there is a mistake in the file, Hyprland shows it, and the defaults stay.

A complete file can look like this:

```lua
return {
  apps = {
    terminal = "foot",
  },

  magic = {
    [2] = "uwsm app -- evolution",
    [3] = false,
  },

  monitors = {
    { output = "DP-1", mode = "2560x1440@144", position = "0x0", scale = 1 },
  },

  setup = function(m, app)
    hl.config { input = { repeat_rate = 40 } }

    m.bind { "SUPER + B", "exec", "chromium", desc = "Chromium" }

    hl.unbind("SUPER + E")
    m.bind { "SUPER + E", "exec", app.terminal .. " ranger", desc = "Files in the terminal" }
  end,

  autostart = function(app)
    hl.exec_cmd("uwsm app -- fractal", { workspace = "5 silent" })
  end,
}
```

### Apps

`apps` sets what the shortcuts start: `terminal`, `fileManager` and `browser`. Install the program first. The terminal is also used for upgrades and for tmux on `Alt` + `S`. That works best with kitty, foot, Alacritty, Ghostty and WezTerm; others may open in the wrong place.

Which app opens a file or a link is a separate setting. For example, PDFs in LibreOffice instead of Firefox:

```bash
xdg-mime default libreoffice-draw.desktop application/pdf
```

### Magic workspaces

`magic` changes the apps behind `Alt` + `1` to `4`. In the example, `Alt` + `2` has Evolution, and `Alt` + `3` starts empty. Log out and in again to see it, because these apps start with the desktop.

### Monitors

Every monitor works by itself, at its preferred resolution. Only add one here to change that. This shows their names and what they can do:

```bash
hyprctl monitors all
```

`scale = 1.5` makes everything on a sharp screen larger. `position` is where the monitor's top left corner is: with one that is 2560 wide at `0x0`, the one to its right is at `2560x0`.

### Shortcuts

Add them in `setup`, with `m.bind`. `desc` is the name in the cheatsheet (`Super` + `/`), where yours are listed under "Your own". If the keys are already used, free them first with `hl.unbind`, as in the example.

`setup` can change every other Hyprland setting too, such as gaps and animations, with `hl.config`. Veonar's own are in [core/hypr/config.lua](../core/hypr/config.lua), and [Hyprland's wiki](https://wiki.hypr.land/) explains them.

### Starting with the desktop

Programs with a file in `/etc/xdg/autostart` start by themselves once they are installed, for example `network-manager-applet`, if you'd like NetworkManager's own icon next to Veonar's quick settings. For all others:

`autostart` runs once after you log in. In the example, Fractal opens on workspace 5; `silent` means that you stay where you are.

## Keyboard

The layout is a setting of the whole system, so the login screen uses it too. For a German layout with Caps Lock and Escape swapped:

```bash
localectl set-x11-keymap de "" "" caps:swapescape
hyprctl reload
```

For a normal Caps Lock, leave out the last part: `localectl set-x11-keymap de`. The login screen uses the new layout from the next time on.

## Bar

Start from the example. It has every setting, with its default:

```bash
cp /usr/share/veonar/quickshell/shell-example.json ~/.config/veonar/shell.json
```

Changes apply when you save. Only keep the lines you change, so that you still get Veonar's newer defaults for the rest. For example, a higher bar with fewer items and a short clock:

```json
{
    "bar": {
        "height": 36,
        "right": ["volume", "updates", "battery", "clock", "network", "tray", "logout"]
    },
    "fontSize": 14,
    "clock": "ddd dd MMM  HH:mm",
    "colors": { "green": "#83a598" }
}
```

- `left` and `right` are the items in their order. Leave a name out to hide the item.
- `green` is Veonar's accent color. It changes the bar, launcher and the rest of the shell, but not the apps.
- If something in the file is wrong, a notification says what.

## Wallpaper

Choose one in the [settings window](#the-settings-window). It shows Veonar's own, and the PNG and JPEG pictures in `~/Pictures`, or in another folder of yours.

Or put a picture at `~/.config/veonar/wallpaper`, without an ending like `.jpg`. This one wins:

```bash
cp ~/Pictures/mountains.jpg ~/.config/veonar/wallpaper
```

Then press `Ctrl` + `Alt` + `R`. The lock screen shows it too.

## Terminal

These files use the normal settings of each program. Create the ones you need:

| File in `~/.config/veonar/` | Example | Applies |
|---|---|---|
| `zshrc` | `alias gs='git status -s'` | in new terminals |
| `kitty.conf` | `font_size 18` | in new terminals |
| `tmux.conf` | `set -g status-position top` | after `Ctrl` + `Space`, then `r` |
| `nvim.lua` | `vim.o.relativenumber = false` | when Neovim starts |

Don't change `~/.zshrc` and the others in their usual places: they only load Veonar's defaults, which load your files.

Plugins for Neovim can be added in `nvim.lua` with `vim.pack.add`. Shortcuts with a `desc` appear in the cheatsheet.

## Apps and groups

Install and remove apps with `pacman`, as on any Arch system. All of Veonar's apps can be removed:

```bash
sudo pacman -Rs gnome-calendar
```

Whole groups, such as containers or gaming, are added with `veonar-setup add`. Without a name it lists them, and the [installation guide](install.md#groups) says what is in each.

## On every computer

To have the same settings and apps on several computers, keep them in one folder or git repository, and add it with `veonar-personal`: [Your own additions](personal.md).
