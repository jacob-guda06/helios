-- Default applications used by Hyprland keybindings and other modules.
-- Return these values so other modules can access them.

local programs = {
    terminal    = "kitty",
    fileManager = "kitty -e yazi",
    menu        = "rofi -show drun",
    powerMenu   = "~/.config/rofi/powermenu.sh",
    clipboard   = "~/.config/rofi/clipboard.sh",
    emoji       = "~/.config/rofi/emoji.sh",
}

return programs
