#!/usr/bin/env bash
# install/packages.sh — install Veonar's packages from packages/*.txt

# Always installed
DEFAULT_GROUPS=(apps terminal dev boot firewall)
OPTIONAL_GROUPS=(nvidia ai containers virtualization creative gaming mail tailscale fonts)

# Fills SELECTED_GROUPS from --with, or by asking.
select_groups() {
    SELECTED_GROUPS=()
    if [[ -n ${WITH_GROUPS:-} ]]; then
        IFS=, read -r -a SELECTED_GROUPS <<< "$WITH_GROUPS"
    else
        local has_nvidia=n group default names
        # PCI vendor 0x10de = NVIDIA (no lspci needed)
        grep -qs 0x10de /sys/bus/pci/devices/*/vendor && has_nvidia=y
        for group in "${OPTIONAL_GROUPS[@]}"; do
            default=n
            [[ $group == nvidia ]] && default=$has_nvidia
            # Already there, for example from an earlier run
            mapfile -t names < <(read_list "$VEONAR_DIR/packages/$group.txt" official)
            if pacman -T "${names[@]}" >/dev/null 2>&1; then default=y; fi
            confirm "Install optional group '$group'? ($(sed -n '1s/^# Optional: //p' "$VEONAR_DIR/packages/$group.txt"))" "$default" \
                && SELECTED_GROUPS+=("$group")
        done
    fi

    local g
    for g in "${!SELECTED_GROUPS[@]}"; do
        if [[ " ${DEFAULT_GROUPS[*]} " == *" ${SELECTED_GROUPS[g]} "* ]]; then
            info "group '${SELECTED_GROUPS[g]}' is always installed"
            unset "SELECTED_GROUPS[g]"
        fi
    done
    for g in "${SELECTED_GROUPS[@]}"; do
        [[ -f $VEONAR_DIR/packages/$g.txt ]] || die "unknown group: $g"
    done
    if [[ " ${SELECTED_GROUPS[*]} " == *' ai '* && " ${SELECTED_GROUPS[*]} " != *' nvidia '* ]]; then
        warn "group 'ai' uses CUDA and expects 'nvidia' as well"
    fi
    info "groups: ${DEFAULT_GROUPS[*]} ${SELECTED_GROUPS[*]}"
}

# What the installer copied before Veonar had packages for it. pacman doesn't know these files
# and would refuse to install over them.
OLD_COPIES=(
    /usr/share/veonar/wallpapers/default.png
    '/usr/share/icons/Bibata-Modern-Classic/*'
    /etc/gtk-3.0/settings.ini
    /etc/xdg/kdeglobals
    /etc/xdg/kdenliverc
    /etc/xdg/veonar/qt.qss
    /etc/xdg/veonar/arrow-down.svg
    /etc/xdg/mimeapps.list
    /etc/dconf/db/local.d/00-veonar
    /etc/dconf/profile/user
    /etc/default/grub.d/veonar.cfg
    /etc/firefox/policies/policies.json
    /etc/mkinitcpio.conf.d/veonar.conf
    /etc/mkinitcpio.conf.d/nvidia.conf
    /etc/modprobe.d/nvidia.conf
    /etc/pacman.d/veonar.conf
    /etc/veonar/greetd.toml
    '/usr/share/veonar/greeter/*'
    '/usr/share/veonar/firefox/*'
)

# replace_old_copies — fills REPLACE with the pacman options for those that are still there and
# belong to no package. A file in /etc that isn't Veonar's version is kept as FILE.veonar-bak.
replace_old_copies() {
    local f path dir backup
    REPLACE=()
    for f in "${OLD_COPIES[@]}"; do
        path=${f%/\*}
        [[ -e $path ]] || continue
        if pacman -Qqo "$path" >/dev/null 2>&1; then continue; fi
        REPLACE+=(--overwrite "${f#/}")

        [[ $f == /etc/* ]] || continue
        backup=$f.veonar-bak
        # dconf reads every file in its folder, backups too
        if [[ $f == /etc/dconf/* ]]; then backup=/etc/dconf/${f##*/}.veonar-bak; fi
        if [[ -e $backup ]]; then continue; fi
        for dir in theme/etc conf nvidia; do
            if cmp -s "$VEONAR_DIR/$dir/${f#/etc/}" "$f"; then continue 2; fi
        done
        run sudo cp -a "$f" "$backup"
    done
}

