#!/usr/bin/env bash
set -euo pipefail
mkdir -p "$HOME/.local/state/quickshell"
printf '%s\n' "$1" > "$HOME/.local/state/quickshell/theme.json"
