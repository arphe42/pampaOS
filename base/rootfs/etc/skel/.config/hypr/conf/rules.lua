hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name       = "gamescope-fullscreen",
    match      = { class = "^(gamescope)$" },
    fullscreen = true,
    immediate  = true,
})
