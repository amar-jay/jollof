-- Window rules ------------------------------------------------------------------------
local function float(name, match, extra)
    local r = { name = name, match = match, float = true, center = true }
    for k, v in pairs(extra or {}) do r[k] = v end
    hl.window_rule(r)
end

hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })

float("pavucontrol",   { class = "^(org.pulseaudio.pavucontrol|pavucontrol)$" }, { size = "760 520" })
float("network",       { class = "^(nm-connection-editor|blueman-manager|\\.blueman-manager-wrapped)$" }, { size = "720 520" })
float("file-dialogs",  { title = "^(Open File|Save File|Save As|Open Folder|Select a File|File Upload).*$" }, { size = "960 640" })
float("portal",        { class = "^(xdg-desktop-portal-gtk|xdg-desktop-portal-gnome)$" }, { size = "960 640" })
float("polkit",        { class = "^(polkit-gnome-authentication-agent-1|hyprpolkitagent|org.hyprland.hyprpolkitagent)$" })
float("satty",         { class = "^(com.gabm.satty)$" }, { size = "1200 780" })
float("calculator",    { class = "^(org.gnome.Calculator|qalculate-gtk)$" })
float("settings",      { title = "^(jollof Settings)$" }, { size = "monitor_w*0.72 monitor_h*0.8" })

hl.window_rule({
    name = "picture-in-picture",
    match = { title = "^(Picture-in-Picture|Picture in picture)$" },
    float = true, pin = true, size = "640 360", move = "monitor_w-660 monitor_h-400",
    keep_aspect_ratio = true, no_initial_focus = true,
})
hl.window_rule({ name = "fullscreen-inhibits-idle", match = { fullscreen = true }, idle_inhibit = "fullscreen" })
hl.window_rule({
    name = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

-- Layer rules: blur behind the shell's surfaces --------------------------------------
for _, ns in ipairs({ "jollof-bar", "jollof-dock", "jollof-notifications", "jollof-controlcenter",
                      "jollof-launcher", "jollof-calendar", "jollof-osd", "jollof-powermenu", "jollof-overview" }) do
    hl.layer_rule({ name = "blur-" .. ns, match = { namespace = "^" .. ns .. "$" }, blur = true, ignore_alpha = 0.25 })
end
-- Layer animations. Edge-anchored surfaces slide in from their edge; the full-screen
-- popouts (launcher, overview, panels, power menu) and the OSD already scale/fade their
-- content in QML, so the compositor must not also slide the whole overlay in.
hl.layer_rule({ name = "bar-anim",           match = { namespace = "^jollof-bar$" },           animation = "slide" })
hl.layer_rule({ name = "dock-anim",          match = { namespace = "^jollof-dock$" },          animation = "slide bottom" })
hl.layer_rule({ name = "notifications-anim", match = { namespace = "^jollof-notifications$" }, animation = "slide right" })
hl.layer_rule({ name = "popouts-no-anim",
                match = { namespace = "^jollof-(launcher|overview|powermenu|controlcenter|calendar|panel|osd)$" },
                no_anim = true })
hl.layer_rule({ name = "wallpaper-no-anim", match = { namespace = "^jollof-wallpaper$" }, no_anim = true })
hl.layer_rule({ name = "selection-no-anim", match = { namespace = "^(selection|hyprpicker)$" }, no_anim = true })
