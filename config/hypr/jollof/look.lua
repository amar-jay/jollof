-- Look and feel. Colours come from jollof/colors.lua (regenerated on wallpaper change).
local ok, colors = pcall(require, "jollof.colors")
if not ok then
    colors = {
        active_border = { colors = { "rgba(d0bcffee)", "rgba(efb8c8ee)" }, angle = 45 },
        inactive_border = "rgba(49454faa)", shadow = "rgba(00000099)", shadow_inactive = "rgba(00000055)",
        group_active = "rgba(ccc2dcee)", group_inactive = "rgba(2b292fcc)",
        blur_tint = "rgba(d0bcff14)", aurora1 = "rgba(d0bcff66)", aurora2 = "rgba(efb8c866)",
    }
end

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 10,
        border_size = 2,
        -- active border is a primary -> tertiary gradient; borderangle (below) slowly rotates it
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
        -- inactive windows dim (animated by fadeDim); the scratchpad dims what's behind it
        dim_inactive = true,
        dim_strength = 0.1,
        dim_special = 0.35,
        dim_around = 0.45,
        shadow = {
            enabled = true,
            range = 22,
            render_power = 3,
            offset = "0 6",
            color = colors.shadow,
            color_inactive = colors.shadow_inactive or colors.shadow,
        },
        -- Dual-Kawase blur behind translucent windows, popups and the shell's layers
        -- (layer blur is opted in per namespace in rules.lua). The tint is whatever
        -- translucent surface sits on top: the shell panels use the theme surface colour.
        blur = {
            enabled = true,
            variant = "kawase",     -- Settings → Appearance → Blur style overrides this (see below)
            size = 6,               -- Settings → Blur strength overrides size and passes
            passes = 2,
            noise = 0.02,           -- grain, hides banding
            contrast = 1.0,
            brightness = 0.9,
            vibrancy = 0.25,        -- saturation boost for blurred colours
            vibrancy_darkness = 0.15,
            popups = true,
            input_methods = true,
            -- themed colours for the fancier variants, regenerated with the wallpaper
            acrylic = { tint = colors.blur_tint },
            aurora = { color1 = colors.aurora1, color2 = colors.aurora2 },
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

-- Choices made in the shell's Settings app (blur style), saved so they survive reloads.
-- user.lua is loaded after this file, so it still has the last word.
do
    local state = (os.getenv("XDG_STATE_HOME") or ((os.getenv("HOME") or "") .. "/.local/state"))
    local okShell, shell = pcall(dofile, state .. "/jollof/hypr-settings.lua")
    if okShell and type(shell) == "table" and type(shell.blur) == "table" then
        hl.config({ decoration = { blur = shell.blur } })
    end
end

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
-- windowsMove also drives fullscreen/maximise transitions (the window springs to its new
-- geometry while windows behind it fade via fadeIn/fadeOut) and manual resizes.
hl.animation({ leaf = "windowsMove",   enabled = true, speed = 4.5, spring = "soft" })
hl.animation({ leaf = "border",        enabled = true, speed = 6,   bezier = "emphasized" })
hl.animation({ leaf = "borderangle",   enabled = true, speed = 60,  bezier = "linear", style = "loop" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3,   bezier = "standard" })
hl.animation({ leaf = "fadeSwitch",    enabled = true, speed = 3,   bezier = "standard" })   -- focus / fullscreen cross-fades
hl.animation({ leaf = "fadeDim",       enabled = true, speed = 4,   bezier = "standard" })   -- inactive dimming
hl.animation({ leaf = "fadeShadow",    enabled = true, speed = 4,   bezier = "standard" })
-- Layer-shell surfaces slide in from their nearest edge (per-namespace overrides live in
-- rules.lua; the shell's full-screen popouts animate themselves).
hl.animation({ leaf = "layersIn",      enabled = true, speed = 3.5, bezier = "emphasized", style = "slide" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 2,   bezier = "emphasizedIn", style = "slide" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 3,   bezier = "standard" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 2,   bezier = "emphasizedIn" })
hl.animation({ leaf = "fadePopups",    enabled = true, speed = 2.5, bezier = "standard" })
-- Workspaces slide horizontally (and follow the finger during swipe gestures); the
-- scratchpad drops in vertically.
hl.animation({ leaf = "workspaces",    enabled = true, speed = 4,   spring = "soft", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4, spring = "soft", style = "slidevert" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 4,   bezier = "emphasized" })
hl.animation({ leaf = "monitorAdded",  enabled = true, speed = 5,   bezier = "emphasized" })
