#!/usr/bin/env bash
# check-installed.sh — is everything in place after installing and a restart? Changes nothing.
# Run it as your normal user inside the desktop. It asks for the sudo password, to read.
set -uo pipefail

failed=0
good() { printf '  ok  %s\n' "$*"; }
bad()  { printf '  XX  %s\n' "$*"; failed=$((failed + 1)); }
note() { printf '  --  %s\n' "$*"; }
# try TEXT CMD... — good if the command succeeds
try()  { local text=$1; shift; if "$@" >/dev/null 2>&1; then good "$text"; else bad "$text"; fi; }
# none TEXT OUTPUT — good if there is no output
none() { if [[ -z $2 ]]; then good "$1"; else bad "$1:"; sed 's/^/        /' <<< "$2"; fi; }
on_btrfs() { [[ $(findmnt -no FSTYPE "$1") == btrfs ]]; }

[[ $EUID -ne 0 ]] || { echo "run this as your normal user" >&2; exit 1; }
sudo -v || exit 1
setup=$(command -v veonar-setup) || setup=false

echo "Packages"
mapfile -t own < <(pacman -Qq | grep -E '^veonar(-|$)')
for p in veonar veonar-{artwork,boot,conf,core,dotfiles,keyring,theme}; do try "$p" pacman -Q "$p"; done
none "no file of them was changed" "$(LC_ALL=C pacman -Qkk "${own[@]}" 2>&1 | grep -vE ' 0 altered files|^backup file')"
none "nothing in the package database is broken" "$(LC_ALL=C pacman -Dk 2>&1 | grep -v 'No database errors')"
none "no settings wait to be merged" "$(sudo find /etc -name '*.pacnew' -o -name '*.pacsave' 2>/dev/null)"
while read -r name _; do bad "group $name is not complete"; done \
    < <("$setup" add 2>/dev/null | sed -n '/Default groups/,/Optional groups/p' | grep '^  [a-z]' | grep -v ' — installed$')

echo "Starting up"
try "GRUB shows Veonar's theme" sudo grep -q themes/poly-dark /boot/grub/grub.cfg
try "GRUB starts the kernel" sudo grep -qE '^[[:space:]]*linux[[:space:]].*vmlinuz-linux' /boot/grub/grub.cfg
try "the startup image can open snapshots" bash -c 'set -o pipefail; sudo lsinitcpio -l /boot/initramfs-linux.img | grep -x hooks/grub-btrfs-overlayfs'
if on_btrfs /; then
    try "the kernel is part of the snapshots" bash -c '! findmnt /boot && sudo test -s /boot/vmlinuz-linux'
    try "GRUB is on the EFI partition" bash -c '[[ -L /boot/grub && $(sudo findmnt -nT /boot/grub/grub.cfg -o FSTYPE) == vfat ]]'
    try "snapshots of /" bash -c '[[ -f /etc/snapper/configs/root ]] && findmnt /.snapshots'
    if sudo snapper -c root --csvout list --columns number 2>/dev/null | grep -q '^[1-9]'; then
        try "GRUB lists snapshots" sudo grep -q submenu /boot/grub/grub-btrfs.cfg
    else note "no snapshots yet: the first one comes with the next pacman run"; fi
else note "/ isn't btrfs: no snapshots"; fi
if on_btrfs /home; then try "snapshots of /home" bash -c '[[ -f /etc/snapper/configs/home ]] && findmnt /home/.snapshots'; else note "/home isn't a btrfs subvolume: no snapshots"; fi

echo "Services"
none "no system service failed" "$(systemctl --failed --no-legend --plain)"
none "no service of yours failed" "$(systemctl --user --failed --no-legend --plain)"
for u in greetd NetworkManager bluetooth power-profiles-daemon ufw cups.socket snapper-timeline.timer snapper-cleanup.timer grub-btrfsd; do
    try "$u is on" systemctl is-enabled "$u"
done
try "the firewall is active" bash -c 'sudo LC_ALL=C ufw status | grep -q "Status: active"'

echo "Desktop"
try "Hyprland runs" pgrep -x Hyprland
try "the shell runs" bash -c 'pgrep -x qs || pgrep -x quickshell'
try "sound server runs" systemctl --user is-active pipewire wireplumber
try "app portals run" systemctl --user is-active xdg-desktop-portal
try "the login unlocked the keyring" bash -c 'busctl --user get-property org.freedesktop.secrets /org/freedesktop/secrets/collection/login org.freedesktop.Secret.Collection Locked | grep -q "b false"'
try "zsh is your shell" bash -c 'getent passwd "$(id -un)" | grep -q "/zsh$"'
try "the language is set up" bash -c 'l=$(sed -n "s/^LANG=//p" /etc/locale.conf | tr -d \"); locale -a | grep -qix "${l/.UTF-8/.utf8}"'
links=$(find ~ -maxdepth 6 -type l \( -lname '*/veonar/core/*' -o -lname '*/veonar/dotfiles/*' -o -lname '*/veonar/theme/*' \) 2>/dev/null)
if [[ -n $links ]]; then note "veonar-dev is on: $(wc -l <<< "$links") links into the repository"; else good "nothing depends on the repository's folder"; fi

echo "veonar-setup"
none "nothing left to do" "$("$setup" --dry-run 2>&1 | grep -E 'would|!!|xx')"

echo
if (( failed )); then echo "$failed not in order"; exit 1; fi
echo "Everything is in place"
