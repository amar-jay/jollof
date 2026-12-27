#!/usr/bin/env bash
# Dev-loop helper behind the Makefile. Keeps one session container ($NAME) running with the
# repo's configs mounted, and talks to it for screenshots, clips, logs and reloads.
#   dev.sh up [headless|nested]   start a session (headless: invisible; nested: a window here)
#   dev.sh down | sh | logs | sync | check | clean-caches
#   dev.sh shot [panel]           screenshot, optionally with a panel open
#   dev.sh tour                   every panel + a contact sheet
#   dev.sh clip                   record a short animation demo
#   dev.sh ipc <target> <fn...>   qs ipc call inside the session
# Env: IMAGE, NAME, RES (headless resolution), OPEN=0 (don't open results), SHOTS
set -euo pipefail
cd "$(dirname "$0")/.."

IMAGE=${IMAGE:-hyprland-dev}
NAME=${NAME:-jollof-dev}
RES=${RES:-1920x1080}
SHOTS=${SHOTS:-$PWD/out/shots}
OPEN=${OPEN:-1}

running() { [[ "$(docker inspect -f '{{.State.Running}}' "$NAME" 2>/dev/null)" == true ]]; }
need()    { running || { echo "no session running: 'make up' (headless) or 'make view' (window)" >&2; exit 1; }; }
sx()      { docker exec "$NAME" bash -c "source /src/scripts/dev-env.sh; $*"; }
show()    {   # print a result path and open it in the host's viewer
    echo "$1"
    [[ "$OPEN" == 1 ]] && command -v xdg-open >/dev/null && (setsid xdg-open "$1" >/dev/null 2>&1 &)
    return 0
}

