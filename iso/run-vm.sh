#!/usr/bin/env bash
# Boot the newest ISO from iso/out in a virtual machine (UEFI, 8 GB RAM).
#   iso/run-vm.sh          no disk
#   iso/run-vm.sh --disk   with a 60 GB test disk (iso/out/disk.qcow2), kept between runs.
#                          Always starts the ISO, also after a restart
#   iso/run-vm.sh --installed   only that disk, without the ISO: what veonar-install made
#   (delete iso/out/disk.qcow2 to start over)
#
# Plain Arch, to test the installation on an empty system (docs/vm-test.md):
#   iso/run-vm.sh --arch             Arch's own ISO, iso/out/archlinux-x86_64.iso, with a disk
#   iso/run-vm.sh --arch-installed   only that disk
#   iso/run-vm.sh --arch-save        keep the disk as it is now
#   iso/run-vm.sh --arch-reset       back to what was kept
#
# While the mouse is over the window, the VM gets every key, also your Hyprland shortcuts.
# Move the mouse out to get them back. Not Ctrl+Alt+G: that also grabs the mouse, which
# then freezes (pressing it again releases it).
set -euo pipefail
out=$(dirname "$(realpath "$0")")/out
disk=$out/disk.qcow2
args=()
firmware=(-bios /usr/share/edk2/x64/OVMF.4m.fd)
network=user,id=net
arch_disk=$out/arch-test.qcow2 arch_vars=$out/arch-test-vars.fd

# The ISO as the first thing to start from, also when the disk has a system on it. The firmware
# prefers the disk, and ignores QEMU's -boot; it only follows bootindex.
start_from_iso() {
    args+=(-drive "file=$iso,if=none,id=iso,media=cdrom,readonly=on" -device ide-cd,drive=iso,bootindex=0)
}

case ${1:-} in
    --arch-save|--arch-reset)
        if pgrep -f "file=$arch_disk" >/dev/null; then echo "shut the virtual machine down first" >&2; exit 1; fi
        for f in "$arch_disk" "$arch_vars"; do
            from=$f to=$f.saved
            if [[ $1 == --arch-reset ]]; then from=$f.saved to=$f; fi
            [[ -e $from ]] || { echo "missing: $from" >&2; exit 1; }
            cp --reflink=auto -- "$from" "$to"
        done
        echo "done"; exit 0 ;;
esac
if [[ ${1:-} == --arch || ${1:-} == --arch-installed ]]; then
    # With a file of its own for the firmware: it remembers what the installed GRUB registers
    if [[ $1 == --arch ]]; then
        iso=$out/archlinux-x86_64.iso
        [[ -e $iso ]] || { echo "no $iso — see docs/vm-test.md" >&2; exit 1; }
        [[ -e $arch_disk ]] || qemu-img create -f qcow2 "$arch_disk" 60G
        [[ -e $arch_vars ]] || cp /usr/share/edk2/x64/OVMF_VARS.4m.fd "$arch_vars"
        start_from_iso
    else
        iso=$arch_disk
        [[ -e $arch_disk && -e $arch_vars ]] || { echo "no such disk yet — start with --arch" >&2; exit 1; }
    fi
    firmware=(-drive "if=pflash,format=raw,readonly=on,file=/usr/share/edk2/x64/OVMF_CODE.4m.fd"
              -drive "if=pflash,format=raw,file=$arch_vars")
    args+=(-drive "file=$arch_disk,if=virtio")
    # Only from this computer: ssh -p 2222 USER@localhost
    network=user,id=net,hostfwd=tcp:127.0.0.1:2222-:22
elif [[ ${1:-} == --installed ]]; then
    [[ -e $disk ]] || { echo "no test disk yet — start with --disk and run veonar-install" >&2; exit 1; }
    iso=$disk
    args+=(-drive "file=$disk,if=virtio")
else
    iso=$(find "$out" -maxdepth 1 -name 'veonar-*.iso' -printf '%T@ %p\n' | sort -n | tail -n1 | cut -d' ' -f2-)
    [[ -n $iso ]] || { echo "no ISO in $out — build one first (iso/README.md)" >&2; exit 1; }
    start_from_iso
    if [[ ${1:-} == --disk ]]; then
        [[ -e $disk ]] || qemu-img create -f qcow2 "$disk" 60G
        args+=(-drive "file=$disk,if=virtio")
    fi
fi
echo "Booting $iso"
echo "Keyboard: the VM gets all shortcuts while the mouse is over it"
exec qemu-system-x86_64 -enable-kvm -cpu host -smp 4 -m 8G \
    "${firmware[@]}" \
    -device virtio-vga-gl -display gtk,gl=on,grab-on-hover=on \
    -device virtio-net-pci,netdev=net -netdev "$network" \
    -device qemu-xhci -device usb-tablet \
    "${args[@]}"
