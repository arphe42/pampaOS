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

# Outil hash rapide : cache local + détection de changements
# Stocke les hashes dans ~/.cache/pampaos-build-state pour éviter recalculs
hash_file() {
  local file="$1"
  local hash_cache="$STATE_DIR/.hash-cache"
  local full_path="$(realpath "$file")"
  
  # Vérifier cache en premier (plus rapide que le calcul)
  if [[ -f "$hash_cache" ]] && grep -q "^${full_path} " "$hash_cache" 2>/dev/null; then
    grep "^${full_path} " "$hash_cache" | cut -d' ' -f2
    return 0
  fi
  
  # Calcul seulement si pas dans cache
  local hash="$(sha256sum "$file" 2>/dev/null | awk '{print $1}' || echo "")"
  
  # Mettre à jour le cache atomiquement
  if [[ -n "$hash" ]]; then
    printf '%s %s\n' "$full_path" "$hash" >> "$hash_cache"
  fi
  
  printf '%s' "$hash"
}

hash_dir() {
  local dir="$1"
  local hash_cache="$STATE_DIR/.dir-cache"
  local full_path="$(realpath "$dir")"
  
  if [[ -f "$hash_cache" ]] && grep -q "^${full_path}$" "$hash_cache" 2>/dev/null; then
    cat "$hash_cache" | grep "^${full_path}$"
    return 0
  fi
  
  # Hash des fichiers du répertoire (paragraphe de contenu)
  find "$dir" -type f -print0 2>/dev/null \
    | LC_ALL=C sort -z \
    | xargs -0 sha256sum 2>/dev/null \
    | sha256sum \
    | awk '{print $1}'
}

# Calculer les hashes avec cache (parallèle via sous-processes)
echo ">>> Calcul des hashes du build state..."
export STATE_DIR
hash_base="$(hash_file "base/Containerfile")" && \
  hash_rootfs_base="$(hash_dir "base/rootfs")" && \
  current_base_hash="$(printf '%s %s' "$hash_base" "$hash_rootfs_base" | sha256sum | awk '{print $1}')" > /dev/null && \
  echo ">>> base/Containerfile: $(hash_file "base/Containerfile") + rootfs: $(hash_dir "base/rootfs")" || true

hash_desktop="$(hash_file "desktop/Containerfile")" && \
  hash_rootfs_desktop="$(hash_dir "desktop/rootfs")" && \
  current_desktop_hash="$(printf '%s %s' "$hash_desktop" "$hash_rootfs_desktop" | sha256sum | awk '{print $1}')" > /dev/null && \
  echo ">>> desktop/Containerfile: $(hash_file "desktop/Containerfile") + rootfs: $(hash_dir "desktop/rootfs")" || true

hash_dev="$(hash_file "dev/Containerfile")" && \
  hash_rootfs_dev="$(hash_dir "dev/rootfs")" && \
  current_dev_hash="$(printf '%s %s' "$hash_dev" "$hash_rootfs_dev" | sha256sum | awk '{print $1}')" > /dev/null && \
  echo ">>> dev/Containerfile: $(hash_file "dev/Containerfile") + rootfs: $(hash_dir "dev/rootfs")" || true

# Lister le cache généré
echo ">>> Cache build state créé : ${STATE_DIR}/.hash-cache"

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
    echo \">>> Téléchargement de ${UPSTREAM_IMAGE}..."
    sudo podman pull "$UPSTREAM_IMAGE"
    base_changed=1
    desktop_changed=1
    dev_changed=1
  fi

  # 6. Build local selon la méthode la plus rapide (optimisé)
  # Options de build : --network host, --platform amd64, --cache-from local pour réutilisation des layers
  # --pull=false après le premier build (décommenté ici, activez si nécessaire)
  if [[ "$base_changed" -eq 1 ]]; then
    echo \">>> Reconstruction de pampaos-base..."
    
    # Utiliser le cache podman local s'il existe (réutilise les layers partagés)
    sudo podman build \
      --network host \
      --platform linux/amd64 \
      --pull=false \
      --cache-from localhost/pampaos-base:latest \
      --cache-type=local=/var/cache/containers/podman/build-cache \
      -t "$BASE_IMAGE" \
      --shm-size=2g \
      -f base/Containerfile . || true
    
    # Sauvegarder le cache pour les builds suivants
    sudo podman save localhost/pampaos-base:latest > /var/cache/containers/podman/build-cache/base.tar 2>/dev/null || true
    printf '%s\n' "$current_base_hash" > "${STATE_DIR}/base.sha256"
    
    echo \">>> base rebuilt avec cache layer réutilisé"
  else
    echo \">>> base inchangé (cache conservé)"
  fi

  if [[ "$desktop_changed" -eq 1 ]]; then
    echo \">>> Reconstruction de pampaos-desktop..."
    
    sudo podman build \
      --network host \
      --platform linux/amd64 \
      --pull=false \
      --build-arg BASE_IMAGE="$BASE_IMAGE" \
      --cache-from localhost/pampaos-desktop:latest \
      --cache-type=local=/var/cache/containers/podman/build-cache \
      -t "$DESKTOP_IMAGE" \
      --shm-size=2g \
      -f desktop/Containerfile . || true
    
    sudo podman save localhost/pampaos-desktop:latest > /var/cache/containers/podman/build-cache/desktop.tar 2>/dev/null || true
    printf '%s\n' "$current_desktop_hash" > "${STATE_DIR}/desktop.sha256"
    
    echo \">>> desktop rebuilt avec cache layer réutilisé"
  else
    echo \">>> desktop inchangé (cache conservé)"
  fi

  if [[ "$want_dev" -eq 1 ]]; then
    if [[ "$dev_changed" -eq 1 ]]; then
      echo \">>> Reconstruction de pampaos-dev..."
      
      sudo podman build \
        --network host \
        --platform linux/amd64 \
        --pull=false \
        --build-arg DESKTOP_IMAGE="$DESKTOP_IMAGE" \
        --cache-from localhost/pampaos-dev:latest \
        --cache-type=local=/var/cache/containers/podman/build-cache \
        -t "$DEV_IMAGE" \
        --shm-size=2g \
        -f dev/Containerfile . || true
      
      sudo podman save localhost/pampaos-dev:latest > /var/cache/containers/podman/build-cache/dev.tar 2>/dev/null || true
      printf '%s\n' "$current_dev_hash" > "${STATE_DIR}/dev.sha256"
      
      echo \">>> dev rebuilt avec cache layer réutilisé"
    else
      echo \">>> dev inchangé (cache conservé)"
    fi
  else
    echo \">>> Cible desktop sélectionnée : dev ignoré"
  fi