# The host's Wayland socket. WAYLAND_DISPLAY can be stale (e.g. a terminal or tmux started
# inside a compositor that has since exited), so take the first socket that accepts a connection.
live_wayland() {
    local c
    for c in "${WAYLAND_DISPLAY:-}" wayland-0 wayland-1 wayland-2 wayland-3; do
        [[ -n "$c" ]] || continue
        [[ "$c" == /* ]] || c="$XDG_RUNTIME_DIR/$c"
        [[ -S "$c" ]] || continue
        if ! command -v python3 >/dev/null || python3 -c 'import socket,sys; socket.socket(socket.AF_UNIX).connect(sys.argv[1])' "$c" 2>/dev/null; then
            echo "$c"; return
        fi
    done
    return 1
}

wait_ready() {
    for _ in $(seq 90); do
        if ! running; then echo "session exited:"; docker logs --tail 30 "$NAME"; exit 1; fi
        sx 'hyprctl layers 2>/dev/null | grep -q jollof-bar' >/dev/null 2>&1 && { sleep 1.5; return; }
        sleep 1
    done
    echo "timed out waiting for the shell; see 'make logs'"; exit 1
}

up() {
    local mode=${1:-headless}
    docker image inspect "$IMAGE" >/dev/null 2>&1 || { echo "no image '$IMAGE': run 'make image'"; exit 1; }
    [[ -x quickshell-src/build/src/quickshell && -x hyprland-src/build/Hyprland ]] \
        || { echo "Hyprland/Quickshell not built yet: run 'make build'"; exit 1; }
    docker rm -f "$NAME" >/dev/null 2>&1 || true
    mkdir -p "$SHOTS"

    local args=(-d --name "$NAME"
        -v "$PWD/hyprland-src:/src/hyprland" -v "$PWD/quickshell-src:/src/quickshell" -v "$PWD/tools:/src/tools"
        # live: Quickshell hot-reloads on save; matugen templates apply on the next theme change
        -v "$PWD/config/quickshell:/home/dev/.config/quickshell"
        -v "$PWD/config/jollof/matugen:/home/dev/.config/jollof/matugen"
        # the other dotfiles are copied in at start and by `make sync` (dev-sync.sh), because the
        # session writes into them (colors.lua, lazy-lock.json, tmux plugins)
        -v "$PWD/config:/src/config:ro"
        # plugin downloads survive restarts: `make clean-caches` drops them
        -v jollof-nvim-data:/home/dev/.local/share/nvim -v jollof-tmux-plugins:/home/dev/.config/tmux/plugins
        -v "$PWD/scripts:/src/scripts:ro"
        -v "$SHOTS:/shots")
    if [[ -d /dev/dri ]]; then
        args+=(--device /dev/dri)
        for g in $(stat -c %g /dev/dri/renderD* /dev/dri/card* 2>/dev/null | sort -u); do args+=(--group-add "$g"); done
    fi
    case "$mode" in
        headless) args+=(-e JOLLOF_MODE="$RES") ;;
        nested)
            local sock
            sock=$(live_wayland) || { echo "nested needs a running Wayland desktop (no live socket in $XDG_RUNTIME_DIR)"; exit 1; }
            [[ "$sock" == "$XDG_RUNTIME_DIR/${WAYLAND_DISPLAY:-}" ]] || echo "note: \$WAYLAND_DISPLAY (${WAYLAND_DISPLAY:-unset}) isn't live; using $sock"
            # mounted outside XDG_RUNTIME_DIR: a bind mount inside it would make Docker create the
            # dir as root, and the session can't own it. WAYLAND_DISPLAY may be an absolute path.
            args+=(-v "$sock:/tmp/wayland-host" -e WAYLAND_DISPLAY=/tmp/wayland-host -e JOLLOF_SCALE="${SCALE:-1}")
            # Nested Hyprland renders on whatever GPU the host desktop uses. If that's NVIDIA's
            # proprietary driver, the container's Mesa can't drive it: borrow the host driver
            # through the NVIDIA container toolkit (its GBM backend lives in a Debian-style path).
            if docker info --format '{{json .Runtimes}}' 2>/dev/null | grep -q '"nvidia"'; then
                args+=(--gpus all -e NVIDIA_DRIVER_CAPABILITIES=all
                       -e GBM_BACKENDS_PATH=/usr/lib/x86_64-linux-gnu/gbm:/usr/lib/gbm)
            fi ;;
        *) echo "unknown mode $mode"; exit 2 ;;
    esac
    docker run "${args[@]}" "$IMAGE" bash -c \
        "bash /src/scripts/dev-sync.sh; exec /src/scripts/run-hyprland.sh $mode" >/dev/null
    echo "starting $mode session ($NAME)…"
    wait_ready
    echo "ready. Edit config/quickshell and it reloads live; 'make sync' after editing config/hypr."
}

shot() {
    need
    local p=${1:-} f="shot-$(date +%H%M%S)${1:+-$1}.png"
    [[ -n "$p" ]] && { sx "panel $p open"; sleep 1.2; }
    sx "grim /shots/$f"
    [[ -n "$p" ]] && sx "panel $p close"
    show "$SHOTS/$f"
}

clip() {   # ~12 s: launcher, workspace slide, fullscreen, control centre, overview, scratchpad
    need
    sx "rm -f /shots/clip.mp4; setsid wf-recorder -y -f /shots/clip.mp4 >/tmp/wf.log 2>&1 &"
    sx '
        sleep 0.8
        d() { hyprctl dispatch "$1" >/dev/null; }
        panel launcher open;      sleep 1.0; panel launcher close;      sleep 0.7
        d "hl.dsp.focus({workspace=\"2\"})"; sleep 0.9; d "hl.dsp.focus({workspace=\"1\"})"; sleep 0.9
        d "hl.dsp.window.fullscreen()";      sleep 0.9; d "hl.dsp.window.fullscreen()";      sleep 0.9
        panel controlcenter open; sleep 1.0; panel controlcenter close; sleep 0.7
        panel overview open;      sleep 1.2; panel overview close;      sleep 0.7
        d "hl.dsp.workspace.toggle_special(\"scratch\")"; sleep 0.9
        d "hl.dsp.workspace.toggle_special(\"scratch\")"; sleep 0.6'
    sx 'pkill -INT -x wf-recorder; sleep 1'
    show "$SHOTS/clip.mp4"
}

check() {
    need
    echo "== Hyprland config errors"; sx 'hyprctl configerrors' | grep -v '^$' || echo "none"
    echo "== Quickshell warnings";    sx 'qslog' || echo "none"
    echo "== Go vet + tests";         sx 'cd /src/tools && go vet ./... && go test ./... 2>&1 | tail -5'
}

cmd=${1:-}; shift || true
case "$cmd" in
    up)    up "${1:-headless}" ;;
    down)  docker rm -f "$NAME" >/dev/null 2>&1 && echo "stopped $NAME" || echo "nothing running" ;;
    sh)    need; docker exec -it "$NAME" bash -c 'source /src/scripts/dev-env.sh; exec bash -i' ;;
    logs)  need; sx "quickshell log 2>&1 | tail -n ${N:-60}"; echo "-- warnings only: make check" ;;
    sync)  need; sx 'sync_config && hyprctl reload >/dev/null && { tmux source-file ~/.config/tmux/tmux.conf 2>/dev/null || true; } && hyprctl configerrors' | grep -v '^$' \
               || echo "dotfiles copied in; Hyprland (and any tmux server) reloaded, no errors" ;;
    shot)  shot "${1:-}" ;;
    tour)  need; sx 'bash /src/scripts/dev-tour.sh'; show "$SHOTS/tour/sheet.png" ;;
    clip)  clip ;;
    check) check ;;
    ipc)   need; sx "qs ipc call $*" ;;
    clean-caches) docker volume rm jollof-nvim-data jollof-tmux-plugins 2>/dev/null; echo "plugin caches removed" ;;
    *)     sed -n '2,11p' "$0"; exit 2 ;;
esac
