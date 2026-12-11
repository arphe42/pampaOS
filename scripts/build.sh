#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

# 1. Demander sudo une seule fois et garder le jeton actif en arrière-plan
sudo -v
while true; do
  sudo -n true
  sleep 50
  kill -0 "$$" 2>/dev/null || exit
done 2>/dev/null &
SUDO_KEEPALIVE_PID=$!
trap 'kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true' EXIT

UPSTREAM_IMAGE="quay.io/fedora/fedora-bootc:45"
BASE_IMAGE="localhost/pampaos-base"
DESKTOP_IMAGE="localhost/pampaos-desktop"
DEV_IMAGE="localhost/pampaos-dev"
GHCR_NAMESPACE="ghcr.io/arphe42"

STATE_DIR=".cache/pampaos-build-state"
mkdir -p "$STATE_DIR"

hash_paths() {
  local paths=()
  for p in "$@"; do
    [[ -e "$p" ]] && paths+=("$p")
  done
  if [[ ${#paths[@]} -eq 0 ]]; then
    echo "empty"
    return 0
  fi
  find "${paths[@]}" -type f -print0 \
    | LC_ALL=C sort -z \
    | xargs -0 sha256sum \
    | sha256sum \
    | awk '{print $1}'
}

current_base_hash="$(hash_paths "base/Containerfile" "base/rootfs")"
current_desktop_hash="$(hash_paths "desktop/Containerfile" "desktop/rootfs")"
current_dev_hash="$(hash_paths "dev/Containerfile" "dev/rootfs")"

prev_base_hash="$(cat "${STATE_DIR}/base.sha256" 2>/dev/null || true)"
prev_desktop_hash="$(cat "${STATE_DIR}/desktop.sha256" 2>/dev/null || true)"
prev_dev_hash="$(cat "${STATE_DIR}/dev.sha256" 2>/dev/null || true)"

base_changed=0
desktop_changed=0
dev_changed=0

if [[ "$current_base_hash" != "$prev_base_hash" ]] || ! sudo podman image exists "$BASE_IMAGE"; then
  base_changed=1
fi

if [[ "$current_desktop_hash" != "$prev_desktop_hash" || "$base_changed" -eq 1 ]] || ! sudo podman image exists "$DESKTOP_IMAGE"; then
  desktop_changed=1
fi

if [[ "$current_dev_hash" != "$prev_dev_hash" || "$desktop_changed" -eq 1 ]] || ! sudo podman image exists "$DEV_IMAGE"; then
  dev_changed=1
fi

# 2. Question 1 : desktop ou dev
echo "=== Quelle cible veux-tu ? ==="
echo "1) desktop"
echo "2) dev"
read -rp "Choix [1-2] : " target_choice

case "$target_choice" in
  1) want_dev=0 ;;
  2) want_dev=1 ;;
  *) echo "Choix invalide"; exit 1 ;;
esac

# 3. Question 2 : format de sortie (iso, qcow2, les deux ou aucun)
echo "=== Quel format de sortie veux-tu ? ==="
echo "1) iso"
echo "2) qcow2"
echo "3) les deux"
echo "4) aucun"
read -rp "Choix [1-4] : " out_choice

make_iso=0
make_qcow2=0
case "$out_choice" in
  1) make_iso=1 ;;
  2) make_qcow2=1 ;;
  3) make_iso=1; make_qcow2=1 ;;
  4) make_iso=0; make_qcow2=0 ;;
  *) echo "Choix invalide"; exit 1 ;;
esac

# 4. Question 3 : source de l'image pour l'ISO (local ou ghcr.io)
source_mode="local"
if [[ "$make_iso" -eq 1 ]]; then
  echo "=== Source de l'image pour l'ISO ? ==="
  echo "1) local (localhost/pampaos-...)"
  echo "2) ghcr.io (${GHCR_NAMESPACE}/pampaos-...:latest - ISO uniquement)"
  read -rp "Choix [1-2] : " source_choice

  case "$source_choice" in
    1) source_mode="local" ;;
    2)
      source_mode="ghcr"
      make_qcow2=0
      ;;
    *) echo "Choix invalide"; exit 1 ;;
  esac
fi

