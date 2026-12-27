-- Input devices and gestures.
hl.config({
    input = {
        kb_layout = "us",
        kb_options = "compose:ralt",
        repeat_rate = 35,
        repeat_delay = 280,
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = {
            natural_scroll = true,
            tap_to_click = true,
            disable_while_typing = true,
            scroll_factor = 0.6,
        },
    },
    cursor = { hide_on_key_press = true },
})

hl.config({
    gestures = {
        workspace_swipe_distance = 600,          -- px of finger travel for one workspace
        workspace_swipe_cancel_ratio = 0.2,      -- release before 20% and it snaps back
        workspace_swipe_min_speed_to_force = 20, -- a quick flick always switches
        workspace_swipe_create_new = true,       -- swiping past the last one makes a new one
        workspace_swipe_direction_lock = true,
        workspace_swipe_touch = true,            -- touchscreen edge swipes too
    },
})

-- Interactive trackpad gestures: these follow your fingers and can be cancelled midway.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })                  -- switch workspace
hl.gesture({ fingers = 3, direction = "down", action = "special", workspace_name = "scratch" }) -- pull down the scratchpad
hl.gesture({ fingers = 3, direction = "up",                                                    -- workspace overview
             action = function() hl.exec_cmd("qs ipc call overview toggle") end })
hl.gesture({ fingers = 4, direction = "pinch", action = "fullscreen" })                       -- pinch to (un)fullscreen
hl.gesture({ fingers = 3, direction = "swipe", mods = "SUPER", action = "move" })             -- SUPER + swipe drags a window
hl.gesture({ fingers = 3, direction = "pinch", mods = "SUPER", action = "float" })            -- SUPER + pinch floats/tiles
