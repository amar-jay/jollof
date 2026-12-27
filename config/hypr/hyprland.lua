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
-- the jollof CLI and tools fetched by scripts/extras.sh live here; display managers don't
-- always put it on PATH
local path = os.getenv("PATH") or "/usr/local/bin:/usr/bin:/bin"
if not (":" .. path .. ":"):find(":" .. home .. "/.local/bin:", 1, true) then   -- reloads re-run this
    hl.env("PATH", home .. "/.local/bin:" .. path)
end
hl.env("ZDOTDIR", home .. "/.config/zsh")                         -- amar-jay's zsh config (+ jollof.zsh)
hl.env("LG_CONFIG_FILE", home .. "/.config/lazygit/config.yml," .. home .. "/.config/lazygit/jollof.yml")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("SDL_VIDEODRIVER", "wayland")
hl.env("CLUTTER_BACKEND", "wayland")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- NVIDIA: hardware video decoding through nvidia-vaapi-driver, when the driver and it are
-- installed (Hyprland itself needs nothing else with driver 555+ and nvidia_drm modeset).
local function exists(path) local f = io.open(path, "r"); if f then f:close() end; return f ~= nil end
if exists("/proc/driver/nvidia/version") then
    for _, dir in ipairs({ "/usr/lib/x86_64-linux-gnu/dri", "/usr/lib/dri", "/usr/lib64/dri" }) do
        if exists(dir .. "/nvidia_drv_video.so") then
            hl.env("LIBVA_DRIVER_NAME", "nvidia")
            hl.env("NVD_BACKEND", "direct")
            break
        end
    end
end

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
