# Try Veonar in a virtual machine

## The machine

In virt-manager, choose "Customize configuration before install":

| Setting | Value |
|---|---|
| Image | The latest Arch ISO |
| Firmware | **UEFI** |
| CPUs, memory | 4, and 8 GB or more |
| Disk | 60 GB, virtio |
| Video | Virtio with **3D acceleration**: Hyprland needs it |
| Display | Spice with **OpenGL**, listen type "None" |

With an Nvidia card in your computer, the machine may stop with `eglInitialize failed`. Create it on the user session then: File → Add Connection → *QEMU/KVM user session*.

## archinstall

The same answers fit a real computer:

| Option | Choice |
|---|---|
| Disk | Best-effort, **btrfs**, subvolumes: yes, compression: yes |
| Btrfs snapshots | Leave empty, Veonar sets them up |
| Bootloader | **GRUB** |
| User | A normal user **with sudo** |
| Profile | **Minimal** |
| Kernel | `linux` |
| Network | **NetworkManager** |
| Additional packages | `git` |

Restart, log in, and take a snapshot of the virtual machine to come back to.

## Install

As in the [README](../README.md#install). Say no to `nvidia` and `ai`. Run `./install.sh` a second time afterwards: every line should say `ok`, because nothing is left to do. Then restart.

## What to check

- GRUB has a submenu with snapshots
- The login screen appears, and logging in starts the desktop with bar and wallpaper
- `Super` + `Enter`, `Super` + `D`, `Super` + `/`, `Super` + `P` and `Ctrl` + `Alt` + `L` work. If nothing happens, your own desktop may be catching the keys
- `systemctl --failed` lists nothing
- `sudo ufw status` says active, and `sudo snapper list-configs` shows `root` and `home`
- After `sudo pacman -Syu` with an update, `sudo snapper list` has two new snapshots
- `nerdctl run --rm hello-world` works, if you chose `containers`
- Going back works: [snapshots.md](snapshots.md)

Not a fault in a virtual machine: the bar may show no temperature, because there is no sensor.
