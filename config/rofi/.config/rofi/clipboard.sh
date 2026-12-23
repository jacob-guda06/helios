#!/usr/bin/env bash

# Helios clipboard history.
# Enter copies the selected entry again; Alt+D deletes it from the history.

set -euo pipefail

while true; do
    status=0
    entry="$(cliphist list | rofi -dmenu -i -no-custom -no-show-icons \
        -display-columns 2 \
        -kb-custom-1 "Alt+d" \
        -theme-str 'window { width: 640px; } entry { placeholder: "Search clipboard (Alt+D deletes)"; placeholder-color: #a89984; } listview { scrollbar: false; }')" || status=$?

    # Nothing selected, for example with an empty history.
    [[ -n "$entry" ]] || exit 0

    case "$status" in
        0)  cliphist decode <<< "$entry" | wl-copy; exit 0 ;;
        10) cliphist delete <<< "$entry" ;;
        *)  exit 0 ;;
    esac
done
