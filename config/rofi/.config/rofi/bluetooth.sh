#!/usr/bin/env bash

# Helios Bluetooth menu.
# Connects, disconnects, and pairs devices using bluetoothctl.

set -uo pipefail

# Work out the position once, so later steps open in the same place.
source "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/dropdown.sh"
position="$(dropdown_theme 420)"

notify() { notify-send -a "Bluetooth" -t 4000 "Bluetooth" "$1" || true; }

# Show a Rofi list and print the index of the selected row.
choose() {
    rofi -dmenu -i -no-custom -no-show-icons -format i \
        -theme-str "$position" -theme-str 'entry { placeholder: "Search devices"; placeholder-color: #a89984; } listview { border: 0; scrollbar: false; fixed-height: false; } element { padding: 8px; }'
}

is_powered() { bluetoothctl show | grep -q "Powered: yes"; }

if ! is_powered; then
    [[ "$(printf '%s  Turn Bluetooth on\n' $'\U000f00af' | choose)" == 0 ]] || exit 0
    rfkill unblock bluetooth
    # Bluetooth usually powers on by itself shortly after being unblocked.
    for _ in {1..10}; do is_powered && break; sleep 0.3; done
    is_powered || bluetoothctl power on > /dev/null
    is_powered || { notify "Could not turn on"; exit 1; }
fi

while true; do
    paired="$(bluetoothctl devices Paired)"
    connected="$(bluetoothctl devices Connected)"

    rows=() addresses=() names=() states=()
    while read -r _ address name; do
        # Skip nearby devices that only report their address as a name.
        [[ -n "$address" && "$name" != "${address//:/-}" ]] || continue

        if [[ "$connected" == *"$address"* ]]; then
            state="connected"; label=$'\U000f00b1'"  $name  (connected)"
        elif [[ "$paired" == *"$address"* ]]; then
            state="paired"; label=$'\U000f00af'"  $name"
        else
            state="new"; label=$'\U000f00af'"  $name  (new)"
        fi
        rows+=("$label") addresses+=("$address") names+=("$name") states+=("$state")
    done < <(bluetoothctl devices)

    count=${#names[@]}
    rows+=($'\U000f0349'"  Find new devices" $'\U000f00b2'"  Turn Bluetooth off")

    index="$(printf '%s\n' "${rows[@]}" | choose)" || exit 0
    [[ "$index" =~ ^[0-9]+$ ]] || exit 0

    case $((index - count)) in
        0) notify "Searching for 8 seconds. Put your device in pairing mode."
           bluetoothctl --timeout 8 scan on > /dev/null
           continue ;;
        1) rfkill block bluetooth && notify "Turned off"; exit 0 ;;
    esac
    break
done

address="${addresses[index]}"
name="${names[index]}"

case "${states[index]}" in
    connected)
        bluetoothctl disconnect "$address" > /dev/null && notify "Disconnected from $name"
        exit 0 ;;
    new)
        notify "Pairing with $name..."
        if ! bluetoothctl --agent NoInputNoOutput --timeout 30 pair "$address" > /dev/null; then
            notify "Could not pair with $name. Right-click the Bluetooth icon to pair devices that need a code."
            exit 1
        fi
        # Trusted devices can reconnect by themselves.
        bluetoothctl trust "$address" > /dev/null ;;
esac

notify "Connecting to $name..."
if bluetoothctl --timeout 20 connect "$address" > /dev/null; then
    notify "Connected to $name"
else
    notify "Could not connect to $name. Check that it is on and nearby."
fi
