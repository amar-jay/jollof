#!/usr/bin/env bash
# Run the dev container from the host with the right mounts and device passthrough.
#   scripts/run.sh                 interactive shell in the container
#   scripts/run.sh headless        Hyprland + Quickshell nested in a headless labwc
#   scripts/run.sh nested          Hyprland + Quickshell as a window on your host session
#   scripts/run.sh -- <cmd...>     run an arbitrary command
# Env: IMAGE, HYPR_SRC, QS_SRC, TOOLS_SRC, NAME, GPU=nvidia (add --gpus all for the NVIDIA toolkit)
set -euo pipefail
cd "$(dirname "$0")/.."

IMAGE="${IMAGE:-hyprland-dev}"
HYPR_SRC="${HYPR_SRC:-$PWD/hyprland-src}"
QS_SRC="${QS_SRC:-$PWD/quickshell-src}"
NAME="${NAME:-hyprland-dev}"

args=(--rm --name "$NAME" -v "$HYPR_SRC":/src/hyprland -v "$QS_SRC":/src/quickshell
      -v "${TOOLS_SRC:-$PWD/tools}":/src/tools)

# GPU: pass every DRM node and join the groups that own the render nodes.
if [[ -d /dev/dri ]]; then
    args+=(--device /dev/dri)
    for g in $(stat -c %g /dev/dri/renderD* 2>/dev/null | sort -u); do args+=(--group-add "$g"); done
fi
# NVIDIA's GBM backend is injected at a Debian-style path the Arch image doesn't search.
[[ "${GPU:-}" == nvidia ]] && args+=(--gpus all -e NVIDIA_DRIVER_CAPABILITIES=all
                                    -e GBM_BACKENDS_PATH=/usr/lib/x86_64-linux-gnu/gbm:/usr/lib/gbm)

cmd=(bash)
case "${1:-}" in
  headless) cmd=(run-hyprland headless) ;;
  nested)
    [[ -n "${WAYLAND_DISPLAY:-}" ]] || { echo "nested needs a host Wayland session (WAYLAND_DISPLAY unset)"; exit 1; }
    host_sock="${XDG_RUNTIME_DIR}/${WAYLAND_DISPLAY}"
    # outside XDG_RUNTIME_DIR, or Docker creates that dir root-owned; absolute paths are valid
    args+=(-v "$host_sock":/tmp/wayland-host -e WAYLAND_DISPLAY=/tmp/wayland-host)
    cmd=(run-hyprland nested) ;;
  --) shift; cmd=("$@") ;;
  "") ;;
  *) echo "usage: $0 [headless|nested|-- cmd...]"; exit 2 ;;
esac

[[ -t 0 ]] && args+=(-it)
exec docker run "${args[@]}" "$IMAGE" "${cmd[@]}"
