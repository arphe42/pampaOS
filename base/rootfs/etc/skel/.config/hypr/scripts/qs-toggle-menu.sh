#!/usr/bin/env sh
file="/tmp/qs-menu-toggle.json"
count=0
if [ -f "$file" ]; then
    cur=$(sed -n 's/.*"nonce"[[:space:]]*:[[:space:]]*\([0-9]*\).*/\1/p' "$file" | head -n 1)
    [ -n "$cur" ] && count="$cur"
fi
next=$((count + 1))
printf '{"nonce": %d}\n' "$next" > "$file"
