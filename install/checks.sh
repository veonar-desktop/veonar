#!/usr/bin/env bash
# install/checks.sh — make sure this system can take Veonar. Changes nothing.

step_checks() {
    step "Checking the system"

    [[ $EUID -ne 0 ]] || die "run the installer as your normal user, not root (it uses sudo when needed)"
    ok "running as $USER"

    [[ -f /etc/arch-release ]] || die "this is not Arch Linux"
    ok "Arch Linux"

    command -v sudo >/dev/null || die "sudo is not installed"
    if [[ ${DRY_RUN:-0} -eq 0 ]]; then
        sudo -v || die "sudo access is required"
        ok "sudo works"
    fi

    local rootfs
    rootfs=$(findmnt -no FSTYPE /)
    if [[ $rootfs == btrfs ]]; then
        ok "root filesystem is btrfs"
    else
        warn "root filesystem is $rootfs, not btrfs — snapshots (snapper, grub-btrfs) will not work"
        confirm "Continue anyway?" n || die "aborted"
    fi

    if [[ -d /sys/firmware/efi ]]; then
        ok "UEFI boot"
    else
        warn "legacy BIOS boot — Veonar is tested with UEFI only"
    fi

    if ping -c1 -W3 archlinux.org >/dev/null 2>&1; then
        ok "internet connection"
    else
        die "no internet connection (could not reach archlinux.org)"
    fi
}
