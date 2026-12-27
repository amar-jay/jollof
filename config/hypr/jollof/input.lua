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

-- three-finger swipe between workspaces
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