# Copies in places where they would win over the package's files.
remove_old_copies() {
    local f old=()
    for f in brightness firefox greeter rollback updates upgrade vram; do
        old+=("/usr/local/bin/veonar-$f" "/usr/local/bin/veonar-$f.veonar-bak")
    done
    # Backups of Veonar's own earlier files
    old+=(/usr/share/veonar/{greeter,firefox}/*.veonar-bak)
    for f in "${old[@]}"; do
        if [[ -e $f ]]; then run sudo rm -f "$f"; fi
    done
    f=/usr/local/share/applications/firefox.desktop
    if grep -qs '^Exec=veonar-firefox' "$f"; then
        run sudo rm -f "$f" "$f.veonar-bak"
        # It lists the entries in that folder
        if [[ -e ${f%/*}/mimeinfo.cache ]]; then run sudo update-desktop-database -q "${f%/*}"; fi
    fi
    f=/etc/systemd/system/greetd.service.d/veonar.conf
    if [[ -e $f ]]; then
        run sudo rm -f "$f" "$f.veonar-bak"
        run sudo systemctl daemon-reload
    fi
    if [[ -d /usr/local/share/themes/Veonar ]]; then
        run sudo rm -r /usr/local/share/themes/Veonar
    fi
    if [[ -e /usr/local/bin/papirus-folders ]]; then
        run sudo rm /usr/local/bin/papirus-folders
    fi
    if [[ -e /etc/pacman.d/hooks/veonar-papirus-folders.hook ]]; then
        run sudo rm /etc/pacman.d/hooks/veonar-papirus-folders.hook
    fi
    if [[ -e /usr/local/bin/veonar-setup ]]; then
        run sudo rm -f /usr/local/bin/veonar-setup /usr/local/bin/veonar-setup.veonar-bak
    fi
    if [[ -e /etc/systemd/system/grub-btrfsd.service.d/veonar.conf ]]; then
        run sudo rm /etc/systemd/system/grub-btrfsd.service.d/veonar.conf
        run sudo systemctl daemon-reload
    fi
    # Not needed: ddcutil loads the module itself
    if [[ $(cat /etc/modules-load.d/i2c.conf 2>/dev/null) == i2c-dev ]]; then
        run sudo rm /etc/modules-load.d/i2c.conf
    fi
}

step_packages() {
    step "Installing packages"

    # pacman.conf first: groups nvidia and gaming need [multilib]. veonar-setup shows the
    # changes and asks; what it needs has to be in place before.
    # (Once veonar-conf is installed, the first file is its business.)
    if ! pacman -Q veonar-conf >/dev/null 2>&1; then
        install_system_file "$VEONAR_DIR/conf/pacman.d/veonar.conf" /etc/pacman.d/veonar.conf
    fi
    install_system_file "$VEONAR_DIR/keys/veonar.asc" /usr/share/veonar/veonar.asc
    veonar_setup pacman

    select_groups

    local lists=("$VEONAR_DIR/packages/system.txt")
    local g
    for g in "${DEFAULT_GROUPS[@]}" "${SELECTED_GROUPS[@]}"; do lists+=("$VEONAR_DIR/packages/$g.txt"); done

    local official=() aur=() f
    for f in "${lists[@]}"; do
        mapfile -t -O "${#official[@]}" official < <(read_list "$f" official)
        mapfile -t -O "${#aur[@]}" aur < <(read_list "$f" aur)
    done

    # Veonar's own packages. A dry-run on a new system doesn't have the repository yet.
    if (( ! ${DRY_RUN:-0} )) && ! grep -qx veonar <<< "$(pacman-conf --repo-list)"; then
        die "Veonar's packages come from its own repository. Run this again and say yes to it"
    fi
    official+=(veonar)    # the desktop, with everything in desktop.txt
    # Where pacman would ask which one of several to take
    mapfile -t -O "${#official[@]}" official \
        < <("$VEONAR_DIR/bin/veonar-setup" --choices desktop "${DEFAULT_GROUPS[@]}" "${SELECTED_GROUPS[@]}")
    if [[ " ${SELECTED_GROUPS[*]} " == *' nvidia '* ]] || pacman -Q nvidia-utils >/dev/null 2>&1; then
        official+=(veonar-nvidia)
    fi

    info "${#official[@]} packages, and what they need"

    # Veonar uses no AUR. Only your own packages.txt (veonar-personal) may list AUR packages.
    (( ${#aur[@]} == 0 )) || die "AUR packages in Veonar's lists: ${aur[*]}"

    # An earlier version of this file names a command in /usr/local/bin, and pacman would keep it.
    if ! pacman -Q veonar-core >/dev/null 2>&1 && [[ -e /etc/veonar/greetd.toml ]]; then
        install_system_file "$VEONAR_DIR/conf/veonar/greetd.toml" /etc/veonar/greetd.toml
    fi
    replace_old_copies
    run sudo pacman -Syu --needed "${REPLACE[@]}" "${official[@]}"
    remove_old_copies
}
