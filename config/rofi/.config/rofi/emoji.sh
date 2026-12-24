#!/usr/bin/env bash

# Helios emoji picker (needs the rofi-emoji and wtype packages).
# Search by name or keyword, such as "laugh"; Enter copies the emoji
# and pastes it into the focused window.
# Extra options are passed on to Rofi.

set -euo pipefail

# Compact grid of emoji without their names.
theme='
window { width: 400px; }
mainbox { padding: 12px; }
inputbar { padding: 8px 12px; }
entry { placeholder: "Search emoji"; placeholder-color: #a89984; }
listview { columns: 8; lines: 5; flow: horizontal; fixed-columns: true; margin: 8px 0 0 0; spacing: 4px; }
element { padding: 6px 0; }
element-text { font: "Noto Sans, Noto Color Emoji 16"; horizontal-align: 0.5; }
element normal.normal, element alternate.normal { background-color: transparent; }
'

emoji="$(rofi -modi emoji -show emoji -emoji-mode stdout -no-show-icons \
    -emoji-format '{emoji}' -theme-str "$theme" "$@")" || exit 0
[[ -n "$emoji" ]] || exit 0

printf '%s' "$emoji" | wl-copy
sleep 0.1 # Let the window regain focus after Rofi closes

# Paste instead of typing, because Chrome garbles typed emoji.
# Kitty pastes with Ctrl+Shift+V, other apps with Ctrl+V.
case "$(hyprctl activewindow -j | jq -r '.class // empty')" in
    "")    ;; # No window to paste into
    kitty) wtype -M ctrl -M shift -k v -m shift -m ctrl ;;
    *)     wtype -M ctrl -k v -m ctrl ;;
esac
