#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

LOCK_FILE="/tmp/pampaos-libvirt.lock"

target=""
fresh=0
start_vm=1

for arg in "$@"; do
  case "$arg" in
    desktop|dev) target="$arg" ;;
    --fresh) fresh=1 ;;
    --no-start) start_vm=0 ;;
    *)
      echo "Argument inconnu : $arg (usage : $0 [desktop|dev] [--fresh] [--no-start])" >&2
      exit 1
      ;;
  esac
done

if [[ -z "$target" ]]; then
  echo "=== Quelle image qcow2 importer dans virt-manager ? ==="
  echo "1) desktop"
  echo "2) dev"
  read -rp "Choix [1-2] : " target_choice
  case "$target_choice" in
    1) target="desktop" ;;
    2) target="dev" ;;
    *) echo "Choix invalide" >&2; exit 1 ;;
  esac
fi

out_subdir="output/qcow2-${target}"
if [[ -f "${out_subdir}/qcow2/disk.qcow2" ]]; then
  BASE_DISK="${out_subdir}/qcow2/disk.qcow2"
elif [[ -f "${out_subdir}/disk.qcow2" ]]; then
  BASE_DISK="${out_subdir}/disk.qcow2"
else
  echo "Erreur : disque qcow2 introuvable dans ${out_subdir}/. Lance d'abord ./scripts/build.sh" >&2
  exit 1
fi

VM_NAME="pampaos-${target}"
RUNTIME_DISK="${out_subdir}/runtime-overlay-${target}.qcow2"

exec 9>"$LOCK_FILE"
if ! flock -n 9; then
  echo "Erreur : une opération libvirt/pampaOS est déjà en cours." >&2
  exit 1
fi

if virsh -c qemu:///system domstate "$VM_NAME" >/dev/null 2>&1; then
  state="$(virsh -c qemu:///system domstate "$VM_NAME")"
  if [[ "$state" == "running" ]]; then
    echo ">>> Arrêt de la VM ${VM_NAME} avant mise à jour du disque..."
    virsh -c qemu:///system destroy "$VM_NAME" >/dev/null
  fi
fi

base_real="$(realpath "$BASE_DISK")"
needs_recreate="$fresh"

if [[ ! -f "$RUNTIME_DISK" ]]; then
  needs_recreate=1
else
  current_backing="$(qemu-img info --output=json "$RUNTIME_DISK" | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d.get("full-backing-filename") or d.get("backing-filename") or "")')"
  if [[ "$current_backing" != "$base_real" ]]; then
    needs_recreate=1
  fi
fi

if [[ "$needs_recreate" -eq 1 ]]; then
  rm -f "$RUNTIME_DISK"
  qemu-img create -f qcow2 -b "$base_real" -F qcow2 "$RUNTIME_DISK" >/dev/null
fi

chmod 755 "$(pwd)" "$(pwd)/output" "$(pwd)/${out_subdir}" 2>/dev/null || true
chmod 644 "$BASE_DISK" "$RUNTIME_DISK" 2>/dev/null || true

runtime_real="$(realpath "$RUNTIME_DISK")"

if ! virsh -c qemu:///system dominfo "$VM_NAME" >/dev/null 2>&1; then
  echo ">>> Création de la VM ${VM_NAME} dans libvirt/virt-manager (UEFI)..."
  virt-install \
    --connect qemu:///system \
    --name "$VM_NAME" \
    --memory 4096 \
    --vcpus 4 \
    --import \
    --boot uefi \
    --disk "path=${runtime_real},format=qcow2,bus=virtio" \
    --network network=default,model=virtio \
    --os-variant fedora-unknown \
    --noautoconsole
else
  current_disk="$(virsh -c qemu:///system domblklist "$VM_NAME" --details | awk '$2=="disk" {print $4; exit}')"
  current_real="$(realpath "$current_disk" 2>/dev/null || echo "$current_disk")"
  if [[ "$current_real" != "$runtime_real" ]]; then
    if command -v virt-xml >/dev/null 2>&1; then
      virt-xml --connect qemu:///system "$VM_NAME" --edit --disk "target=vda,path=${runtime_real}" >/dev/null
    else
      virsh -c qemu:///system undefine --nvram "$VM_NAME" >/dev/null 2>&1 || virsh -c qemu:///system undefine "$VM_NAME" >/dev/null
      virt-install \
        --connect qemu:///system \
        --name "$VM_NAME" \
        --memory 4096 \
        --vcpus 4 \
        --import \
        --boot uefi \
        --disk "path=${runtime_real},format=qcow2,bus=virtio" \
        --network network=default,model=virtio \
        --os-variant fedora-unknown \
        --noautoconsole
    fi
  fi
fi

if [[ "$start_vm" -eq 1 ]]; then
  state="$(virsh -c qemu:///system domstate "$VM_NAME")"
  if [[ "$state" != "running" ]]; then
    echo ">>> Démarrage de ${VM_NAME} dans libvirt..."
    virsh -c qemu:///system start "$VM_NAME" >/dev/null
  fi
fi

if command -v virt-manager >/dev/null 2>&1; then
  virt-manager --connect qemu:///system --show-domain-console "$VM_NAME" >/dev/null 2>&1 &
fi

echo "VM ${VM_NAME} prête dans virt-manager (disque : ${runtime_real})."

