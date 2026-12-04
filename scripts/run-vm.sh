#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

BASE_DISK="output/qcow2/disk.qcow2"
RUNTIME_DISK="output/qcow2/runtime-overlay.qcow2"
LOCK_FILE="/tmp/pampaos-qemu.lock"
OVMF_CODE="/usr/share/edk2/ovmf/OVMF_CODE.fd"

if [[ ! -f "$BASE_DISK" ]]; then
  echo "Erreur : $BASE_DISK introuvable. Lance d'abord ./scripts/build.sh" >&2
  exit 1
fi

exec 9>"$LOCK_FILE"
if ! flock -n 9; then
  echo "Erreur : une instance QEMU de pampaOS est déjà en cours d'exécution." >&2
  exit 1
fi

if [[ "${1:-}" == "--fresh" || ! -f "$RUNTIME_DISK" ]]; then
  rm -f "$RUNTIME_DISK"
  qemu-img create -f qcow2 -b "$(realpath "$BASE_DISK")" -F qcow2 "$RUNTIME_DISK" >/dev/null
fi

qemu-system-x86_64 \
  -enable-kvm \
  -cpu host \
  -smp 4 \
  -m 4096 \
  -drive if=pflash,format=raw,readonly=on,file="$OVMF_CODE" \
  -drive file="$RUNTIME_DISK",format=qcow2,if=virtio,cache=writeback,discard=unmap \
  -device virtio-vga \
  -device virtio-keyboard-pci \
  -device virtio-tablet-pci \
  -display gtk,grab-on-hover=on \
  -netdev user,id=net0,hostfwd=tcp::2222-:22 \
  -device virtio-net-pci,netdev=net0 \
  -serial stdio
