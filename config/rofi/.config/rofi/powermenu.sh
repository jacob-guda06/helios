#!/usr/bin/env bash

# Helios power menu.
# Shows session actions in Rofi and asks for confirmation before running one.

set -euo pipefail

# Show a Rofi list using the main theme, without the search box.
# Reads "label|icon" lines and prints the selected label.
choose() {
    local lines="$1"

    while IFS='|' read -r label icon; do
        printf '%s\0icon\x1f%s\n' "$label" "$icon"
    done | rofi -dmenu -i -no-custom \
        -theme-str "window { width: 280px; } inputbar { enabled: false; } listview { lines: $lines; margin: 0; border: 0; scrollbar: false; }"
}

# Pressing Escape makes Rofi fail, which counts as cancelling.
action="$(choose 3 <<'EOF'
Log out|system-log-out
Reboot|system-reboot
Shut down|system-shutdown
EOF
)" || exit 0

# Cancel comes first, so pressing Enter twice does nothing by accident.
answer="$(choose 2 <<EOF
Cancel|dialog-cancel
$action now|dialog-warning
EOF
)" || exit 0

[[ "$answer" == "$action now" ]] || exit 0

case "$action" in
    "Log out")   hyprctl dispatch 'hl.dsp.exit()' ;;
    "Reboot")    systemctl reboot ;;
    "Shut down") systemctl poweroff ;;
esac
