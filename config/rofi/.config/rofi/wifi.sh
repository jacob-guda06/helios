#!/usr/bin/env bash

# Helios Wi-Fi menu.
# Lists nearby networks from NetworkManager and connects to the selected one.

set -uo pipefail

# Work out the position once, so later steps open in the same place.
source "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/dropdown.sh"
position="$(dropdown_theme 420)"

notify() { notify-send -a "Wi-Fi" -t 4000 "Wi-Fi" "$1" || true; }

# Show a Rofi list and print the index of the selected row.
# Extra options are passed on to Rofi.
choose() {
    rofi -dmenu -i -no-custom -no-show-icons -format i \
        -theme-str "$position" -theme-str 'entry { placeholder: "Search networks"; placeholder-color: #a89984; } listview { border: 0; scrollbar: false; fixed-height: false; } element { padding: 8px; }' \
        "$@"
}

ask_password() {
    rofi -dmenu -password -no-show-icons \
        -theme-str "$position" -theme-str 'entry { placeholder: "Password"; placeholder-color: #a89984; } listview { enabled: false; }' < /dev/null
}

# Signal icon for a strength (0-100), with a lock for secured networks.
signal_icon() {
    local open=($'\U000f091f' $'\U000f0922' $'\U000f0925' $'\U000f0928')
    local locked=($'\U000f0921' $'\U000f0924' $'\U000f0927' $'\U000f092a')
    local level=$(( $1 >= 75 ? 3 : $1 >= 50 ? 2 : $1 >= 25 ? 1 : 0 ))

    if [[ -n "$2" ]]; then echo "${locked[level]}"; else echo "${open[level]}"; fi
}

is_saved() { nmcli -t -f NAME connection show | grep -Fxq -- "$1"; }

if [[ "$(nmcli radio wifi)" != "enabled" ]]; then
    [[ "$(printf '%s  Turn Wi-Fi on\n' $'\U000f0928' | choose)" == 0 ]] || exit 0
    nmcli radio wifi on && notify "Turned on"
    exit 0
fi

rescan="auto"
while true; do
    [[ "$rescan" == "yes" ]] && notify "Scanning for networks..."

    rows=() names=() securities=() active=()
    declare -A seen=()

    # Terse output escapes ":" and "\"; the name comes last so it stays whole.
    # The connected network is listed first, then the strongest signals.
    while IFS=: read -r in_use signal security name; do
        name="${name//\\:/:}"
        name="${name//\\\\/\\}"
        [[ -n "$name" && -z "${seen[$name]:-}" ]] || continue
        seen[$name]=1

        label="$(signal_icon "$signal" "$security")  $name"
        [[ "$in_use" == "*" ]] && label+="  (connected)"
        rows+=("$label") names+=("$name") securities+=("$security") active+=("$in_use")
    done < <(nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list --rescan "$rescan" | sort -t: -k1,1r -k2,2nr)

    count=${#names[@]}
    rows=($'\U000f05aa'"  Turn Wi-Fi off" "${rows[@]}" $'\U000f0450'"  Scan again" $'\U000f0493'"  Advanced settings")

    # Start on the first network, so Enter does not turn Wi-Fi off by accident.
    index="$(printf '%s\n' "${rows[@]}" | choose -selected-row 1)" || exit 0
    [[ "$index" =~ ^[0-9]+$ ]] || exit 0

    if (( index == 0 )); then
        nmcli radio wifi off && notify "Turned off"
        exit 0
    fi
    index=$((index - 1)) # Networks start after the "off" row

    case $((index - count)) in
        0) rescan="yes"; continue ;;
        1) exec kitty -e nmtui ;;
    esac
    break
done

name="${names[index]}"
security="${securities[index]}"

if [[ "${active[index]}" == "*" ]]; then
    [[ "$(printf '%s\n' "Stay connected" "Disconnect from $name" | choose)" == 1 ]] || exit 0
    nmcli connection down id "$name" > /dev/null && notify "Disconnected from $name"
    exit 0
fi

if is_saved "$name"; then
    notify "Connecting to $name..."
    if nmcli connection up id "$name" > /dev/null 2>&1; then
        notify "Connected to $name"
    else
        notify "Could not connect to $name. If its password changed, forget it in Advanced settings first."
    fi
    exit 0
fi

# Work and school networks need more than a password.
if [[ "$security" == *802.1X* ]]; then
    notify "$name needs a username. Opening advanced settings."
    exec kitty -e nmtui
fi

arguments=(device wifi connect "$name")
if [[ -n "$security" ]]; then
    password="$(ask_password)" || exit 0
    [[ -n "$password" ]] || exit 0
    arguments+=(password "$password")
fi

notify "Connecting to $name..."
if nmcli "${arguments[@]}" > /dev/null 2>&1; then
    notify "Connected to $name"
else
    # Do not keep a new connection that was saved with a wrong password.
    is_saved "$name" && nmcli connection delete id "$name" > /dev/null 2>&1
    notify "Could not connect to $name. Check the password and try again."
fi
