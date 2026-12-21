# Install Veonar

There are two ways:

- **[From the live ISO](#from-the-live-iso)**, for a computer that gets a new system. It can be tried first, and installs in one step.
- **[On an existing Arch system](#on-an-existing-arch-system)**, with one command.

Both install the same packages, and later both are updated in the same way.

## Before you start

- A 64-bit computer that starts with **UEFI**. The installer stops on one that starts in the old BIOS mode.
- An internet connection. The packages are downloaded while installing, which is several GB.
- **Secure Boot turned off** in the computer's firmware settings: the ISO isn't signed for it.
- For the ISO: a USB stick of 4 GB or more, and **a backup**. Both the stick and the disk you install on are erased.

## From the live ISO

### 1. Get the ISO

**[Download the newest ISO](https://repo.veonar.io/iso/veonar-x86_64.iso)** (about 3.4 GB). [All files](https://repo.veonar.io/iso/) are there too: the ISO before it, the checksums and the signatures.

Then check it. In the folder with the ISO, this must say `OK`:

```bash
curl -fsSO https://repo.veonar.io/iso/sha256sums.txt
sha256sum --ignore-missing -c sha256sums.txt
```

That shows the download is complete. The signature shows it really comes from Veonar:

```bash
curl -fsSO https://repo.veonar.io/iso/veonar-x86_64.iso.sig
curl -fsSL https://git.flouda.net/veonar/veonar/raw/branch/main/keys/veonar.asc | gpg --import
gpg --verify veonar-x86_64.iso.sig
```

It must say `Good signature`, and the primary key's fingerprint must be the one in [keys/README.md](../keys/README.md). The warning that the key isn't certified is normal: it only means that you haven't marked it as trusted yourself.

You can also [build the ISO yourself](../iso/README.md).

### 2. Write it to a USB stick

Plug the stick in, and find its name. It's the one with the right size and `usb` in the last column, for example `sdb`:

```bash
lsblk -d -o NAME,SIZE,MODEL,TRAN
```

Then write the ISO to it, with your file and your stick's name. **Everything on the stick is lost**, and a wrong name erases another disk:

```bash
sudo dd if=veonar-x86_64.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

### 3. Try it

Start the computer from the stick; the key for the boot menu is often `F12`, `F11`, `F8` or `Esc`. Veonar's desktop appears without logging in. Nothing on your computer is changed until you install.

- `Super` + `/` shows all shortcuts, `Super` + `D` opens the launcher.
- The screen lock's password is `live`.
- Nvidia cards run on the open-source driver here. Nvidia's own comes with the installation.

A network cable works by itself. For Wi-Fi, click the network icon in the bar and choose your network. In a terminal (`Super` + `Enter`), `nmtui` does the same with "Activate a connection". The new system gets this connection too.

### 4. Install it

Open the launcher and start **Install Veonar**. One menu asks everything. Only the disk and the account have to be filled in:

![The installer: the entries on the left, the summary of what was chosen on the right](images/installer.webp)

| Entry | |
|---|---|
| **Disk** | The disk Veonar goes on. It uses all of it, and **everything on it is erased**. The page shows what is on each disk now |
| **Keyboard** | The layout, and whether Caps Lock and Escape are swapped. Veonar suggests swapping them. Choose this before the account: the password is typed with it |
| **Language** | The system's language and formats, English (US) unless you change it |
| **Timezone** | UTC unless you change it |
| **Computer name** | `veonar` unless you change it |
| **Account** | Your user name and password. The account can use `sudo`; root gets no password of its own |
| **Optional groups** | More programs, see [below](#groups). `nvidia` is already ticked if you have an Nvidia card |

**Install** shows a summary of it all. Press Enter there, and after a short countdown the disk is erased. `Ctrl` + `C` during the countdown is the last chance to stop: it asks whether to abort. The rest runs by itself; how long it takes depends mostly on your internet connection.

At the end it asks whether to restart. Take out the stick, and say yes.

These parts are the same on every computer, so the installer doesn't ask about them:

| | |
|---|---|
| Disk layout | 512 MiB for the EFI partition, the rest btrfs with compression. Snapshots need btrfs |
| Encryption | None |
| Start | GRUB, which can also start older snapshots |
| Kernel | `linux` |
| Network | NetworkManager |
| Swap | In compressed memory (zram), no swap partition |

### 5. Log in

Veonar's login screen appears, and nothing more is asked. If you ticked `containers`, they are set up in the background when you log in for the first time.

Go on with the [first steps](first-steps.md).

### If it stops

The window stays open and shows the error. The whole log is in `/var/log/archinstall/install.log`, until you restart.

If it says that Arch is installed but Veonar isn't, the disk is fine and only Veonar's part is missing. Restart without the stick, log in, and run the command from the next section.

## On an existing Arch system

You need a normal user that has `sudo`, and the setup that Veonar supports: UEFI, **btrfs with subvolumes**, and **GRUB**. These [answers in `archinstall`](vm-test.md#2-archinstall) give you that.

As your normal user:

```bash
curl -fsSL https://git.flouda.net/veonar/veonar/raw/branch/main/install.sh | bash
```

1. It adds Veonar's package repository and key to pacman, and turns on Arch's `[multilib]`, which Steam and Nvidia's 32-bit driver need.
2. It lists the [optional groups](#groups). Type numbers to tick them, and Enter when it's right.
3. pacman shows all the packages, and asks once.
4. Then the settings: it asks before each change, and Enter takes the suggested answer. One of them moves the kernel into the btrfs part of the disk, so that snapshots contain it.
5. Restart, and Veonar's login screen appears.

It's safe to run again: what is in place stays as it is. Files it replaces are kept with the ending `.veonar-bak`.

### Read it first

```bash
curl -fsSLO https://git.flouda.net/veonar/veonar/raw/branch/main/install.sh
less install.sh
bash install.sh --dry-run
bash install.sh
```

`--dry-run` only shows what would change first. The groups can also be named instead of ticked: `bash install.sh --with nvidia,containers`.

### By hand

1. Download [Veonar's key](../keys/veonar.asc) and look at its fingerprint. It must be the one in [keys/README.md](../keys/README.md):

   ```bash
   curl -fsSLO https://git.flouda.net/veonar/veonar/raw/branch/main/keys/veonar.asc
   gpg --show-keys veonar.asc
   ```

   Then let pacman trust it:

   ```bash
   sudo pacman-key --add veonar.asc
   sudo pacman-key --lsign-key 4F98A6FA852946147257CFEED2FA34F00591F225
   ```

2. Copy [conf/pacman.d/veonar.conf](../conf/pacman.d/veonar.conf) to `/etc/pacman.d/`, and add this line to `/etc/pacman.conf`, above `[core]`:

   ```
   Include = /etc/pacman.d/veonar*.conf
   ```

3. Install the rest:

   ```bash
   sudo pacman -Syu --overwrite etc/pacman.d/veonar.conf veonar-keyring veonar-conf
   veonar-setup install
   ```

## Groups

These are always installed. You can remove any of their packages later:

| Group | |
|---|---|
| `system` | Kernel, firmware and basic tools |
| `apps` | Firefox, Chromium, Element, LibreOffice, a file manager, a video player and other apps for every day |
| `terminal` | zsh, tmux, Neovim and many small tools |
| `dev` | VS Code, lazygit, Node.js, uv and other development tools |
| `boot` | GRUB and snapshots |
| `firewall` | ufw, which blocks connections from outside |

These are optional:

| Group | |
|---|---|
| `nvidia` | Nvidia's driver and its settings |
| `ai` | Local AI models with Ollama and llama.cpp. Needs `nvidia` |
| `containers` | Containers with `nerdctl`, without Docker and without root |
| `virtualization` | Virtual machines with virt-manager |
| `creative` | GIMP, Kdenlive, FreeCAD and Godot |
| `gaming` | Steam, Protontricks, MangoHud and LACT |
| `mail` | Thunderbird |
| `tailscale` | Tailscale VPN |
| `fonts` | All Nerd Fonts, about 8 GB. Veonar itself doesn't need them |

What exactly is in a group is in [packages/](../packages). To add one later:

```bash
veonar-setup add containers
```

Without a name, `veonar-setup add` lists them.
