#!/usr/bin/env bash
# make-profile.sh REPO PROFILE [group,group] — turn the Veonar repo into an archiso profile.
# Boot files come from archiso's own example profile (releng), everything else from the repo.
set -euo pipefail
repo=$1 profile=$2 groups=${3:-}
here=$(dirname "$(realpath "${BASH_SOURCE[0]}")")
releng=${RELENG:-/usr/share/archiso/configs/releng}
root=$profile/airootfs
user=live password=live

say() { echo "  -> $*"; }
die() { echo "error: $*" >&2; exit 1; }
[[ -d $releng ]] || die "archiso's releng profile not found: $releng"
[[ ! -e $profile ]] || die "$profile already exists"
mkdir -p "$root"

# ---- packages ----
bash "$here/package-list.sh" "$repo" "$groups" > "$profile/packages.x86_64"
say "$(wc -l < "$profile/packages.x86_64") packages"

# For building and for the live system. CheckSpace fails inside a container.
sed '/^CheckSpace/d' "$repo/iso/pacman.conf" > "$profile/pacman.conf"
install -D -m 644 "$repo/iso/pacman.conf" "$root/etc/pacman.conf"

# ---- boot menu ----
cp -r "$releng/syslinux" "$releng/efiboot" "$profile/"
entries=$profile/efiboot/loader/entries
find "$entries" -type f ! -name '01-archiso-linux.conf' ! -name '*memtest86+x64.conf' -delete
[[ -f $entries/01-archiso-linux.conf ]] || die "archiso's boot entry has a new name"
sed -i '/^# Accessibility/,$d' "$profile/syslinux/archiso_sys-linux.cfg"
sed -i 's/Arch Linux install medium/Veonar live/; s/^MENU TITLE .*/MENU TITLE Veonar/; /^It allows you to install/d' \
    "$entries/01-archiso-linux.conf" "$profile"/syslinux/*.cfg
# Logo on the BIOS boot menu. The UEFI one (systemd-boot) can only show text.
[[ -f $profile/syslinux/splash.png ]] || die "archiso's boot menu picture has a new name"
install -m 644 "$repo/theme/logo/boot-splash.png" "$profile/syslinux/splash.png"
# Room for changes in the live session (RAM, only used when needed; default is 256 MB).
sed -i -E '/archisosearchuuid=/ s/$/ cow_spacesize=4G/' \
    "$entries/01-archiso-linux.conf" "$profile/syslinux/archiso_sys-linux.cfg"
grep -q cow_spacesize "$entries/01-archiso-linux.conf" || die "archiso's boot entry looks different now"
sed -i 's/^timeout .*/timeout 5/; s/^beep .*/beep off/' "$profile/efiboot/loader/loader.conf"

# ---- live system basics from archiso ----
for f in \
    etc/mkinitcpio.conf.d/archiso.conf \
    etc/pacman.d/hooks/uncomment-mirrors.hook \
    etc/pacman.d/hooks/zzzz99-remove-custom-hooks-from-airootfs.hook \
    etc/systemd/journald.conf.d/volatile-storage.conf \
    etc/systemd/system/pacman-init.service \
    etc/systemd/system/etc-pacman.d-gnupg.mount
do
    install -D -m 644 "$releng/airootfs/$f" "$root/$f"
done

# ---- /etc, as in install/system.sh, without what only an installed system needs ----
while IFS= read -r -d '' f; do
    rel=${f#"$repo/conf/"}
    case $rel in
        README.md|default/grub.d/*|mkinitcpio.conf.d/*) continue ;;
        systemd/system/grub-btrfsd*) continue ;;
    esac
    install -D -m 644 "$f" "$root/etc/$rel"
done < <(find "$repo/conf" -type f -print0)

# What bin/veonar-setup changes on an installed system: the firewall, and GNOME Keyring at login.
mkdir -p "$root/etc/ufw" "$root/etc/pam.d"
printf 'ENABLED=yes\nLOGLEVEL=low\n' > "$root/etc/ufw/ufw.conf"
cat > "$root/etc/pam.d/greetd" <<'EOF'
#%PAM-1.0

auth       required     pam_securetty.so
auth       requisite    pam_nologin.so
auth       include      system-local-login
auth       optional     pam_gnome_keyring.so
account    include      system-local-login
session    include      system-local-login
session    optional     pam_gnome_keyring.so auto_start
EOF

mkdir -p "$root/etc/veonar"
echo "This is the Veonar live system (veonar-install checks for this file)." > "$root/etc/veonar/live"
echo veonar > "$root/etc/hostname"
echo LANG=C.UTF-8 > "$root/etc/locale.conf"
ln -s /usr/share/zoneinfo/UTC "$root/etc/localtime"
dconf compile "$root/etc/dconf/db/local" "$root/etc/dconf/db/local.d"

# Straight to the desktop. Only once per boot: after logging out, the login screen appears.
cat >> "$root/etc/veonar/greetd.toml" <<EOF

# Live system only: log in without a password.
[initial_session]
command = "uwsm start hyprland.desktop"
user = "$user"
EOF

# ---- live user (password needed for the lock and login screen) ----
echo "root:x:0:0:root:/root:/usr/bin/zsh
$user:x:1000:1000:Veonar live:/home/$user:/usr/bin/zsh" > "$root/etc/passwd"
echo "root:!*:19000::::::
$user:$(openssl passwd -6 "$password"):19000::::::" > "$root/etc/shadow"
echo "root:x:0:root
wheel:x:998:$user
$user:x:1000:" > "$root/etc/group"
echo "root:::root
wheel:!*::$user
$user:!*::" > "$root/etc/gshadow"
mkdir -p "$root/etc/sudoers.d"
echo "$user ALL=(ALL:ALL) NOPASSWD: ALL" > "$root/etc/sudoers.d/veonar-live"

# ---- services ----
while read -r unit link; do
    [[ -z $unit || $unit == \#* ]] && continue
    mkdir -p "$(dirname "$root/etc/systemd/system/$link")"
    ln -s "/usr/lib/systemd/system/$unit" "$root/etc/systemd/system/$link"
done < "$repo/iso/services.txt"
mkdir -p "$root/etc/systemd/system/multi-user.target.wants"
ln -s /etc/systemd/system/pacman-init.service "$root/etc/systemd/system/multi-user.target.wants/"

# ---- programs and theme, as in install/system.sh and install/extras.sh ----
for f in "$repo"/bin/*; do install -D -m 755 "$f" "$root/usr/local/bin/${f##*/}"; done
for e in vi vim; do ln -s /usr/bin/nvim "$root/usr/local/bin/$e"; done
share=$root/usr/share/veonar
for f in shell.qml LoginView.qml Theme.qml hyprland.lua keyboard.lua veonar.png; do
    install -D -m 644 "$repo/core/greeter/$f" "$share/greeter/$f"
