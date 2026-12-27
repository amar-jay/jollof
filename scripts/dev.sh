#!/usr/bin/env bash
# Dev-loop helper behind the Makefile. Keeps one session container ($NAME) running with the
# repo's configs mounted, and talks to it for screenshots, clips, logs and reloads.
#   dev.sh up [headless|nested]   start a session (headless: invisible; nested: a window here)
#   dev.sh down | sh | logs | sync | check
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

wait_ready() {
    for _ in $(seq 90); do
        if ! running; then echo "session exited:"; docker logs --tail 30 "$NAME"; exit 1; fi
        sx 'hyprctl layers 2>/dev/null | grep -q jollof-bar' 2>/dev/null && { sleep 1.5; return; }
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
        # copied in at start and by `make sync` (Hyprland writes colors.lua, so not mounted rw)
        -v "$PWD/config/hypr:/src/config/hypr:ro"
        -v "$PWD/scripts:/src/scripts:ro"
        -v "$SHOTS:/shots")
    if [[ -d /dev/dri ]]; then
        args+=(--device /dev/dri)
        for g in $(stat -c %g /dev/dri/renderD* 2>/dev/null | sort -u); do args+=(--group-add "$g"); done
    fi
    case "$mode" in
        headless) args+=(-e JOLLOF_MODE="$RES") ;;
        nested)
            [[ -n "${WAYLAND_DISPLAY:-}" ]] || { echo "nested needs a Wayland desktop (WAYLAND_DISPLAY unset)"; exit 1; }
            args+=(-v "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY:/tmp/xdg-runtime/wayland-host" -e WAYLAND_DISPLAY=wayland-host) ;;
        *) echo "unknown mode $mode"; exit 2 ;;
    esac
    docker run "${args[@]}" "$IMAGE" bash -c \
        "cd /src/config/hypr && find . -type f ! -name colors.lua -exec cp --parents {} ~/.config/hypr/ \\; ; exec run-hyprland $mode" >/dev/null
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
    sync)  need; sx 'sync_hypr && hyprctl reload >/dev/null && hyprctl configerrors' | grep -v '^$' || echo "Hyprland config reloaded, no errors" ;;
    shot)  shot "${1:-}" ;;
    tour)  need; sx 'bash /src/scripts/dev-tour.sh'; show "$SHOTS/tour/sheet.png" ;;
    clip)  clip ;;
    check) check ;;
    ipc)   need; sx "qs ipc call $*" ;;
    *)     sed -n '2,11p' "$0"; exit 2 ;;
esac
