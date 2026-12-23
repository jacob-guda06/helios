-- General behavior that does not belong to another configuration module.

hl.config({
    misc = {
        -- -1 uses the default wallpaper behavior.
        force_default_wallpaper = -1,

        -- Keep the Hyprland logo enabled.
        disable_hyprland_logo = false,
    },

    layers = {
        -- Allow new top layers over an existing fullscreen window.
        allow_new_top_layers_over_existing_fullscreen = true,
    },
})
