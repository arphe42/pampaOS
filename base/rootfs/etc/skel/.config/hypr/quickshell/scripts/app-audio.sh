#!/usr/bin/env sh
mode="$1"
target="$2"
val="$3"

if [ "$mode" = "vol-id" ]; then
pactl set-sink-input-volume "$target" "$val"
exit $?
elif [ "$mode" = "mute-id" ]; then
pactl set-sink-input-mute "$target" "$val"
exit $?
fi

id=""
pactl list sink-inputs | while IFS= read -r line; do
case "$line" in
    "Sink Input #"*)
        id="${line#Sink Input #}"
        ;;
    *'application.name = "'*'"'*)
        name="${line#*application.name = "}"
        name="${name%"}"
        if [ "$name" = "$target" ] && [ -n "$id" ]; then
            if [ "$mode" = "vol" ]; then
                pactl set-sink-input-volume "$id" "$val"
            elif [ "$mode" = "mute" ]; then
                pactl set-sink-input-mute "$id" "$val"
            fi
        fi
        ;;
esac
done
