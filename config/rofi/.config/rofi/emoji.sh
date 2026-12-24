#!/usr/bin/env bash

# Helios emoji picker (needs the rofi-emoji package).
# Search by name or keyword, such as "laugh"; Enter copies the emoji.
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

exec rofi -modi emoji -show emoji -emoji-mode copy -no-show-icons \
    -emoji-format '{emoji}' -theme-str "$theme" "$@"
