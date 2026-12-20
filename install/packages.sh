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

step_packages() {
    step "Installing packages"

    # pacman.conf first: groups nvidia and gaming need [multilib]. veonar-setup shows the
    # changes and asks; what it needs has to be in place before.
    install_system_file "$VEONAR_DIR/conf/pacman.d/veonar.conf" /etc/pacman.d/veonar.conf
    install_system_file "$VEONAR_DIR/keys/veonar.asc" /usr/share/veonar/veonar.asc
    local setup=()
    if (( ${DRY_RUN:-0} )); then setup+=(--dry-run); fi
    if (( ${ASSUME_YES:-0} )); then setup+=(--yes); fi
    "$VEONAR_DIR/bin/veonar-setup" "${setup[@]}"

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

    # Brings later changes of Veonar's key. Only if its repository is on.
    if grep -qx veonar <<< "$(pacman-conf --repo-list)"; then official+=(veonar-keyring); fi

    # Veonar uses no AUR. Only your own packages.txt (--personal) may list AUR packages.
    (( ${#aur[@]} == 0 )) || die "AUR packages in Veonar's lists: ${aur[*]}"

    run sudo pacman -Syu --needed "${official[@]}"
}
