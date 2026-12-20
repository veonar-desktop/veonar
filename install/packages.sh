#!/usr/bin/env bash
# install/packages.sh — install Veonar's packages from packages/*.txt

OPTIONAL_GROUPS=(nvidia ai dev creative gaming mail tailscale fonts)

# Fills SELECTED_GROUPS from --with, or by asking.
select_groups() {
    SELECTED_GROUPS=()
    if [[ -n ${WITH_GROUPS:-} ]]; then
        IFS=, read -r -a SELECTED_GROUPS <<< "$WITH_GROUPS"
    else
        local has_nvidia=n group default
        # PCI vendor 0x10de = NVIDIA (no lspci needed)
        grep -qs 0x10de /sys/bus/pci/devices/*/vendor && has_nvidia=y
        for group in "${OPTIONAL_GROUPS[@]}"; do
            default=n
            [[ $group == nvidia ]] && default=$has_nvidia
            confirm "Install optional group '$group'? ($(head -1 "$VEONAR_DIR/packages/$group.txt" | sed 's/^# //'))" "$default" \
                && SELECTED_GROUPS+=("$group")
        done
    fi

    local g
    for g in "${SELECTED_GROUPS[@]}"; do
        [[ -f $VEONAR_DIR/packages/$g.txt ]] || die "unknown group: $g"
    done
    if [[ " ${SELECTED_GROUPS[*]} " == *' ai '* && " ${SELECTED_GROUPS[*]} " != *' nvidia '* ]]; then
        warn "group 'ai' uses CUDA and expects 'nvidia' as well"
    fi
    info "groups: base terminal ${SELECTED_GROUPS[*]}"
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
)

# keep_own_settings — if one of those files in /etc isn't Veonar's version, keep it as
# FILE.veonar-bak before the package replaces it.
keep_own_settings() {
    local f
    for f in "${OLD_COPIES[@]}"; do
        [[ $f == /etc/* && -f $f && ! -e $f.veonar-bak ]] || continue
        cmp -s "$VEONAR_DIR/theme$f" "$f" || run sudo cp -a "$f" "$f.veonar-bak"
    done
}

# Copies in places where they would win over the package's files.
remove_old_copies() {
    if [[ -d /usr/local/share/themes/Veonar ]]; then
        run sudo rm -r /usr/local/share/themes/Veonar
    fi
    if [[ -e /usr/local/bin/papirus-folders ]]; then
        run sudo rm /usr/local/bin/papirus-folders
    fi
    if [[ -e /etc/pacman.d/hooks/veonar-papirus-folders.hook ]]; then
        run sudo rm /etc/pacman.d/hooks/veonar-papirus-folders.hook
    fi
}

step_packages() {
    step "Installing packages"

    # pacman.conf first: groups nvidia and gaming need [multilib]. veonar-setup shows the
    # changes and asks; what it needs has to be in place before.
    install_system_file "$VEONAR_DIR/conf/pacman.d/veonar.conf" /etc/pacman.d/veonar.conf
    install_system_file "$VEONAR_DIR/keys/veonar.asc" /usr/share/veonar/veonar.asc
    veonar_setup pacman

    select_groups

    local lists=("$VEONAR_DIR/packages/base.txt" "$VEONAR_DIR/packages/terminal.txt")
    local g
    for g in "${SELECTED_GROUPS[@]}"; do lists+=("$VEONAR_DIR/packages/$g.txt"); done
    local own=$PERSONAL_DIR/packages.txt
    if (( ${PERSONAL:-0} )) && [[ -f $own ]]; then lists+=("$own"); fi

    local official=() aur=() f
    for f in "${lists[@]}"; do
        mapfile -t -O "${#official[@]}" official < <(read_list "$f" official)
        [[ $f == "$own" ]] && continue
        mapfile -t -O "${#aur[@]}" aur < <(read_list "$f" aur)
    done
    info "${#official[@]} packages from the official repos"

    # Veonar's own packages. A dry-run on a new system doesn't have the repository yet.
    if (( ! ${DRY_RUN:-0} )) && ! grep -qx veonar <<< "$(pacman-conf --repo-list)"; then
        die "Veonar's packages come from its own repository. Run this again and say yes to it"
    fi
    official+=(veonar-keyring veonar-theme)    # veonar-theme brings veonar-artwork
    local replace=()
    if ! pacman -Q veonar-artwork veonar-theme >/dev/null 2>&1; then
        keep_own_settings
        for f in "${OLD_COPIES[@]}"; do replace+=(--overwrite "${f#/}"); done
    fi

    # Veonar uses no AUR. Only your own packages.txt (--personal) may list AUR packages.
    (( ${#aur[@]} == 0 )) || die "AUR packages in Veonar's lists: ${aur[*]}"

    run sudo pacman -Syu --needed "${replace[@]}" "${official[@]}"
    remove_old_copies
}
