#!/usr/bin/env bash
# `make ubuntu-test`: install jollof on a clean Ubuntu 26.04 container with scripts/install.sh
# --deps --yes (as on a real machine), start it headlessly, and check it. Afterwards
# `NAME=jollof-ubuntu SHOTS=out/shots/ubuntu make tour|shot|check|sh` work against it.
# Env: REINSTALL=0 reuses the last installed image; RES (headless resolution).
set -euo pipefail
cd "$(dirname "$0")/.."
BASE=jollof-ubuntu-base IMAGE=jollof-ubuntu NAME=${NAME:-jollof-ubuntu}
SHOTS=${SHOTS:-$PWD/out/shots/ubuntu}
mkdir -p out "$SHOTS"

docker build -q -f Dockerfile.ubuntu --build-arg UID="$(id -u)" --build-arg GID="$(id -g)" -t $BASE . >/dev/null

if [[ ${REINSTALL:-1} == 1 ]] || ! docker image inspect $IMAGE >/dev/null 2>&1; then
    echo "== scripts/install.sh --deps --yes on a fresh Ubuntu 26.04 (log: out/ubuntu-install.log)"
    docker rm -f jollof-ubuntu-install >/dev/null 2>&1 || true
    # the working tree as it is (tracked + new files), without the big source checkouts
    git ls-files -co --exclude-standard | grep -vE '^(hyprland-src|quickshell-src)/' \
        | tar -cf - -T - \
        | docker run -i --name jollof-ubuntu-install $BASE bash -c \
            'mkdir ~/jollof && tar -xf - -C ~/jollof && cd ~/jollof && scripts/install.sh --deps --yes' \
            > out/ubuntu-install.log 2>&1 || { tail -30 out/ubuntu-install.log; exit 1; }
    grep -E '^(\+ scripts|\+ sudo add-apt|! |extras:|mpv:|Done\.)' out/ubuntu-install.log || true
    docker commit jollof-ubuntu-install $IMAGE >/dev/null
    docker rm jollof-ubuntu-install >/dev/null
fi

echo "== starting the installed desktop headlessly ($NAME)"
docker rm -f "$NAME" >/dev/null 2>&1 || true
args=(-d --name "$NAME" -e JOLLOF_MODE="${RES:-1920x1080}"
      -e HYPRLAND_BIN=/usr/bin/Hyprland -e START_HYPRLAND=/usr/bin/start-hyprland
      -v "$PWD/scripts:/src/scripts:ro" -v "$SHOTS:/shots" --device /dev/dri)
for g in $(stat -c %g /dev/dri/renderD* /dev/dri/card* 2>/dev/null | sort -u); do args+=(--group-add "$g"); done
docker run "${args[@]}" $IMAGE bash /src/scripts/run-hyprland.sh headless >/dev/null
for _ in $(seq 90); do
    docker exec "$NAME" bash -c 'source /src/scripts/dev-env.sh; hyprctl layers 2>/dev/null | grep -q jollof-bar' >/dev/null 2>&1 && break
    [[ "$(docker inspect -f '{{.State.Running}}' "$NAME")" == true ]] || { docker logs --tail 30 "$NAME"; exit 1; }
    sleep 1
done
sleep 8   # first run: wallpapers are generated and the theme applied

docker exec "$NAME" bash -c '
    source /src/scripts/dev-env.sh; export PATH=$HOME/.local/bin:$PATH
    echo "== versions";  echo "$(hyprctl version | head -1 | cut -c1-40) | quickshell $(qs --version 2>&1 | grep -o "[0-9.]*" | head -1) | $(matugen --version)"
    echo "== commands"; for c in jollof Hyprland qs matugen satty yazi gitui bat fd nvim tmux zsh lazygit eza zoxide fzf zathura imv mpv qt6ct foot btop; do
        command -v $c >/dev/null && printf "%s " $c || printf "MISSING:%s " $c; done; echo
    echo "== fonts";    for f in "Material Symbols Rounded" "JetBrainsMono Nerd Font" "Inter"; do printf "%s: %s\n" "$f" "$(fc-list "$f" family | head -1)"; done
    echo "== session";  ls /usr/share/wayland-sessions/ 2>/dev/null | tr "\n" " "; echo
    echo "== theme";    ls ~/.local/state/jollof/ | tr "\n" " "; echo
    echo "== hyprland config errors"; hyprctl configerrors | grep -v "^$" || echo none
    echo "== quickshell warnings"; qslog || echo none'
