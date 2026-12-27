# Try Veonar in a virtual machine

There are two ways to install, and both are worth testing: from Veonar's live ISO, and with `install.sh` on plain Arch. Both need `qemu-full` and `edk2-ovmf` (`veonar-setup add virtualization`), about 60 GB of space and an hour or so. The checks at the end are the same.

## From Veonar's live ISO

Download the ISO into `iso/out/`, in a copy of Veonar's repository:

```bash
mkdir -p iso/out
curl -L -o iso/out/veonar-x86_64.iso https://repo.veonar.io/iso/veonar-x86_64.iso
curl -s https://repo.veonar.io/iso/sha256sums.txt | grep ' veonar-x86_64.iso' | (cd iso/out && sha256sum -c)
```

To test your own changes, build one instead ([iso/README.md](../iso/README.md)). Then start it with an empty test disk:

```bash
iso/run-vm.sh --disk
```

In the live session, start **Install Veonar** from the launcher. Choose the disk (`/dev/vda`), an account, and tick `containers`; leave the rest or change it. After the summary and the countdown it installs everything. At the end, answer `n` to restarting, close the window, and shut the machine down. Then start the installed system:

```bash
iso/run-vm.sh --installed
```

The login screen should come up without anything asked. Go on with [What to check](#what-to-check).

## On plain Arch, with install.sh

This installs plain Arch first and then Veonar on top, as on a real computer with Arch already on it.

### 1. Arch's ISO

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

### 2. archinstall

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

### 3. Veonar

Log in, and install as in the [installation guide](install.md#on-an-existing-arch-system). `script` also writes down what happens:

```bash
curl -fsSLO https://git.flouda.net/veonar/veonar/raw/branch/main/install.sh
script -c 'bash install.sh' ~/install.log
```

Tick `containers` in the list, and take the suggested answers. Then run `veonar-setup install` a second time: nothing should be left to do. Restart with `reboot`.

## What to check

In a terminal on the new desktop:

```bash
curl -fsSL https://git.flouda.net/veonar/veonar/raw/branch/main/install/check-installed.sh | bash
```

By hand:

- The login screen appears, and logging in starts the desktop with bar and wallpaper
- `Super` + `Enter`, `Super` + `D`, `Super` + `/`, `Super` + `P` and `Ctrl` + `Alt` + `L` work
- Firefox, the file manager, Neovim and VS Code open, and have Veonar's colors
- Neovim gets its plugins at the first start, without errors
- `nerdctl run --rm hello-world` works, if you chose `containers`. After the ISO, `systemctl --user status containerd` shows it running from the first login on
- `nerdctl run --rm --init alpine echo ok` prints `ok`: the init for containers (`/usr/local/bin/tini`, a link to `catatonit`) works
- GRUB has a submenu with snapshots, and one of them starts
- Going back works: [updates.md](updates.md#go-back-to-an-older-system)
- Going back works **past a kernel update**:
  1. Install an older `linux` and `linux-headers` from the [Arch Linux Archive](https://archive.archlinux.org/packages/l/linux/) with `sudo pacman -U`, and restart. `uname -r` shows the older one
  2. Upgrade with `sudo pacman -Syu`, and restart. `uname -r` shows the new one
  3. Start the snapshot from before the upgrade: the older kernel again, and the desktop works
  4. Restart normally, without a rollback: the boot menu still lists the snapshots
  5. Start the snapshot again, run `sudo veonar-rollback`, and restart normally: still the older kernel
- With the group `virtualization`: `findmnt /var/lib/libvirt` shows `@libvirt`. A machine made after a snapshot is still there after going back to it, and starts
- After a rollback, `ls /var/lib/pacman/db.lck` finds nothing, and `sudo pacman -Syu` works
- GRUB can be repaired from the ISO: delete `/efi/EFI/BOOT/BOOTX64.EFI` in the VM and restart. It doesn't start any more. Then start the ISO with the same disk, and follow [There is no boot menu](problems.md#there-is-no-boot-menu)
- Going back works after GRUB was installed again: `sudo grub-install --target=x86_64-efi --efi-directory=/efi --boot-directory=/efi --removable` (on plain Arch `--bootloader-id=GRUB` instead of `--removable`), then roll back to a snapshot from before, and restart

Not a fault in a virtual machine: the bar may show no temperature, because there is no sensor.

To look into it from your own computer, run `sudo pacman -S --needed openssh`, `sudo systemctl start sshd` and `sudo ufw allow ssh` in the machine, then `ssh -p 2222 USER@localhost` outside.

## With virt-manager instead

Choose "Customize configuration before install": UEFI, 4 CPUs, 8 GB or more, a 60 GB virtio disk, Virtio video with **3D acceleration** (Hyprland needs it), and Spice with **OpenGL** and listen type "None". With an Nvidia card in your computer it may stop with `eglInitialize failed`. Create it on the user session then: File → Add Connection → *QEMU/KVM user session*.
