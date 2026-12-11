#!/usr/bin/env bash
set -euo pipefail

ACTION="${1:-start}"
W="${SUNSHINE_CLIENT_WIDTH:-1920}"
H="${SUNSHINE_CLIENT_HEIGHT:-1080}"
FPS="${SUNSHINE_CLIENT_FPS:-60}"
VOUT="HEADLESS-2"
STATE_FILE="$HOME/.cache/sunshine-headless"
QS_CONFIG="$HOME/.config/hypr/quickshell/shell.qml"

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
if [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
  sig="$(ls -1 "$XDG_RUNTIME_DIR/hypr" 2>/dev/null | head -n 1 || true)"
  [ -n "$sig" ] && export HYPRLAND_INSTANCE_SIGNATURE="$sig"
fi

qs_lock_cmd() {
  local mode="$1"
  quickshell ipc -p "$QS_CONFIG" call lock "$mode" >/dev/null 2>&1 || true
}

case "$ACTION" in
  start)
    qs_lock_cmd "unlock"
    mkdir -p "$HOME/.cache"
    printf '%s %s %s\n' "$W" "$H" "$FPS" > "$STATE_FILE"

    if [ -f "$HOME/.cache/sunshine-inhibit.pid" ]; then
      kill "$(cat "$HOME/.cache/sunshine-inhibit.pid")" 2>/dev/null || true
      rm -f "$HOME/.cache/sunshine-inhibit.pid"
    fi
    systemd-inhibit --what=idle --who="Sunshine" --why="Moonlight streaming" --mode=block sleep infinity >/dev/null 2>&1 &
    echo $! > "$HOME/.cache/sunshine-inhibit.pid"

    if ! hyprctl monitors all | grep -q "^Monitor ${VOUT} "; then
      hyprctl output create headless "$VOUT" >/dev/null
      sleep 0.3
    fi

    hyprctl reload >/dev/null
    sleep 0.2
    hyprctl keyword monitor "${VOUT},${W}x${H}@${FPS},0x0,1" >/dev/null 2>&1 || true
    hyprctl dispatch moveworkspacetomonitor "1 ${VOUT}" >/dev/null 2>&1 || true
    hyprctl monitors all | grep -A 3 "^Monitor ${VOUT} " >> /tmp/sunshine-hyprland.log 2>&1 || true
    ;;

  stop)
    rm -f "$STATE_FILE"
    hyprctl reload >/dev/null
    sleep 0.2

    if [ -f "$HOME/.cache/sunshine-inhibit.pid" ]; then
      kill "$(cat "$HOME/.cache/sunshine-inhibit.pid")" 2>/dev/null || true
      rm -f "$HOME/.cache/sunshine-inhibit.pid"
    fi

    if hyprctl monitors all | grep -q "^Monitor ${VOUT} "; then
      hyprctl output remove "$VOUT" >/dev/null || true
    fi

    qs_lock_cmd "lock"
    ;;

  *)
    echo "Usage: $0 {start|stop}" >&2
    exit 1
    ;;
esac