# 5. Mise à jour optionnelle de l'image Fedora de base (uniquement en mode local)
if [[ "$source_mode" == "local" ]]; then
  echo "=== Mettre à jour l'image Fedora de base (${UPSTREAM_IMAGE}) ? ==="
  echo "1) non"
  echo "2) oui"
  read -rp "Choix [1-2] : " pull_choice

  case "$pull_choice" in
    1) pull_upstream=0 ;;
    2) pull_upstream=1 ;;
    *) echo "Choix invalide"; exit 1 ;;
  esac

  if [[ "$pull_upstream" -eq 1 ]]; then
    echo ">>> Téléchargement de ${UPSTREAM_IMAGE}..."
    sudo podman pull "$UPSTREAM_IMAGE"
    base_changed=1
    desktop_changed=1
    dev_changed=1
  fi

  # 6. Build local selon la méthode la plus rapide
  if [[ "$base_changed" -eq 1 ]]; then
    echo ">>> Reconstruction de pampaos-base..."
    sudo podman build --platform linux/amd64 --network host \
      -t "$BASE_IMAGE" -f base/Containerfile .
    printf '%s\n' "$current_base_hash" > "${STATE_DIR}/base.sha256"
  else
    echo ">>> base inchangé (cache conservé)"
  fi

  if [[ "$desktop_changed" -eq 1 ]]; then
    echo ">>> Reconstruction de pampaos-desktop..."
    sudo podman build --platform linux/amd64 --network host \
      --build-arg BASE_IMAGE="$BASE_IMAGE" \
      -t "$DESKTOP_IMAGE" -f desktop/Containerfile .
    printf '%s\n' "$current_desktop_hash" > "${STATE_DIR}/desktop.sha256"
  else
    echo ">>> desktop inchangé (cache conservé)"
  fi

  if [[ "$want_dev" -eq 1 ]]; then
    if [[ "$dev_changed" -eq 1 ]]; then
      echo ">>> Reconstruction de pampaos-dev..."
      sudo podman build --platform linux/amd64 --network host \
        --build-arg DESKTOP_IMAGE="$DESKTOP_IMAGE" \
        -t "$DEV_IMAGE" -f dev/Containerfile .
      printf '%s\n' "$current_dev_hash" > "${STATE_DIR}/dev.sha256"
    else
      echo ">>> dev inchangé (cache conservé)"
    fi
  else
    echo ">>> Cible desktop sélectionnée : dev ignoré"
  fi
fi

# 7. Génération des artefacts demandés
run_image_builder() {
  local img_ref="$1"
  local artifact_type="$2"
  local rootfs_type="$3"
  local out_subdir="$4"
  local cfg_file="$5"

  local out_dir
  out_dir="$(pwd)/output/${out_subdir}"
  mkdir -p "$out_dir"

  local config_mount=()
  local config_arg=()
  if [[ -n "$cfg_file" && -f "$cfg_file" ]]; then
    config_mount=(-v "$(pwd)/${cfg_file}:/config.toml:ro")
    config_arg=(--config /config.toml)
  elif [[ -f "config.toml" ]]; then
    config_mount=(-v "$(pwd)/config.toml:/config.toml:ro")
    config_arg=(--config /config.toml)
  fi

  sudo podman run --rm -it --privileged \
    --security-opt label=type:unconfined_t \
    --net=host \
    -v "${out_dir}:/output" \
    -v /var/lib/containers/storage:/var/lib/containers/storage \
    "${config_mount[@]}" \
    quay.io/centos-bootc/bootc-image-builder:latest \
    --type "$artifact_type" \
    --rootfs "$rootfs_type" \
    "${config_arg[@]}" \
    "$img_ref"

  if [[ "$artifact_type" == "qcow2" ]]; then
    if [[ -f "${out_dir}/qcow2/disk.qcow2" ]]; then
      qemu-img check "${out_dir}/qcow2/disk.qcow2"
    elif [[ -f "${out_dir}/disk.qcow2" ]]; then
      qemu-img check "${out_dir}/disk.qcow2"
    fi
  fi
}

target_label="desktop"
target_image="$DESKTOP_IMAGE"
if [[ "$want_dev" -eq 1 ]]; then
  target_label="dev"
  target_image="$DEV_IMAGE"
fi

if [[ "$source_mode" == "ghcr" ]]; then
  target_image="${GHCR_NAMESPACE}/pampaos-${target_label}:latest"
  echo ">>> Téléchargement de ${target_image} depuis ghcr.io..."
  sudo podman pull "$target_image"
fi

if [[ "$make_qcow2" -eq 1 ]]; then
  echo ">>> Génération qcow2 (${target_label})..."
  run_image_builder "$target_image" "qcow2" "xfs" "qcow2-${target_label}" "configs/${target_label}-qcow2.toml"
fi

if [[ "$make_iso" -eq 1 ]]; then
  echo ">>> Génération ISO (${target_label}, btrfs)..."
  run_image_builder "$target_image" "anaconda-iso" "btrfs" "iso-${target_label}" "configs/${target_label}-iso.toml"
fi

# 8. Restaurer les droits sur output/
TARGET_USER="${SUDO_USER:-$USER}"
TARGET_GROUP="$(id -gn "$TARGET_USER")"
if [[ -d "$(pwd)/output" ]]; then
  sudo chown -R "${TARGET_USER}:${TARGET_GROUP}" "$(pwd)/output"
fi

echo "Terminé."

