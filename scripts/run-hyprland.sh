#!/usr/bin/env bash
# Launch the Hyprland build from /src/build inside the container.
#   nested   : runs as a window on the host compositor (pass WAYLAND_DISPLAY/DISPLAY through)
#   headless : starts an invisible headless sway as the parent and nests Hyprland in it.
#              (aquamarine's headless backend has no allocator of its own, and the DRM
#              backend would need a seat + DRM master, so this is the container-safe path.)
# Usage: run-hyprland [auto|nested|headless] [extra Hyprland args...]
set -euo pipefail

MODE="${1:-auto}"; shift || true
BIN="${HYPRLAND_BIN:-/src/build/Hyprland}"
CONF="${HYPRLAND_CONF:-$HOME/.config/hypr/hyprland.lua}"
RENDER_NODE="${RENDER_NODE:-$(ls /dev/dri/renderD* 2>/dev/null | head -1)}"

[[ -x "$BIN" ]] || { echo "No Hyprland binary at $BIN - build first (scripts/build.sh)"; exit 1; }
mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"

if [[ "$MODE" == auto ]]; then
    if [[ -n "${WAYLAND_DISPLAY:-}" || -n "${DISPLAY:-}" ]]; then MODE=nested; else MODE=headless; fi
fi

case "$MODE" in
  nested) ;;
  headless)
    [[ -n "$RENDER_NODE" ]] || { echo "headless mode needs a GPU render node: run with --device /dev/dri"; exit 1; }
    unset DISPLAY
    export WLR_BACKENDS=headless WLR_RENDERER=gles2 WLR_RENDER_DRM_DEVICE="$RENDER_NODE" WLR_LIBINPUT_NO_DEVICES=1
    printf 'output HEADLESS-1 mode 1920x1080\n' > /tmp/sway-parent.conf
    WAYLAND_DISPLAY= sway -c /tmp/sway-parent.conf >/tmp/sway-parent.log 2>&1 &
    for _ in $(seq 50); do [[ -S "$XDG_RUNTIME_DIR/wayland-1" ]] && break; sleep 0.1; done
    [[ -S "$XDG_RUNTIME_DIR/wayland-1" ]] || { echo "headless parent failed:"; cat /tmp/sway-parent.log; exit 1; }
    export WAYLAND_DISPLAY=wayland-1
    unset WLR_BACKENDS WLR_RENDERER WLR_RENDER_DRM_DEVICE WLR_LIBINPUT_NO_DEVICES
    ;;
  *) echo "unknown mode: $MODE (use nested|headless)"; exit 2 ;;
esac

echo "[run-hyprland] mode=$MODE bin=$BIN config=$CONF parent=${WAYLAND_DISPLAY:-$DISPLAY}"
exec "$BIN" --config "$CONF" "$@"
