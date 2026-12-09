#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

IMAGE_NAME="localhost/pampaos-desktop"
DEV_IMAGE_NAME="localhost/pampaos-dev"
REGISTRY_IMAGE="localhost:5000/pampaos-desktop:latest"
REGISTRY_DEV_IMAGE="localhost:5000/pampaos-dev:latest"
SKIP_BASE=0
NO_DISK=0
PUSH_REGISTRY=0
BUILD_DEV=0

if [[ $# -eq 0 ]]; then
  echo "=== Build pampaOS ==="
  echo "1) Build rapide (desktop uniquement, sans qcow2)"
  echo "2) Build complet image (base + desktop, sans qcow2)"
  echo "3) Build + Push vers le registre local (base + desktop)"
  echo "4) Build complet + génération qcow2 (tout reconstruire)"
  echo "5) Build complet + variante dev (base + desktop + dev, sans qcow2)"
  echo "6) Quitter"
  read -rp "Choix [1-6] : " choice

  case "$choice" in
    1) SKIP_BASE=1; NO_DISK=1 ;;
    2) SKIP_BASE=0; NO_DISK=1 ;;
    3) SKIP_BASE=0; NO_DISK=1; PUSH_REGISTRY=1 ;;
    4) SKIP_BASE=0; NO_DISK=0 ;;
    5) SKIP_BASE=0; NO_DISK=1; BUILD_DEV=1 ;;
    6) exit 0 ;;
    *) echo "Choix invalide"; exit 1 ;;
  esac
else
  for arg in "$@"; do
    case "$arg" in
      --skip-base) SKIP_BASE=1 ;;
      --no-disk)   NO_DISK=1 ;;
      --push)      PUSH_REGISTRY=1 ;;
      --dev)       BUILD_DEV=1 ;;
      *) echo "Option inconnue : $arg"; exit 1 ;;
    esac
  done
fi

CONFIG_MOUNT=()
CONFIG_ARG=()
if [[ -f "config.toml" ]]; then
  CONFIG_MOUNT=(-v "$(pwd)/config.toml:/config.toml:ro")
  CONFIG_ARG=(--config /config.toml)
fi

if [[ "$SKIP_BASE" -eq 0 ]]; then
  sudo podman build --platform linux/amd64 --network host -t localhost/pampaos-base -f base/Containerfile .
fi

sudo podman build --platform linux/amd64 --network host \
  --build-arg BASE_IMAGE=localhost/pampaos-base \
  -t "$IMAGE_NAME" -f desktop/Containerfile .

if [[ "$BUILD_DEV" -eq 1 ]]; then
  sudo podman build --platform linux/amd64 --network host \
    -t "$DEV_IMAGE_NAME" -f dev/Containerfile .
fi

if [[ "$PUSH_REGISTRY" -eq 1 ]]; then
  if ! sudo podman container exists pampaos-registry || [[ "$(sudo podman inspect -f '{{.State.Running}}' pampaos-registry)" != "true" ]]; then
    sudo podman run -d --name pampaos-registry --replace -p 5000:5000 docker.io/library/registry:2
  fi
  sudo podman tag "$IMAGE_NAME" "$REGISTRY_IMAGE"
  sudo podman push --tls-verify=false "$REGISTRY_IMAGE"
  if [[ "$BUILD_DEV" -eq 1 ]]; then
    sudo podman tag "$DEV_IMAGE_NAME" "$REGISTRY_DEV_IMAGE"
    sudo podman push --tls-verify=false "$REGISTRY_DEV_IMAGE"
  fi
fi

if [[ "$NO_DISK" -eq 1 ]]; then
  exit 0
fi

TARGET_DISK_IMAGE="$IMAGE_NAME"
if [[ "$BUILD_DEV" -eq 1 ]]; then
  TARGET_DISK_IMAGE="$DEV_IMAGE_NAME"
fi

mkdir -p output
sudo podman run --rm -it --privileged \
  --security-opt label=type:unconfined_t \
  -v "$(pwd)/output:/output" \
  -v /var/lib/containers/storage:/var/lib/containers/storage \
  "${CONFIG_MOUNT[@]}" \
  quay.io/centos-bootc/bootc-image-builder:latest \
  --type qcow2 \
  --rootfs xfs \
  "${CONFIG_ARG[@]}" \
  "$TARGET_DISK_IMAGE"

TARGET_USER="${SUDO_USER:-$USER}"
TARGET_GROUP="$(id -gn "$TARGET_USER")"
sudo chown -R "${TARGET_USER}:${TARGET_GROUP}" "$(pwd)/output"

qemu-img check output/qcow2/disk.qcow2
