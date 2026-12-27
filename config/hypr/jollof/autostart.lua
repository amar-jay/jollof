-- Started once per session.
hl.on("hyprland.start", function()
    hl.exec_cmd("quickshell")                                         -- the jollof shell
    hl.exec_cmd("wl-paste --type text --watch cliphist store")        -- clipboard history
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("command -v hyprpolkitagent >/dev/null && hyprpolkitagent")
    hl.exec_cmd("command -v dbus-update-activation-environment >/dev/null && dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
end)
