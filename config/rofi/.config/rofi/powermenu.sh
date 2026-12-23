#!/usr/bin/env bash

# Helios power menu.
# Shows session actions in Rofi and asks for confirmation before ending the session.
# Opens centered, or below the bar when run with --dropdown.

set -euo pipefail

# Fixing the top edge keeps both steps aligned, whatever their height.
position="window { width: 280px; location: north; anchor: north; y-offset: 40%; }"
if [[ "${1:-}" == "--dropdown" ]]; then
    source "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/dropdown.sh"
    position="$(dropdown_theme 280)"
fi

# Show a Rofi list using the main theme, without the search box.
# Reads "label|icon" lines and prints the selected label.
choose() {
    local lines="$1" selected="${2:-0}"

    while IFS='|' read -r label icon; do
        printf '%s\0icon\x1f%s\n' "$label" "$icon"
    done | rofi -dmenu -i -no-custom -selected-row "$selected" \
        -theme-str "$position" \
        -theme-str "inputbar { enabled: false; } listview { lines: $lines; margin: 0; border: 0; scrollbar: false; }"
}

# Pressing Escape makes Rofi fail, which counts as cancelling.
action="$(choose 4 <<'EOF'
Lock|system-lock-screen
Log out|system-log-out
Reboot|system-reboot
Shut down|system-shutdown
EOF
)" || exit 0

# Locking is harmless, so it needs no confirmation.
if [[ "$action" == "Lock" ]]; then
    pidof hyprlock >/dev/null || exec hyprlock
    exit 0
fi

# Cancel is preselected, so pressing Enter twice does nothing by accident.
# It is second because only Lock, which skips this step, sits in the first row:
# a double-click on any other action lands on Cancel or outside the menu.
answer="$(choose 2 1 <<EOF
$action now|dialog-warning
Cancel|dialog-cancel
EOF
)" || exit 0

[[ "$answer" == "$action now" ]] || exit 0

case "$action" in
    "Log out")   hyprctl dispatch 'hl.dsp.exit()' ;;
    "Reboot")    systemctl reboot ;;
    "Shut down") systemctl poweroff ;;
esac
