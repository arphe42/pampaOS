#!/usr/bin/env bash
set -euo pipefail

FILE="/tmp/qs-ctrl-toggle.json"
rm -f /tmp/qs-ctrl-prev-ws /tmp/qs-ctrl-game-addr

nonce=1
if [ -f "$FILE" ]; then
    cur="$(sed -n 's/.*"nonce"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p' "$FILE" | head -n1)"
    if [ -n "$cur" ]; then
        nonce=$((cur + 1))
    fi
fi
printf '{"nonce": %d}\n' "$nonce" > "$FILE"
