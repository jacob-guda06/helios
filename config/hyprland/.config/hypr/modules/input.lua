-- Keyboard, mouse, touchpad, and gesture settings.

hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        -- Focus the window under the pointer.
        follow_mouse = 1,

        -- -1.0 to 1.0; zero leaves pointer sensitivity unchanged.
        sensitivity = 0,

        touchpad = {
            natural_scroll = true,
        },
    },
})

-- Custom mouse sensitivity for the external mouse.
hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})

-- Three-finger horizontal swipe switches workspaces.
hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})
