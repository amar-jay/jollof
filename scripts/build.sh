#!/usr/bin/env bash
# Repeatable Hyprland + Quickshell + Go tools build in Docker.
#   scripts/build.sh                           clone (if needed) + build everything
#   scripts/build.sh hyprland|quickshell|tools build only the named target(s)
#   --clean    wipe build dirs first
#   --package  stage install trees into ./out/<project>/root and tar them
# Env: HYPR_REF, QS_REF, HYPR_SRC, QS_SRC, TOOLS_SRC, BUILD_TYPE, IMAGE
set -euo pipefail
cd "$(dirname "$0")/.."

IMAGE="${IMAGE:-hyprland-dev}"
HYPR_SRC="${HYPR_SRC:-$PWD/hyprland-src}"
QS_SRC="${QS_SRC:-$PWD/quickshell-src}"
TOOLS_SRC="${TOOLS_SRC:-$PWD/tools}"
HYPR_REF="${HYPR_REF:-v0.57.2}"   # matches Arch's aquamarine/hyprutils versions
QS_REF="${QS_REF:-v0.3.2}"
BUILD_TYPE="${BUILD_TYPE:-Release}"

CLEAN=0; PACKAGE=0; TARGETS=()
for a in "$@"; do case "$a" in
    --clean) CLEAN=1;; --package) PACKAGE=1;;
    hyprland|quickshell|tools) TARGETS+=("$a");;
    *) echo "unknown arg $a"; exit 2;;
esac; done
[[ ${#TARGETS[@]} -gt 0 ]] || TARGETS=(hyprland quickshell tools)

docker image inspect "$IMAGE" >/dev/null 2>&1 || \
    docker build --build-arg UID="$(id -u)" --build-arg GID="$(id -g)" -t "$IMAGE" .

clone() { # dir url ref
    if [[ ! -d "$1/.git" ]]; then git clone --recursive --branch "$3" "$2" "$1"
    else git -C "$1" submodule update --init --recursive; fi
}
clone "$HYPR_SRC" https://github.com/hyprwm/Hyprland "$HYPR_REF"
clone "$QS_SRC"   https://github.com/quickshell-mirror/quickshell "$QS_REF"
mkdir -p out

docker run --rm \
    -v "$HYPR_SRC":/src/hyprland -v "$QS_SRC":/src/quickshell -v "$TOOLS_SRC":/src/tools \
    -v "$PWD/out":/out \
    -e BUILD_TYPE="$BUILD_TYPE" -e CLEAN="$CLEAN" -e PACKAGE="$PACKAGE" \
    "$IMAGE" bash -euc '
    build() { # name extra-cmake-args...
        local name=$1; shift; cd /src/$name
        # wipe if asked, or if the cache was configured from a different mount path
        if [[ $CLEAN == 1 ]] || { [[ -f build/CMakeCache.txt ]] && \
               ! grep -q "_SOURCE_DIR:STATIC=/src/$name\$" build/CMakeCache.txt; }; then
            rm -rf build
        fi
        cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
              -DCMAKE_INSTALL_PREFIX=/usr --no-warn-unused-cli "$@"
        cmake --build build -j"$(nproc)"
        if [[ $PACKAGE == 1 ]]; then
            rm -rf /out/$name/root && DESTDIR=/out/$name/root cmake --install build
            tar -C /out/$name/root -czf /out/$name-$(git describe --tags --always).tar.gz .
            echo "[$name] packaged into out/"
        fi
    }
    build_tools() {
        cd /src/tools
        [[ $CLEAN == 1 ]] && rm -rf bin
        go vet ./...
        go test ./...
        CGO_ENABLED=0 go build -trimpath -o bin/ ./cmd/...
        echo "[tools] $(go version | cut -d" " -f3): built $(ls bin | tr "\n" " ")"
        if [[ $PACKAGE == 1 ]]; then
            rm -rf /out/tools/root && install -Dm755 -t /out/tools/root/usr/bin bin/*
            tar -C /out/tools/root -czf /out/tools.tar.gz .
            echo "[tools] packaged into out/"
        fi
    }
    for t in '"${TARGETS[*]}"'; do
        case $t in
            hyprland)   build hyprland;   /src/hyprland/build/Hyprland --version | head -1 ;;
            quickshell) build quickshell -DDISTRIBUTOR="jollof docker build";
                        /src/quickshell/build/src/quickshell --version ;;
            tools)      build_tools ;;
        esac
    done'
