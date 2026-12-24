-- Programs started once, when the Hyprland session begins.

hl.on("hyprland.start", function()
    hl.exec_cmd("waybar")    -- Status bar
    hl.exec_cmd("mako")      -- Notifications
    hl.exec_cmd("hyprpaper") -- Wallpaper
    hl.exec_cmd("hypridle")  -- Lock and screen-off timers

    -- Warn when the battery is low.
    hl.exec_cmd("~/.config/hypr/scripts/battery-alert.py")

    -- Record copied text and images for the clipboard history menu.
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)
