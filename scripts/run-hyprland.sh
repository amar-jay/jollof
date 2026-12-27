#!/usr/bin/env bash
# Launch the Hyprland build from /src/build inside the container.
#   nested   : runs as a window on the host compositor (pass WAYLAND_DISPLAY/DISPLAY through)
#   headless : starts an invisible headless labwc as the parent and nests Hyprland in it.
#              (aquamarine's headless backend has no allocator of its own, and the DRM
#              backend would need a seat + DRM master, so this is the container-safe path.)
# Usage: run-hyprland [auto|nested|headless] [extra Hyprland args...]
set -euo pipefail

MODE="${1:-auto}"; shift || true
BIN="${HYPRLAND_BIN:-/src/hyprland/build/Hyprland}"
CONF="${HYPRLAND_CONF:-$HOME/.config/hypr/hyprland.lua}"
# Prefer a Mesa-driven render node (i915/xe/amdgpu/...): the container's Mesa cannot drive
# the NVIDIA proprietary driver unless the NVIDIA container toolkit injects its userspace.
pick_render_node() {
    local n drv fallback=""
    for n in /dev/dri/renderD*; do
        [[ -e "$n" ]] || continue
        drv=$(basename "$(readlink -f "/sys/class/drm/$(basename "$n")/device/driver")" 2>/dev/null)
        if [[ "$drv" == nvidia ]]; then fallback=${fallback:-$n}; else echo "$n"; return; fi
    done
    echo "$fallback"
}
RENDER_NODE="${RENDER_NODE:-$(pick_render_node)}"

[[ -x "$BIN" ]] || { echo "No Hyprland binary at $BIN - build first (scripts/build.sh)"; exit 1; }
mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"

# Notifications, tray and MPRIS need a session bus: re-exec under one if we lack it.
if [[ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]] && command -v dbus-run-session >/dev/null; then
    exec dbus-run-session -- "$0" "$MODE" "$@"
fi

# Audio for the volume widget/OSD: start PipeWire with a virtual sink unless disabled
# (AUDIO=0) or a PipeWire instance is already reachable.
start_audio() {
    [[ "${AUDIO:-1}" == 1 ]] && command -v pipewire >/dev/null || return 0
    [[ -S "$XDG_RUNTIME_DIR/pipewire-0" ]] && return 0
    pipewire >/tmp/pipewire.log 2>&1 &
    for _ in $(seq 50); do [[ -S "$XDG_RUNTIME_DIR/pipewire-0" ]] && break; sleep 0.1; done
    wireplumber >/tmp/wireplumber.log 2>&1 &
    pipewire-pulse >/tmp/pipewire-pulse.log 2>&1 &
    # The null sink can only be created once wireplumber is up ("Not supported" before
    # that), so retry. Audio is best-effort: never let it abort the session.
    for _ in $(seq 50); do
        pactl load-module module-null-sink sink_name=virtual \
            sink_properties=device.description=Virtual >/dev/null 2>&1 && break
        sleep 0.1
    done
    pactl set-default-sink virtual >/dev/null 2>&1 || true
}

if [[ "$MODE" == auto ]]; then
    if [[ -n "${WAYLAND_DISPLAY:-}" || -n "${DISPLAY:-}" ]]; then MODE=nested; else MODE=headless; fi
fi

case "$MODE" in
  nested) start_audio || true ;;   # a virtual sink; the host's audio isn't shared
  headless)
    [[ -n "$RENDER_NODE" ]] || { echo "headless mode needs a GPU render node: run with --device /dev/dri"; exit 1; }
    unset DISPLAY
    export WLR_BACKENDS=headless WLR_RENDERER=gles2 WLR_RENDER_DRM_DEVICE="$RENDER_NODE" WLR_LIBINPUT_NO_DEVICES=1
    rm -f "$XDG_RUNTIME_DIR"/wayland-*
    WAYLAND_DISPLAY= labwc >/tmp/labwc-parent.log 2>&1 &
    PARENT=""
    for _ in $(seq 50); do
        PARENT=$(cd "$XDG_RUNTIME_DIR" && ls -1 wayland-[0-9] 2>/dev/null | head -1) && [[ -n "$PARENT" ]] && break
        sleep 0.1
    done
    [[ -n "$PARENT" ]] || { echo "headless parent (labwc) failed:"; cat /tmp/labwc-parent.log; exit 1; }
    export WAYLAND_DISPLAY="$PARENT"
    export JOLLOF_SCALE="${JOLLOF_SCALE:-1}"   # headless outputs report no physical size
    unset WLR_BACKENDS WLR_RENDERER WLR_RENDER_DRM_DEVICE WLR_LIBINPUT_NO_DEVICES
    start_audio || true
    ;;
  *) echo "unknown mode: $MODE (use nested|headless)"; exit 2 ;;
esac

echo "[run-hyprland] mode=$MODE bin=$BIN config=$CONF parent=${WAYLAND_DISPLAY:-${DISPLAY:-}} render=${RENDER_NODE:-n/a}"
# Since 0.57 Hyprland expects its start-hyprland watchdog (it shows a warning otherwise).
# WATCHDOG=0 runs the binary directly, e.g. under gdb.
WD="${START_HYPRLAND:-$(dirname "$BIN")/start/start-hyprland}"
if [[ "${WATCHDOG:-1}" == 1 && -x "$WD" ]]; then
    exec "$WD" --path "$BIN" -- --config "$CONF" "$@"
fi
exec "$BIN" --config "$CONF" "$@"
