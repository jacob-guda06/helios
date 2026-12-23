#!/usr/bin/env bash

# Helios sound menu.
# Mutes sound or the microphone and switches between output devices.
# Opens as a dropdown below the bar, centered on the mouse pointer.

set -uo pipefail

width=420
margin=12

# Left edge of the dropdown, relative to the focused monitor and kept on screen.
dropdown_x() {
    local pointer monitor_x monitor_width x

    pointer="$(hyprctl cursorpos | cut -d, -f1)"
    read -r monitor_x monitor_width < <(hyprctl monitors | awk '
        /^\t[0-9]+x[0-9]+@/ { split($1, size, "x"); split($3, position, "x"); w = size[1]; x = position[1] }
        /^\tscale:/   { scale = $2 }
        /^\tfocused: yes/ { print x, int(w / scale); exit }')

    x=$(( pointer - monitor_x - width / 2 ))
    (( x > monitor_width - width - margin )) && x=$(( monitor_width - width - margin ))
    (( x < margin )) && x=$margin
    echo "$x"
}

# Show a Rofi list with a status line and print the index of the selected row.
choose() {
    rofi -dmenu -i -no-custom -no-show-icons -format i -mesg "$1" \
        -theme-str "window { location: north west; anchor: north west; x-offset: $(dropdown_x)px; y-offset: 10px; width: ${width}px; }" \
        -theme-str 'inputbar { enabled: false; } message { background-color: #3c3836; border: 0; border-radius: 8px; padding: 10px; } textbox { background-color: transparent; text-color: #ebdbb2; } listview { border: 0; scrollbar: false; fixed-height: false; } element { padding: 8px; }'
}

is_muted() { wpctl get-volume "$1" 2> /dev/null | grep -q "MUTED"; }
percent() { wpctl get-volume "$1" 2> /dev/null | awk '{ printf "%.0f%%", $2 * 100 }'; }

speaker="@DEFAULT_AUDIO_SINK@"
microphone="@DEFAULT_AUDIO_SOURCE@"

if is_muted "$speaker"; then
    sound_row=$'\U000f057e'"  Unmute sound"
else
    sound_row=$'\U000f0581'"  Mute sound"
fi
if is_muted "$microphone"; then
    microphone_row=$'\U000f036c'"  Unmute microphone"
else
    microphone_row=$'\U000f036d'"  Mute microphone"
fi
rows=("$sound_row" "$microphone_row" $'\U000f0493'"  Open mixer")
fixed=${#rows[@]}

# Output devices, with the current one marked.
sinks=()
current="$(pactl get-default-sink)"
while IFS=$'\t' read -r sink description; do
    [[ -n "$sink" ]] || continue
    label=$'\U000f04c3'"  $description"
    [[ "$sink" == "$current" ]] && label+=$'  \U000f012c'
    rows+=("$label") sinks+=("$sink")
done < <(LC_ALL=C pactl list sinks | awk -F': ' '/^\tName: / { name = $2 } /^\tDescription: / { sub(/^\tDescription: /, ""); print name "\t" $0 }')

index="$(printf '%s\n' "${rows[@]}" | choose "Volume $(percent "$speaker")   Microphone $(percent "$microphone")")" || exit 0
[[ "$index" =~ ^[0-9]+$ ]] || exit 0

case "$index" in
    0) wpctl set-mute "$speaker" toggle ;;
    1) wpctl set-mute "$microphone" toggle ;;
    2) exec pavucontrol ;;
    *) pactl set-default-sink "${sinks[index - fixed]}" ;;
esac
