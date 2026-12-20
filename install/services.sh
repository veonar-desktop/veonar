#!/usr/bin/env bash
# install/services.sh — enable Veonar's services, set up containers and virtual machines.

# System units: enabled and started now. Units whose package isn't installed are skipped.
# Not here on purpose: tailscaled stays disabled, the user starts it when needed.
SYSTEM_UNITS=(
    NetworkManager.service
    bluetooth.service
    power-profiles-daemon.service
    ufw.service
    cups.socket
    snapper-timeline.timer
    snapper-cleanup.timer
    grub-btrfsd.service
)

unit_exists() { [[ -n $(systemctl list-unit-files --no-legend "$1" 2>/dev/null) ]]; }

enable_unit() {   # enable_unit UNIT [--now]
    local unit=$1 now=${2:-}
    if ! unit_exists "$unit"; then
        info "$unit not installed — skipped"
        return
    fi
    if systemctl is-enabled --quiet "$unit" 2>/dev/null; then
        ok "$unit enabled"
    else
        # shellcheck disable=SC2086
        run sudo systemctl enable $now "$unit"
    fi
}

step_services() {
    step "Services"

    local unit
    for unit in "${SYSTEM_UNITS[@]}"; do
        enable_unit "$unit" --now
    done

    # Login screen: enabled, but NOT started now — starting it would replace the
    # running session. It takes over at the next boot.
    local dm
    for dm in sddm gdm lightdm ly; do
        if systemctl is-enabled --quiet "$dm.service" 2>/dev/null; then
            warn "$dm is enabled as login manager — disabling it in favor of greetd"
            run sudo systemctl disable "$dm.service"
        fi
    done
    enable_unit greetd.service

    # What the groups containers and virtualization need besides their packages
    local group names
    for group in containers virtualization; do
        mapfile -t names < <(read_list "$VEONAR_DIR/packages/$group.txt" official)
        if pacman -T "${names[@]}" >/dev/null 2>&1; then veonar_setup add "$group"; fi
    done
}
