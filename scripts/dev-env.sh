# Sourced inside the dev session container (scripts/dev.sh does this for every command):
# points hyprctl/qs/grim at the running session and keeps a virtual keyboard attached.

export HYPRLAND_INSTANCE_SIGNATURE=$(ls -t "$XDG_RUNTIME_DIR/hypr" 2>/dev/null | head -1)
# Hyprland's own Wayland socket (wayland-1 under the headless parent, varies when nested)
WAYLAND_DISPLAY=$(hyprctl -j instances 2>/dev/null | sed -n 's/.*"wl_socket": *"\([^"]*\)".*/\1/p' | head -1)
export WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-wayland-1}
qs_pid=$(pgrep -x quickshell | head -1)
[[ -n "$qs_pid" ]] && export DBUS_SESSION_BUS_ADDRESS=$(tr '\0' '\n' </proc/$qs_pid/environ 2>/dev/null | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p')
export PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native

# Without a keyboard on the seat, layer surfaces never get keyboard focus (headless has none).
pgrep -f "wtype -s 3600000" >/dev/null || (setsid wtype -s 3600000 >/dev/null 2>&1 &)

# Quickshell warnings/errors, minus the noise of services the container doesn't run.
qslog() { quickshell log 2>&1 | grep -E "WARN|ERROR" | grep -vE "upower|portal|Could not connect to DBus|powerprofilesctl|Network will not work|dropped operation"; }

# Copy the repo's Hyprland config (mounted read-only at /src/config/hypr) over the live one,
# keeping the generated colors.lua so the current theme survives.
sync_hypr() {
    (cd /src/config/hypr && find . -type f ! -name colors.lua -exec cp --parents {} "$HOME/.config/hypr/" \;)
}

# Open a shell panel by name (launcher, controlcenter, calendar, overview, settingsapp,
# powermenu, lock); `panel NAME close` undoes it.
panel() {
    case "$1:${2:-open}" in
        powermenu:open)  qs ipc call session menu ;;
        powermenu:close) wtype -k Escape ;;
        lock:open)       qs ipc call lock lock ;;
        lock:close)      sleep 0.3; wtype dev; wtype -k Return ;;   # the container user's test password
        *:open)          qs ipc call "$1" toggle ;;
        *:close)         qs ipc call "$1" toggle ;;
    esac >/dev/null
}

export -f qslog sync_hypr panel   # survive into `make sh`'s interactive bash
