# First steps

Veonar is made for the keyboard, but you don't have to learn it all at once. Two shortcuts are enough for the first day:

- **`Super` + `/`** shows every shortcut. It opens by itself at your first login. Type to search, `Esc` closes it.
- **`Super` + `D`** opens the launcher, to start any app.

`Super` is the key with the Windows logo.

![The list of shortcuts, sorted by apps, windows, workspaces and more](images/cheatsheet.webp)

**Caps Lock and Escape are swapped**, unless you said no when installing: Caps Lock is now Escape, and the key at the top left is Caps Lock. To change it, see [Keyboard](make-it-yours.md#keyboard).

## Windows

New windows share the screen by themselves; you don't have to arrange them.

| Keys | |
|---|---|
| `Super` + `Enter` | Open a terminal |
| `Super` + `W` | Open the browser |
| `Super` + `E` | Open the files |
| `Super` + `A` | Add a task to Planify, from anywhere |
| `Super` + `Q` | Close the window |
| `Super` + `H` `J` `K` `L` | Go to the window on the left, below, above, on the right |
| `Super` + `F` | Fullscreen, and back |
| `Super` + `T` | Let the window float above the others, and back |
| `Super` + left mouse button | Move the window |
| `Super` + right mouse button | Change its size |

The window under the mouse gets the keyboard, without a click.

## Workspaces

A workspace is a screen full of windows, and there are nine of them. The numbers in the bar show them; the green one is where you are.

| Keys | |
|---|---|
| `Super` + `1` to `9` | Go to the workspace |
| `Super` + `Shift` + `1` to `9` | Move the window there |
| `Ctrl` + `Alt` + `←` / `→` | Previous / next workspace |
| `Ctrl` + `Alt` + `S` | Move the workspace to the other monitor |

### Magic workspaces

Five more workspaces open **on top of** the one you are in, each with its app already running. The same keys hide them again.

| Keys | |
|---|---|
| `Alt` + `1` | Browser |
| `Alt` + `2` | Markdown editor |
| `Alt` + `3` | Text editor |
| `Alt` + `4` | Files |
| `Alt` + `S` | Terminal, with tmux |
| `Alt` + `Q` | Hide the open one |

For example: you are writing, and want to look something up. `Alt` + `1` brings the browser, a second `Alt` + `1` puts it away, and your windows are as they were.

With `Shift`, the current window moves there: `Alt` + `Shift` + `4` puts it with the files.

## The launcher

`Super` + `D` opens it. Type a few letters, and `Enter` starts the app. `Tab` switches between four pages:

1. **Apps.** `→` shows more for some apps, such as Firefox's profiles
2. **Copied text.** `Enter` copies an older text again, then paste it as usual
3. **Copied images**, in the same way
4. **Emoji.** `Enter` types it where you were writing. `Super` + `.` opens this page right away

## The bar

Items that don't apply to your computer hide by themselves, like the battery on a desktop.

| Item | |
|---|---|
| Volume | Scroll to change it, click for the sound settings |
| Brightness | Scroll to change it |
| Updates | How many there are. Click to upgrade |
| Network and Bluetooth icons | Click for the [quick settings](#quick-settings) |
| Battery | Click to change the power profile |
| Last item on the right | Lock, log out, restart, shut down |

It also shows the use of the processor, memory and Nvidia card, the temperature, and running containers.

Notifications appear at the top right and go away after a few seconds. They stay while the mouse is on them.

## Quick settings

`Super` + `N`, or a click on the network and Bluetooth icons in the bar, opens Wi-Fi, VPN, Bluetooth and the power profile in one panel.

| Keys | |
|---|---|
| `J` `K` or `↓` `↑` | Move |
| `Enter` | Connect or disconnect, turn on or off |
| `←` `→` | Choose the power profile |
| `T` | Bluetooth device: connect by itself, or only when you choose it |
| `Delete`, twice | Forget a network or device. With the mouse: right-click twice |
| `Esc` | Close |

For a new Bluetooth device, make it visible, then choose "Add a device". If it asks for a code, like some keyboards, see [Bluetooth](problems.md#bluetooth).

The chain next to a saved device does the same as `T`: when it's green, the device connects by itself as soon as it's turned on. New devices start that way. Without it, the device is blocked while it's disconnected, until you choose it in the panel.

"All settings" opens the [settings window](make-it-yours.md#the-settings-window), as does `Super` + `,`: wallpaper, colors, bar, default apps and more.

"Edit connections" opens a window for the rest: a new VPN, a hidden network, or Wi-Fi with a user name, as in companies and universities. VPNs appear in the panel once there is one.

## Screenshots

Press the keys, then draw a box around what you want.

| Keys | |
|---|---|
| `Super` + `P` | Copy it, to paste somewhere |
| `Super` + `Shift` + `P` | Save it to `Pictures/screenshots` |
| `Super` + `Ctrl` + `P` | Copy the **text** in it. Works best with English |

## Lock, log out, upgrade

| Keys | |
|---|---|
| `Ctrl` + `Alt` + `L` | Lock the screen |
| `Ctrl` + `Alt` + `Q` | Menu: `L` locks, `E` logs out, `R` restarts, `S` shuts down |
| `Ctrl` + `Alt` + `U` | Upgrade the system |

Veonar never locks the screen or goes to sleep by itself when you are away. Lock it when you leave.

If the bar is ever gone or stuck, `Ctrl` + `Alt` + `R` starts it again. Your windows stay open.

## Which app opens what

| | |
|---|---|
| Websites and PDFs | Firefox |
| Folders | Files (nemo) |
| Pictures | Image Viewer (eog) |
| Videos and music | mpv |
| Text | Text Editor |
| Markdown | Lull |
| Archives, such as `.zip` | File Roller |
| Documents and tables | LibreOffice |

To choose another one, right-click a file in the file manager and open its properties.

**Lull** has the keys of Vim: `i` to write, `Esc` when you're done, `:w` to save and `:q` to close the note. `:help` shows the rest. You'd rather have an editor without them? Choose Text Editor for `.md` files.

## In the terminal

The terminal is kitty with zsh. The command line has the keys of Vim: you can type right away, and `Esc` switches to its commands. `Ctrl` + `R` searches the commands you used before.

**tmux** splits a terminal, and keeps programs running when you close it. **Neovim** is the editor; `vi` and `vim` start it too. Both have their own page in the cheatsheet: `Super` + `/`, then `Tab`.

## Next

- [Make it yours](make-it-yours.md): your keys, apps, bar and wallpaper
- [Firefox](firefox.md): profiles for work, private and more
- [Updates and snapshots](updates.md): upgrading, and going back when an update breaks something
- [When something goes wrong](problems.md)
