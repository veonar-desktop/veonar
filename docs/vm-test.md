# Try Veonar in a virtual machine

This installs plain Arch first and then Veonar on top, as on a real computer. It needs `qemu-full` and `edk2-ovmf` (`veonar-setup add virtualization`), about 40 GB of space and an hour or so.

## 1. Arch's ISO

```bash
cd ~/veonar
curl -L -o iso/out/archlinux-x86_64.iso https://geo.mirror.pkgbuild.com/iso/latest/archlinux-x86_64.iso
curl -s https://geo.mirror.pkgbuild.com/iso/latest/sha256sums.txt | grep ' archlinux-x86_64.iso' | (cd iso/out && sha256sum -c)
```

The last line must say `OK`. Then start the machine:

```bash
iso/run-vm.sh --arch
```

It gets all keyboard shortcuts while the mouse is over it.

## 2. archinstall

Run `archinstall`. The same answers fit a real computer:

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

Afterwards choose to shut down, or run `poweroff`. Keep this state, so you can repeat the rest without `archinstall`:

```bash
iso/run-vm.sh --arch-save
iso/run-vm.sh --arch-installed
```

`iso/run-vm.sh --arch-reset` goes back to it.

## 3. Veonar

Log in, and install as in the [README](../README.md#install). `script` also writes down what happens:

```bash
curl -fsSLO https://git.flouda.net/veonar/veonar/raw/branch/main/install.sh
script -c 'bash install.sh' ~/install.log
```

Tick `containers` in the list, and take the suggested answers. Then run `veonar-setup install` a second time: nothing should be left to do. Restart with `reboot`.

## 4. What to check

In a terminal on the new desktop:

```bash
curl -fsSL https://git.flouda.net/veonar/veonar/raw/branch/main/install/check-installed.sh | bash
```

By hand:

- The login screen appears, and logging in starts the desktop with bar and wallpaper
- `Super` + `Enter`, `Super` + `D`, `Super` + `/`, `Super` + `P` and `Ctrl` + `Alt` + `L` work
- Firefox, the file manager, Neovim and VS Code open, and have Veonar's colors
- Neovim gets its plugins at the first start, without errors
- `nerdctl run --rm hello-world` works, if you chose `containers`
- GRUB has a submenu with snapshots, and one of them starts
- Going back works: [snapshots.md](snapshots.md)
- Without the repository everything still works: `mv ~/veonar ~/veonar-away`, then restart

Not a fault in a virtual machine: the bar may show no temperature, because there is no sensor.

To look into it from your own computer, run `sudo pacman -S --needed openssh`, `sudo systemctl start sshd` and `sudo ufw allow ssh` in the machine, then `ssh -p 2222 USER@localhost` outside.

## With virt-manager instead

Choose "Customize configuration before install": UEFI, 4 CPUs, 8 GB or more, a 60 GB virtio disk, Virtio video with **3D acceleration** (Hyprland needs it), and Spice with **OpenGL** and listen type "None". With an Nvidia card in your computer it may stop with `eglInitialize failed`. Create it on the user session then: File → Add Connection → *QEMU/KVM user session*.
