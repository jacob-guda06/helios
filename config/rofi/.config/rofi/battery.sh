#!/usr/bin/env bash

# Helios battery menu.
# Shows battery details and sets the screen brightness.

set -uo pipefail

# Work out the position once, so later steps open in the same place.
source "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/dropdown.sh"
position="$(dropdown_theme 420)"

# Show a Rofi list with a status line and print the index of the selected row.
choose() {
    rofi -dmenu -i -no-custom -no-show-icons -format i -mesg "$1" \
        -theme-str "$position" -theme-str 'inputbar { enabled: false; } message { background-color: #3c3836; border: 0; border-radius: 8px; padding: 10px; } textbox { background-color: transparent; text-color: #ebdbb2; } listview { border: 0; scrollbar: false; fixed-height: false; } element { padding: 8px; }'
}

battery=""
for path in /sys/class/power_supply/BAT*; do
    [[ -r "$path/capacity" ]] && { battery="$path"; break; }
done

value() { cat "$battery/$1" 2> /dev/null || echo 0; }

# Some batteries report energy (energy_*) and others charge (charge_*).
details="No battery found"
if [[ -n "$battery" ]]; then
    kind="energy"; rate="power_now"
    [[ -r "$battery/energy_now" ]] || { kind="charge"; rate="current_now"; }

    details="$(awk -v status="$(value status)" -v capacity="$(value capacity)" \
        -v now="$(value "${kind}_now")" -v full="$(value "${kind}_full")" \
        -v design="$(value "${kind}_full_design")" -v rate="$(value "$rate")" '
        BEGIN {
            printf "%s%%  %s", capacity, status
            if (rate > 0 && status == "Discharging") left = now / rate
            if (rate > 0 && status == "Charging")    left = (full - now) / rate
            if (left > 0) printf ", %dh %02dm %s", int(left), int((left % 1) * 60), (status == "Charging" ? "until full" : "left")
            if (design > 0) printf "\nBattery health %.0f%%", full * 100 / design
        }')"
fi

brightness="$(brightnessctl -m | cut -d, -f4)"
levels=(100 75 50 25 10)
rows=()
for level in "${levels[@]}"; do
    rows+=($'\U000f00e0'"  Brightness $level%")
done

index="$(printf '%s\n' "${rows[@]}" | choose "$details"$'\n'"Brightness $brightness")" || exit 0
[[ "$index" =~ ^[0-9]+$ ]] || exit 0

brightnessctl -q set "${levels[index]}%"
