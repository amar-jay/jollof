-- jollof Hyprland config (Hyprland 0.57+, Lua).
--
--   jollof/colors.lua     generated from the wallpaper by `jollof theme apply`
--   jollof/look.lua       gaps, borders, blur, shadows, animations
--   jollof/input.lua      keyboard, touchpad, gestures
--   jollof/rules.lua      window and layer rules
--   jollof/binds.lua      keybinds (each has a description; see Settings → Keybinds)
--   jollof/autostart.lua  shell, clipboard history, agents
--   user.lua              optional personal overrides, loaded last and never overwritten

-- JOLLOF_SCALE / JOLLOF_MODE override the automatic scale and mode, e.g. for the headless
-- test session (`make up RES=2560x1440`).
local scale = os.getenv("JOLLOF_SCALE")
hl.monitor({ output = "", mode = os.getenv("JOLLOF_MODE") or "preferred", position = "auto",
             scale = scale and tonumber(scale) or "auto" })

-- Environment for apps launched from the session
hl.env("XCURSOR_THEME", "Adwaita")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")                          -- Qt apps take the wallpaper palette
local home = os.getenv("HOME") or ""
hl.env("ZDOTDIR", home .. "/.config/zsh")                         -- amar-jay's zsh config (+ jollof.zsh)
hl.env("LG_CONFIG_FILE", home .. "/.config/lazygit/config.yml," .. home .. "/.config/lazygit/jollof.yml")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("SDL_VIDEODRIVER", "wayland")
hl.env("CLUTTER_BACKEND", "wayland")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Programs used by binds; the shell's Settings → Apps has its own copy for the launcher.
JOLLOF = {
    terminal    = "foot",
    fileManager = "nautilus",
    browser     = "firefox",
    editor      = "nvim",
}
hl.env("EDITOR", JOLLOF.editor)
hl.env("VISUAL", JOLLOF.editor)

require("jollof.look")
require("jollof.input")
require("jollof.rules")
require("jollof.binds")
require("jollof.autostart")

pcall(require, "user")
