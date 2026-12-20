#!/usr/bin/env bash
# Boot the newest ISO from iso/out in a virtual machine (UEFI, 8 GB RAM).
#   iso/run-vm.sh          no disk
#   iso/run-vm.sh --disk   with a 60 GB test disk (iso/out/disk.qcow2), kept between runs
#   iso/run-vm.sh --installed   only that disk, without the ISO: what veonar-install made
#   (delete iso/out/disk.qcow2 to start over)
#
# While the mouse is over the window, the VM gets every key, also your Hyprland shortcuts.
# Move the mouse out to get them back. Not Ctrl+Alt+G: that also grabs the mouse, which
# then freezes (pressing it again releases it).
set -euo pipefail
out=$(dirname "$(realpath "$0")")/out
disk=$out/disk.qcow2
args=()
if [[ ${1:-} == --installed ]]; then
    [[ -e $disk ]] || { echo "no test disk yet — start with --disk and run veonar-install" >&2; exit 1; }
    iso=$disk
    args+=(-drive "file=$disk,if=virtio")
else
    iso=$(find "$out" -maxdepth 1 -name '*.iso' -printf '%T@ %p\n' | sort -n | tail -n1 | cut -d' ' -f2-)
    [[ -n $iso ]] || { echo "no ISO in $out — build one first (iso/README.md)" >&2; exit 1; }
    args+=(-cdrom "$iso")
    if [[ ${1:-} == --disk ]]; then
        [[ -e $disk ]] || qemu-img create -f qcow2 "$disk" 60G
        args+=(-drive "file=$disk,if=virtio")
    fi
fi
echo "Booting $iso"
echo "Keyboard: the VM gets all shortcuts while the mouse is over it"
exec qemu-system-x86_64 -enable-kvm -cpu host -smp 4 -m 8G \
    -bios /usr/share/edk2/x64/OVMF.4m.fd \
    -device virtio-vga-gl -display gtk,gl=on,grab-on-hover=on \
    -device virtio-net-pci,netdev=net -netdev user,id=net \
    -device qemu-xhci -device usb-tablet \
    "${args[@]}"
