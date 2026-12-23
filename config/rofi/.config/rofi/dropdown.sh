# Shared by the Helios bar menus; meant to be sourced, not run.
# Places a Rofi window below the bar, centered on the mouse pointer.

# Left edge of the dropdown, relative to the focused monitor and kept on screen.
dropdown_x() {
    local width="$1" margin=12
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

# Print the Rofi theme for a dropdown of the given width.
dropdown_theme() {
    echo "window { location: north west; anchor: north west; x-offset: $(dropdown_x "$1")px; y-offset: 10px; width: ${1}px; }"
}
