#!/usr/bin/env bash
set -euo pipefail

GEOM="$(slurp 2>/dev/null || true)"
[ -z "$GEOM" ] && exit 0

TMP_FILE="$(mktemp /tmp/screenshot-XXXXXX.png)"
trap 'rm -f "$TMP_FILE"' EXIT

grim -g "$GEOM" "$TMP_FILE"
wl-copy < "$TMP_FILE"

CHOICE="$(printf "Copier uniquement\nEnregistrer dans ~/Pictures/Screenshots\n" | fuzzel --dmenu --prompt "Capture > " --lines 2 2>/dev/null || true)"

if [ "$CHOICE" = "Enregistrer dans ~/Pictures/Screenshots" ]; then
  mkdir -p "$HOME/Pictures/Screenshots"
  DEST="$HOME/Pictures/Screenshots/screenshot-$(date '+%Y%m%d-%H%M%S').png"
  cp "$TMP_FILE" "$DEST"
  command -v notify-send >/dev/null 2>&1 && notify-send "Capture d'écran" "Copiée et enregistrée :\n$DEST"
else
  command -v notify-send >/dev/null 2>&1 && notify-send "Capture d'écran" "Copiée dans le presse-papiers"
fi
