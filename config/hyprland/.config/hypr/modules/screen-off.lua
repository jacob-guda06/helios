-- While the screen is off, the first key press only turns it back on, so it
-- does not end up in the password field. Hypridle turns this mode on and off.

hl.define_submap("screen-off", "reset", function()
    hl.bind("catchall", hl.dsp.dpms({ action = "on" }), { locked = true })
end)
