-- General appearance settings.
-- These control window spacing, borders, layout, and visual effects.

hl.config({
    general = {
        gaps_in  = 5,
        gaps_out = { top = 10, right = 20, bottom = 10, left = 20 },

        border_size = 2,

        col = {
            active_border   = "rgba(E0AF68ff)",
            inactive_border = "rgba(3c3836ff)",
        },

        -- Allow resizing by dragging window borders and gaps.
        resize_on_border = false,

        -- Keep tearing disabled for normal desktop use.
        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,

        -- Window transparency: focused and unfocused.
        active_opacity   = 0.95,
        inactive_opacity = 0.85,

        -- Subtle dark shadow around windows.
        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        -- Soft blur behind transparent windows.
        blur = {
            enabled  = true,
            size     = 3,
            passes   = 1,
            vibrancy = 0.1696,
        },
    },
})