done
install -D -m 644 "$repo/theme/wallpapers/default.png" "$share/wallpapers/default.png"
for f in "$repo"/core/firefox/*.{json,css}; do install -D -m 644 "$f" "$share/firefox/${f##*/}"; done
install -D -m 644 "$repo/core/firefox/firefox.desktop" "$root/usr/local/share/applications/firefox.desktop"
gtk=$root/usr/local/share/themes/Veonar/gtk-3.0
install -D -m 644 "$repo/theme/gtk/veonar-gtk3.css" "$gtk/gtk.css"
install -D -m 644 "$repo/theme/gtk/gruvbox.css" "$gtk/gruvbox.css"
mkdir -p "$root/usr/share/icons"
tar -xJf "$repo/theme/cursors/Bibata-Modern-Classic.tar.xz" --no-same-owner -C "$root/usr/share/icons"
# Folder color: conf/pacman.d/hooks/veonar-papirus-folders.hook applies it during the build.
install -d "$root/var/lib/papirus-folders"
printf 'theme=Papirus-Dark\ncolor=yaru\n' > "$root/var/lib/papirus-folders/keep"

# ---- veonar-install, only on the ISO ----
install -D -m 755 "$repo/iso/live/veonar-install" "$root/usr/local/bin/veonar-install"
for f in archinstall.json plugin.py first-login.sh; do install -D -m 644 "$repo/iso/live/$f" "$share/install/$f"; done
install -D -m 644 "$repo/iso/live/veonar-install.desktop" "$root/usr/share/applications/veonar-install.desktop"

# ---- the repo itself and the links into it ----
# Only files git tracks: anything else in the folder (priv.zsh, .env, .git) stays private.
home=$root/home/$user
mkdir -p "$home/veonar" "$home/.cache/veonar"
touch "$home/.cache/veonar/upgraded"
git -c safe.directory='*' -C "$repo" ls-files -z > "$profile/tracked"
[[ -s $profile/tracked ]] || die "git lists no files in $repo"
while IFS= read -r -d '' f; do
    [[ -e $repo/$f || -L $repo/$f ]] && printf '%s\0' "$f"
done < "$profile/tracked" | tar -C "$repo" --null -T - -cf - | tar -C "$home/veonar" -xf -
rm "$profile/tracked"
say "repo copied: $(find "$home/veonar" -type f | wc -l) files"

while IFS= read -r line || [[ -n $line ]]; do
    line=${line%%#*}
    read -r src target <<< "$line"
    [[ -z $src ]] && continue
    [[ -e $home/veonar/$src ]] || die "install/links.txt: $src is not tracked by git"
    target=$home/${target#\~/}
    mkdir -p "$(dirname "$target")"
    ln -s "/home/$user/veonar/$src" "$target"
done < "$repo/install/links.txt"

# ---- profiledef.sh; archiso drops file modes, so list every one that matters ----
{
    cat <<'EOF'
#!/usr/bin/env bash
# shellcheck disable=SC2034
iso_name="veonar"
iso_label="VEONAR_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="Veonar <https://veonar.io>"
iso_application="Veonar live"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="veonar"
buildmodes=('iso')
bootmodes=('bios.syslinux' 'uefi.systemd-boot')
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '15' '-b' '1M')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/gshadow"]="0:0:400"
  ["/etc/sudoers.d"]="0:0:750"
  ["/etc/sudoers.d/veonar-live"]="0:0:440"
EOF
    find "$root/usr/local/bin" -type f -printf '  ["/usr/local/bin/%P"]="0:0:755"\n'
    find "$home/veonar" -type f -perm /111 -printf "  [\"/home/$user/veonar/%P\"]=\"1000:1000:755\"\n"
    echo ')'
} > "$profile/profiledef.sh"
bash -n "$profile/profiledef.sh"
say "profile ready: $profile"
