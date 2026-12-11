#!/usr/bin/env bash
set -euo pipefail

QS_CONFIG="$HOME/.config/hypr/quickshell/shell.qml"
CHOICE_FILE="/tmp/qs-screenshot-choice"
TMP_FILE="$(mktemp /tmp/screenshot-XXXXXX.png)"

cleanup() {
  rm -f "$TMP_FILE" "$CHOICE_FILE"
}
trap cleanup EXIT

GEOM="$(slurp 2>/dev/null || true)"
[ -z "$GEOM" ] && exit 0

grim -g "$GEOM" "$TMP_FILE"
wl-copy < "$TMP_FILE"

rm -f "$CHOICE_FILE"
if ! quickshell ipc -p "$QS_CONFIG" call screenshot open "$TMP_FILE" >/dev/null 2>&1; then
  command -v notify-send >/dev/null 2>&1 && notify-send "Capture d'écran" "Copiée dans le presse-papiers"
  exit 0
fi

# Attend jusqu'à 15 secondes la sélection dans le menu Quickshell
CHOICE="copy"
for _ in $(seq 1 150); do
  if [ -s "$CHOICE_FILE" ]; then
    CHOICE="$(cat "$CHOICE_FILE")"
    break
  fi
  sleep 0.1
done

if [ "$CHOICE" = "save" ]; then
  mkdir -p "$HOME/Pictures/Screenshots"
  DEST="$HOME/Pictures/Screenshots/screenshot-$(date '+%Y%m%d-%H%M%S').png"
  cp "$TMP_FILE" "$DEST"
  command -v notify-send >/dev/null 2>&1 && notify-send "Capture d'écran" "Copiée et enregistrée :\n$DEST"
else
  command -v notify-send >/dev/null 2>&1 && notify-send "Capture d'écran" "Copiée dans le presse-papiers"
fi

