# When something goes wrong

Find what you see, and start with the first step there. Almost everything can be undone, and your files are rarely in danger.

- [The computer doesn't start](#the-computer-doesnt-start)
- [An upgrade stops, or broke something](#an-upgrade-stops-or-broke-something)
- [A snapshot is missing or doesn't start](#a-snapshot-is-missing-or-doesnt-start)
- [The desktop doesn't come up, or is stuck](#the-desktop-doesnt-come-up-or-is-stuck)
- [My own settings broke something](#my-own-settings-broke-something)
- [No network, sound or Bluetooth](#no-network-sound-or-bluetooth)
- [Find out more, or ask for help](#find-out-more-or-ask-for-help)

## The computer doesn't start

How far does it get?

### The boot menu appears, but the system doesn't start

It stops with an error, or says "Cannot open access to console, the root account is locked". Start an older system: [Go back to an older system](updates.md#go-back-to-an-older-system).

### There is no boot menu

If you see `grub>` or `grub rescue>`, or the computer goes straight to its firmware settings, GRUB has to be installed again. You need a USB stick with the [Veonar ISO](https://repo.veonar.io/iso/veonar-x86_64.iso). If you don't have it any more, [make one](install.md#1-get-the-iso) on another computer. Your system and files stay as they are.

1. Start the computer from the stick. Don't start the installer. Open a terminal with `Super` + `Enter`.
2. Find your disk:

   ```bash
   lsblk -f
   ```

   You need the names of two partitions: the small `vfat` one and the large `btrfs` one. Here they are `nvme0n1p1` and `nvme0n1p2`; use yours in the next steps.
3. Open your system:

   ```bash
   sudo mount -o subvol=@ /dev/nvme0n1p2 /mnt
   sudo mount /dev/nvme0n1p1 /mnt/efi
   sudo arch-chroot /mnt
   ```

   If the second command says that `/mnt/efi` doesn't exist, stop here: your system has another layout, and these steps don't fit it.
4. You are now inside it. Install GRUB, and write its menu:

   ```bash
   grub-install --target=x86_64-efi --efi-directory=/efi --boot-directory=/efi --removable
   grub-mkconfig -o /boot/grub/grub.cfg
   ```

   Both should end without an error.
5. Leave it, and restart without the stick:

   ```bash
   exit
   sudo umount -R /mnt
   systemctl reboot
   ```

The list of snapshots is back in the menu after the first normal start.

If the computer still doesn't find it, look in its firmware settings for the order of the disks. An old entry called `GRUB` may come first there; choose the disk itself.

## An upgrade stops, or broke something

| You see | Do this |
|---|---|
| Something doesn't work since the last upgrade | [An update broke something](updates.md#an-update-broke-something) |
| `failed retrieving file` | A server doesn't answer. Nothing was installed. Try again later |
| `unable to lock database` | See below |
| The computer turned off during an upgrade | Start the newest snapshot marked `pre`: [Go back to an older system](updates.md#go-back-to-an-older-system). Then upgrade again |

### Unable to lock database

`pacman` makes a file while it runs, so that it can't run twice. After a crash it can be left over.

First make sure that it isn't running. This must print nothing:

```bash
pgrep -a pacman
```

Then remove the file:

```bash
sudo rm /var/lib/pacman/db.lck
```

## A snapshot is missing or doesn't start

`sudo snapper -c root list` shows more snapshots than the boot menu? The menu leaves out those without a kernel, because they can't start. They are from before the kernel was part of the snapshots, on an Arch system that got Veonar later. Every new snapshot can be started.

Some things are normal while you are in a snapshot:

- "Failed to start Remount Root and Kernel File Systems" appears while it starts.
- `snapper` says "subvolume is not a btrfs subvolume".
- What you change in the system is gone after a restart.

## The desktop doesn't come up, or is stuck

### The bar is gone or doesn't react

Press `Ctrl` + `Alt` + `R`. It starts the bar, launcher and notifications again, and your windows stay open.

### Nothing reacts

Open a text console with `Ctrl` + `Alt` + `F3`, and log in with your user name and password. This ends the desktop and brings back the login screen. **What isn't saved in open windows is lost:**

```bash
sudo systemctl restart greetd
```

If the login screen doesn't appear, `Ctrl` + `Alt` + `F1` switches to it.

### The login screen looks different

That is the simple replacement, which appears when Veonar's own login screen has a problem. You can log in as usual. This shows the reason:

```bash
journalctl -b -t veonar-greeter
```

### The screen stays black

First try the text console, as above. If that stays black too, start without the desktop:

1. Restart. In the boot menu, press `e` on the first entry.
2. Go to the line that starts with `linux`, and add this at its end, after a space:

   ```
   systemd.unit=multi-user.target
   ```

3. Press `Ctrl` + `X`. It only counts for this one start.

You can log in there, and look for the reason. Did it begin after an upgrade? Then [go back](updates.md#go-back-to-an-older-system). Did it begin after you changed your settings? Then turn them off, as in the next section.

## My own settings broke something

Give the file another name, and Veonar's defaults are back. For the desktop:

```bash
mv ~/.config/veonar/hypr.lua ~/.config/veonar/hypr.lua.off
hyprctl reload
```

For the bar:

```bash
mv ~/.config/veonar/shell.json ~/.config/veonar/shell.json.off
```

In a text console, leave out `hyprctl reload` and log in to the desktop again. The [other files](make-it-yours.md) work in the same way.

Is it fine now? Then the mistake is in that file. Put it back, and remove your changes one by one.

Did you delete or overwrite a file? [Get it back](updates.md#get-a-file-back) from a snapshot. For missing settings in `/etc`, run `veonar-setup`: it checks Veonar's, and asks before each change.

## No network, sound or Bluetooth

### Network

Open the quick settings with `Super` + `N`. If no Wi-Fi network appears there, look at the devices in a terminal:

```bash
nmcli device
```

| It says | Do this |
|---|---|
| `connected` | The network works. The problem is in the router, or the website |
| `disconnected` | Choose a network in the quick settings, or in a terminal with `nmtui`, "Activate a connection" |
| `unavailable`, for Wi-Fi | Turn it on with `nmcli radio wifi on`. Look for a switch or key for flight mode, too |
| No Wi-Fi device in the list | The driver or its firmware is missing. Use a cable, or share your phone's connection over USB, and [find out more](#find-out-more-or-ask-for-help) |

Another computer can't connect to yours? That's the firewall, which blocks connections from outside. For SSH, for example: `sudo ufw allow ssh`.

### Sound

1. Click the volume in the bar. In "Output Devices", look whether the right one is chosen and not muted. "Configuration" turns whole devices on and off.
2. Start the sound again:

   ```bash
   systemctl --user restart wireplumber pipewire pipewire-pulse
   ```

3. Is there only a "Dummy Output" on a laptop? Look whether this firmware is installed, which many need. If not, this installs it; then restart:

   ```bash
   sudo pacman -S --needed sof-firmware
   ```

### Bluetooth

Is it blocked, or turned off?

```bash
rfkill
systemctl status bluetooth
```

`rfkill unblock bluetooth` unblocks it. To connect a device, make it visible first, then press `Super` + `N` and choose "Add a device".

The quick settings can't show or ask for a code, which some keyboards and phones need. For those, start `bluetoothctl` and type:

```
power on
scan on
pair AA:BB:CC:DD:EE:FF
trust AA:BB:CC:DD:EE:FF
connect AA:BB:CC:DD:EE:FF
```

If `connect` fails for a device that only connects by hand, use the quick settings, or `unblock` it first.

`scan on` lists the devices with their addresses; use the one of yours. `exit` leaves it.

## Find out more, or ask for help

This goes through the whole installation and shows what isn't in order. It changes nothing. Run it in the desktop, as your normal user:

```bash
curl -fsSLO https://git.flouda.net/veonar/veonar/raw/branch/main/install/check-installed.sh
bash check-installed.sh
```

`ok` is fine, `XX` isn't. If one of the lines below "veonar-setup" has an `XX`, run `veonar-setup`.

The messages of the system often name the reason:

| | |
|---|---|
| Errors since the last start | `journalctl -b -p err` |
| Errors of the start before that, such as one that failed | `journalctl -b -1 -p err` |
| Services that failed | `systemctl --failed` |
| The bar and the rest of the shell | `qs log` |
| Hyprland, while it runs | `less $XDG_RUNTIME_DIR/hypr/*/hyprland.log` |
| What `pacman` changed, and when | `less /var/log/pacman.log` |

A few errors are there on every computer, also when all is well. Look for those from the moment of your problem.

The [Arch Wiki](https://wiki.archlinux.org/) explains most programs and devices, and applies to Veonar too: it is Arch below the desktop.

You can ask in [Veonar's Matrix room](community.md). If something in Veonar itself is broken, [report it on GitHub](https://github.com/veonar-desktop/veonar/issues/new/choose). In both places, tell us:

1. What you did, what you expected, and what happened instead
2. Since when, and whether it was after an upgrade
3. What `check-installed.sh` shows
4. The computer's model, and its graphics card

Read through the messages before you share them. They can contain names of your computer, networks and files.
