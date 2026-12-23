-- Settings for the available Hyprland layouts.

-- Dwindle: preserve the current split when adding windows.
hl.config({
    dwindle = {
        preserve_split = true,
    },
})

-- Master: new windows use the master position.
hl.config({
    master = {
        new_status = "master",
    },
})

-- Scrolling layout: use fullscreen when only one column exists.
hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})
