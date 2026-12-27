-- Look and feel. Colours come from jollof/colors.lua (regenerated on wallpaper change).
local ok, colors = pcall(require, "jollof.colors")
if not ok then
    colors = {
        active_border = "rgba(d0bcffee)", inactive_border = "rgba(49454faa)", shadow = "rgba(00000099)",
        group_active = "rgba(ccc2dcee)", group_inactive = "rgba(2b292fcc)",
    }
end

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 10,
        border_size = 2,
        col = { active_border = colors.active_border, inactive_border = colors.inactive_border },
        resize_on_border = true,
        allow_tearing = false,
        layout = "dwindle",
    },
    decoration = {
        rounding = 14,          -- matches the shell's large corner radius
        rounding_power = 2.5,   -- squircle-ish corners
        active_opacity = 1.0,
        inactive_opacity = 0.97,
        dim_inactive = true,
        dim_strength = 0.04,
        shadow = {
            enabled = true,
            range = 22,
            render_power = 3,
            offset = "0 6",
            color = colors.shadow,
        },
        blur = {
            enabled = true,
            size = 8,
            passes = 3,
            noise = 0.02,
            contrast = 1.0,
            brightness = 0.9,
            vibrancy = 0.25,
            popups = true,
        },
    },
    group = {
        col = { border_active = colors.group_active, border_inactive = colors.group_inactive },
    },
    dwindle = { preserve_split = true, smart_split = false },
    master = { new_status = "master" },
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        force_default_wallpaper = 0,
        focus_on_activate = true,
        animate_manual_resizes = true,
        animate_mouse_windowdragging = false,
    },
    animations = { enabled = true },
})

-- Motion: M3-style emphasized curves plus springs for windows.
hl.curve("emphasized",    { type = "bezier", points = { {0.05, 0.7}, {0.1, 1} } })
hl.curve("emphasizedIn",  { type = "bezier", points = { {0.3, 0},    {0.8, 0.15} } })
hl.curve("standard",      { type = "bezier", points = { {0.2, 0},    {0, 1} } })
hl.curve("linear",        { type = "bezier", points = { {0, 0},      {1, 1} } })
hl.curve("springy",       { type = "spring", mass = 1, stiffness = 260, damping = 22 })
hl.curve("soft",          { type = "spring", mass = 1, stiffness = 180, damping = 24 })

hl.animation({ leaf = "global",        enabled = true, speed = 8,   bezier = "standard" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4.5, spring = "springy" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.2, spring = "springy", style = "popin 85%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 2.2, bezier = "emphasizedIn", style = "popin 85%" })
hl.animation({ leaf = "windowsMove",   enabled = true, speed = 4.5, spring = "soft" })
hl.animation({ leaf = "border",        enabled = true, speed = 6,   bezier = "emphasized" })
hl.animation({ leaf = "borderangle",   enabled = true, speed = 60,  bezier = "linear", style = "loop" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3,   bezier = "standard" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 3.5, bezier = "emphasized", style = "slide" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 2,   bezier = "emphasizedIn", style = "fade" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 4,   spring = "soft", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4, spring = "soft", style = "slidevert" })
