#!/usr/bin/env bash
set -euo pipefail

WALL_DIR="$HOME/Documents/wallpapers/7680x2160/FFXIV"
INTERVAL=1800 # 30 minutes
LAST_WALL=""

trap 'true' USR1

until awww query >/dev/null 2>&1; do
  sleep 0.5
done

while true; do
  if [ -d "$WALL_DIR" ]; then
    NEXT_WALL="$(find "$WALL_DIR" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' \) \
      | grep -vxF "$LAST_WALL" \
      | shuf -n 1 || true)"

    if [ -z "$NEXT_WALL" ]; then
      NEXT_WALL="$(find "$WALL_DIR" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' \) | head -n 1 || true)"
    fi

    if [ -n "$NEXT_WALL" ]; then
      awww img "$NEXT_WALL" \
        --resize crop \
        --transition-type fade \
        --transition-duration 1.5 \
        --transition-fps 60
      LAST_WALL="$NEXT_WALL"
    fi
  fi

  sleep "$INTERVAL" &
  wait $! || true
done
