#!/usr/bin/env bash
# install/services.sh — enable Veonar's services, set up user groups and rootless containers.

# System units: enabled and started now. Units whose package isn't installed are skipped.
# Not here on purpose: tailscaled stays disabled, the user starts it when needed.
SYSTEM_UNITS=(
    NetworkManager.service
    bluetooth.service
    power-profiles-daemon.service
    ufw.service
    cups.socket
    libvirtd.socket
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

    # Groups
    if getent group libvirt >/dev/null; then
        if id -nG "$USER" | grep -qw libvirt; then
            ok "$USER is in group libvirt"
        else
            run sudo usermod -aG libvirt "$USER"
            warn "added $USER to group libvirt — takes effect after logging out and in"
        fi
    fi

    # Rootless containerd for nerdctl (runs as the user, no root daemon)
    if command -v containerd-rootless-setuptool.sh >/dev/null; then
        if systemctl --user is-active --quiet containerd 2>/dev/null; then
            ok "rootless containerd is running"
        else
            run containerd-rootless-setuptool.sh install
        fi
    else
        info "nerdctl/rootlesskit not installed — skipped rootless containerd"
    fi
}
