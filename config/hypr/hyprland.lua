-- Minimal config for testing a dev build of Hyprland (0.57+ uses Lua configs).
-- The bar is Quickshell, loaded from ~/.config/quickshell/shell.qml.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.env("XCURSOR_THEME", "Adwaita")
hl.env("XCURSOR_SIZE", "24")

-- Colours generated from the wallpaper by `jollof theme apply` (falls back to defaults).
local ok, colors = pcall(require, "jollof.colors")
if not ok then
    colors = { active_border = "rgba(d0bcffee)", inactive_border = "rgba(49454faa)", shadow = "rgba(00000099)" }
end

hl.config({
    general     = {
        gaps_in = 4, gaps_out = 8, border_size = 2,
        col = { active_border = colors.active_border, inactive_border = colors.inactive_border },
    },
    decoration  = { rounding = 6 },
    animations  = { enabled = false },   -- keeps software/nested sessions snappy
    misc        = { disable_hyprland_logo = true, disable_splash_rendering = true },
    debug       = { disable_logs = false, enable_stdout_logs = true },
})

local mod = "SUPER"
hl.bind(mod .. " + Return",      hl.dsp.exec_cmd("foot"))
hl.bind(mod .. " + Q",           hl.dsp.window.close())
hl.bind(mod .. " + SHIFT + E",   hl.dsp.exit())
hl.bind(mod .. " + SHIFT + R",   hl.dsp.exec_cmd("pkill -x quickshell; quickshell"))  -- reload bar
hl.bind(mod .. " + space",       hl.dsp.exec_cmd("qs ipc call launcher toggle"))
hl.bind(mod .. " + V",           hl.dsp.exec_cmd("qs ipc call launcher open ';'"))
hl.bind(mod .. " + period",      hl.dsp.exec_cmd("qs ipc call launcher open ':'"))
hl.bind(mod .. " + 1",           hl.dsp.focus({ workspace = 1 }))
hl.bind(mod .. " + 2",           hl.dsp.focus({ workspace = 2 }))

hl.on("hyprland.start", function()
    hl.exec_cmd("wl-paste --type text --watch cliphist store")    -- clipboard history
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("quickshell")   -- reads ~/.config/quickshell/shell.qml
    hl.exec_cmd("foot")
end)
