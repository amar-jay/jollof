-- Keybinds. Every bind carries a description, which the shell's Settings → Keybinds page
-- reads back from `hyprctl binds`, so the cheat sheet never drifts from the config.
local mod = "SUPER"
local function bind(keys, action, desc, opts)
    opts = opts or {}
    opts.description = desc
    hl.bind(keys, action, opts)
end
local function qs(cmd) return hl.dsp.exec_cmd("qs ipc call " .. cmd) end
local exec = hl.dsp.exec_cmd

-- apps
bind(mod .. " + Return",        exec(JOLLOF.terminal),    "Terminal")
bind(mod .. " + SHIFT + Return", exec(JOLLOF.terminal .. " -e tmux new-session -A -s main"), "Terminal in tmux (attaches to 'main')")
bind(mod .. " + ALT + Return",  exec(JOLLOF.terminal .. " -e " .. JOLLOF.editor), "Neovim")
bind(mod .. " + E",             exec(JOLLOF.fileManager), "File manager")
bind(mod .. " + ALT + E",       exec(JOLLOF.terminal .. " -e yazi"), "Yazi (terminal file manager)")
bind(mod .. " + B",             exec(JOLLOF.browser),     "Browser")

-- shell
bind(mod .. " + space",         qs("launcher toggle"),           "Launcher")
bind(mod .. " + V",             qs("launcher open ';'"),         "Clipboard history")
bind(mod .. " + period",        qs("launcher open ':'"),         "Emoji picker")
bind(mod .. " + Tab",           qs("overview toggle"),           "Workspace overview")
bind(mod .. " + N",             qs("controlcenter toggle"),      "Control centre")
bind(mod .. " + C",             qs("calendar toggle"),           "Calendar")
bind(mod .. " + comma",         qs("settingsapp toggle"),        "Settings")
bind(mod .. " + Escape",        qs("session menu"),              "Power menu")
bind(mod .. " + L",             qs("lock lock"),                 "Lock screen")
bind(mod .. " + SHIFT + W",     qs("wallpaper random"),          "Random wallpaper")
bind(mod .. " + SHIFT + T",     qs("wallpaper toggleMode"),      "Toggle dark / light")
bind(mod .. " + SHIFT + N",     qs("notifications dnd"),         "Toggle Do Not Disturb")
bind(mod .. " + SHIFT + I",     qs("idle caffeine"),             "Toggle keep-awake")

-- capture
bind("Print",                   exec("jollof screenshot region"),       "Screenshot region")
bind("SHIFT + Print",           exec("jollof screenshot screen"),       "Screenshot screen")
bind("CTRL + Print",            exec("jollof screenshot window"),       "Screenshot window")
bind(mod .. " + SHIFT + S",     exec("jollof screenshot region -edit"), "Screenshot region and annotate")
bind(mod .. " + SHIFT + R",     qs("recorder toggle"),                  "Start / stop screen recording")
bind(mod .. " + ALT + R",       qs("recorder region"),                  "Record a region")
bind(mod .. " + SHIFT + C",     exec("hyprpicker -a -f hex"),           "Colour picker")

-- windows
bind(mod .. " + Q",             hl.dsp.window.close(),                     "Close window")
bind(mod .. " + F",             hl.dsp.window.fullscreen(),                "Fullscreen")
bind(mod .. " + SHIFT + F",     hl.dsp.window.float({ action = "toggle" }), "Toggle floating")
bind(mod .. " + P",             hl.dsp.window.pseudo(),                    "Pseudo-tile")
bind(mod .. " + T",             hl.dsp.layout("togglesplit"),              "Toggle split direction")
bind(mod .. " + SHIFT + P",     hl.dsp.window.pin(),                       "Pin floating window")
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right",
                        left = "left", down = "down", up = "up", right = "right" }) do
    if key ~= "l" then  -- SUPER+L locks; use the arrow keys or SUPER+SHIFT+L to move right
        bind(mod .. " + " .. key, hl.dsp.focus({ direction = dir }), "Focus " .. dir)
    end
    bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = dir }), "Move window " .. dir)
end
for key, d in pairs({ left = { -40, 0 }, right = { 40, 0 }, up = { 0, -40 }, down = { 0, 40 } }) do
    bind(mod .. " + CTRL + " .. key, hl.dsp.window.resize({ x = d[1], y = d[2], relative = true }), "Resize window", { repeating = true })
end
bind(mod .. " + mouse:272", hl.dsp.window.drag(),   "Drag window",   { mouse = true })
bind(mod .. " + mouse:273", hl.dsp.window.resize(), "Resize window", { mouse = true })

-- workspaces
for i = 1, 10 do
    local key = i % 10
    bind(mod .. " + " .. key,         hl.dsp.focus({ workspace = i }),       "Workspace " .. i)
    bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), "Move window to workspace " .. i)
end
bind(mod .. " + S",             hl.dsp.workspace.toggle_special("scratch"),           "Scratchpad")
bind(mod .. " + ALT + S",       hl.dsp.window.move({ workspace = "special:scratch" }), "Move window to scratchpad")
bind(mod .. " + mouse_down",    hl.dsp.focus({ workspace = "e+1" }), "Next workspace")
bind(mod .. " + mouse_up",      hl.dsp.focus({ workspace = "e-1" }), "Previous workspace")
bind(mod .. " + CTRL + right",  hl.dsp.focus({ workspace = "e+1" }), "Next workspace")
bind(mod .. " + CTRL + left",   hl.dsp.focus({ workspace = "e-1" }), "Previous workspace")

-- hardware keys (work on the lock screen too); the shell shows the OSD
local hw = { locked = true, repeating = true }
bind("XF86AudioRaiseVolume",   qs("audio up"),       "Volume up", hw)
bind("XF86AudioLowerVolume",   qs("audio down"),     "Volume down", hw)
bind("XF86AudioMute",          qs("audio mute"),     "Mute", { locked = true })
bind("XF86AudioMicMute",       qs("audio micMute"),  "Mute microphone", { locked = true })
bind("XF86MonBrightnessUp",    qs("brightness up"),  "Brightness up", hw)
bind("XF86MonBrightnessDown",  qs("brightness down"),"Brightness down", hw)
bind("XF86AudioPlay",          exec("playerctl play-pause"), "Play / pause", { locked = true })
bind("XF86AudioPause",         exec("playerctl play-pause"), "Play / pause", { locked = true })
bind("XF86AudioNext",          exec("playerctl next"),       "Next track", { locked = true })
bind("XF86AudioPrev",          exec("playerctl previous"),   "Previous track", { locked = true })
bind("switch:on:Lid Switch",   qs("lock lock"),              "Lock when the lid closes", { locked = true })

bind(mod .. " + SHIFT + E",    hl.dsp.exit(), "Exit Hyprland")