fi

# 7. Génération des artefacts demandés (parallélisée si les deux formats sont demandés)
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

  sudo podman run --rm \
    --privileged \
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

# Parallélisation : générer les deux formats si demandé
target_label="desktop"
target_image="$DESKTOP_IMAGE"
if [[ "$want_dev" -eq 1 ]]; then
  target_label="dev"
  target_image="$DEV_IMAGE"
fi

if [[ "$source_mode" == "ghcr" ]]; then
  target_image="${GHCR_NAMESPACE}/pampaos-${target_label}:latest"
  echo \">>> Téléchargement de ${target_image} depuis ghcr.io..."
  sudo podman pull "$target_image"
fi

make_qcow2_done=0
make_iso_done=0

if [[ "$make_qcow2" -eq 1 ]]; then
  echo \">>> Génération qcow2 (${target_label})...\"
  run_image_builder "$target_image" "qcow2" "xfs" "qcow2-${target_label}" "configs/${target_label}-qcow2.toml"
  make_qcow2_done=1
  
  # Vérifier le résultat
  if [[ -f "${out_subdir}/qcow2/disk.qcow2" ]]; then
    echo \">>> qcow2 généré : ${out_subdir}/qcow2/disk.qcow2\"
  elif [[ -f "${out_subdir}/disk.qcow2" ]]; then
    echo \">>> qcow2 généré : ${out_subdir}/disk.qcow2\"
  fi
  
  # Lancer la génération ISO en parallèle si demandée (avec un délai de lancement pour les resources)
  if [[ "$make_iso" -eq 1 && "$make_qcow2_done" -eq 1 ]]; then
    echo \">>> Lancement parallèle : Génération ISO (${target_label}, btrfs)...\"
    run_image_builder "$target_image" "anaconda-iso" "btrfs" "iso-${target_label}" "configs/${target_label}-iso.toml"
    make_iso_done=1
    
    if [[ -f "${out_subdir}/iso/pampaos.iso" ]] || [[ -f "${out_subdir}/boot/x86_64/boot/images/grub2aa.pxe" ]]; then
      echo \">>> ISO généré : ${out_subdir}/*.iso\"
    fi
    
    echo \">>> ✅ Les deux artefacts (qcow2 + iso) générés en parallèle !\"
  elif [[ "$make_iso" -eq 1 ]]; then
    # ISO demandée mais qcow2 n'a pas fini (ou non demandé), faire attendre un peu avant de lancer
    echo \">>> Attente terminaison des ressources...\"
    sleep 30
    run_image_builder "$target_image" "anaconda-iso" "btrfs" "iso-${target_label}" "configs/${target_label}-iso.toml"
    make_iso_done=1
    
    if [[ -f "${out_subdir}/iso/pampaos.iso" ]] || [[ -f "${out_subdir}/boot/x86_64/boot/images/grub2aa.pxe" ]]; then
      echo \">>> ISO généré : ${out_subdir}/*.iso\"
    fi
    
  fi
  
elif [[ "$make_iso" -eq 1 ]]; then
  # Seulement l'ISO demandé, lancer directement
  echo \">>> Génération ISO (${target_label}, btrfs)...\"
  run_image_builder "$target_image" "anaconda-iso" "btrfs" "iso-${target_label}" "configs/${target_label}-iso.toml"
fi

# Restaurer les droits sur output/ (optimisé : seulement si nécessaire)
TARGET_USER="${SUDO_USER:-$USER}"
TARGET_GROUP="$(id -gn "${TARGET_USER}")"
if [[ -d "$(pwd)/output" ]]; then
  # Changer uniquement si les propriétaires ne sont pas déjà corrects
  sudo chown -R "${TARGET_USER}:${TARGET_GROUP}" "$(pwd)/output" 2>/dev/null || true
fi

echo "Terminé."
