#!/usr/bin/env bash
# Runs inside the builder container (see iso/README.md).
#   build.sh [--with group,group]   build the ISO into /out
#   build.sh --packages [--with …]  only print the package list
set -euo pipefail
here=$(dirname "$(realpath "${BASH_SOURCE[0]}")")
groups='' only_packages=0
while (( $# )); do
    case $1 in
        --with)     groups=${2:?--with needs a list}; shift ;;
        --packages) only_packages=1 ;;
        *) echo "unknown option: $1" >&2; exit 1 ;;
    esac
    shift
done

if (( only_packages )); then exec bash "$here/package-list.sh" /veonar "$groups"; fi

# In a rootless container, root is only root inside it, and the mounts would fail later.
if [[ $(awk 'NR==1 {print $3}' /proc/self/uid_map) != 4294967295 ]]; then
    echo "error: rootless container — run it with sudo (see iso/README.md)" >&2
    exit 1
fi

empty_work() { find /work -xdev -mindepth 1 -delete; }
trap empty_work EXIT
empty_work

echo "==> Profile"
bash "$here/make-profile.sh" /veonar /work/profile "$groups"

echo "==> Keyring"
pacman -Sy --noconfirm --needed archlinux-keyring
# Veonar's key, for its own packages. The main key, as in keys/README.md
pacman-key --init
pacman-key --add /veonar/keys/veonar.asc
pacman-key --lsign-key 4F98A6FA852946147257CFEED2FA34F00591F225

echo "==> Installer"
# veonar-install is built on archinstall's library, which changes between versions: stop here
# if it no longer fits the archinstall the ISO gets.
pacman -S --noconfirm --needed archinstall
VEONAR_REPO=/veonar python3 /veonar/iso/live/veonar-install --check

echo "==> ISO"
mkdir /work/iso
mkarchiso -v -w /work/tmp -o /work/iso /work/profile

# Only a finished ISO reaches iso/out, owned by whoever owns that folder.
cd /work/iso
for f in *.iso; do
    sha256sum "$f" > "$f.sha256"
    install -m 644 -o "$(stat -c %u /out)" -g "$(stat -c %g /out)" "$f" "$f.sha256" /out/
    echo "==> Done: iso/out/$f ($(du -h "$f" | cut -f1))"
done
