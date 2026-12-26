#!/usr/bin/env bash
# Repeatable Hyprland build in Docker.
#   scripts/build.sh            clone (if needed) + configure + compile
#   scripts/build.sh --clean    wipe the build dir first
#   scripts/build.sh --package  also stage an install tree into ./out (DESTDIR)
# Env: HYPR_REF (git tag/branch, default matches Arch's libs), SRC_DIR, BUILD_TYPE, IMAGE
set -euo pipefail
cd "$(dirname "$0")/.."

IMAGE="${IMAGE:-hyprland-dev}"
SRC_DIR="${SRC_DIR:-$PWD/hyprland-src}"
HYPR_REF="${HYPR_REF:-v0.57.2}"
BUILD_TYPE="${BUILD_TYPE:-Release}"
CLEAN=0; PACKAGE=0
for a in "$@"; do case "$a" in --clean) CLEAN=1;; --package) PACKAGE=1;; *) echo "unknown arg $a"; exit 2;; esac; done

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
    docker build --build-arg UID="$(id -u)" --build-arg GID="$(id -g)" -t "$IMAGE" .
fi

if [[ ! -d "$SRC_DIR/.git" ]]; then
    git clone --recursive --branch "$HYPR_REF" https://github.com/hyprwm/Hyprland "$SRC_DIR"
else
    git -C "$SRC_DIR" submodule update --init --recursive
fi

docker run --rm -v "$SRC_DIR":/src -v "$PWD/out":/out \
    -e BUILD_TYPE="$BUILD_TYPE" -e CLEAN="$CLEAN" -e PACKAGE="$PACKAGE" \
    "$IMAGE" bash -euc '
        [[ $CLEAN == 1 ]] && rm -rf build
        cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE="$BUILD_TYPE" -DCMAKE_INSTALL_PREFIX=/usr --no-warn-unused-cli
        cmake --build build -j"$(nproc)"
        ./build/Hyprland --version
        if [[ $PACKAGE == 1 ]]; then
            rm -rf /out/root && DESTDIR=/out/root cmake --install build
            tar -C /out/root -czf /out/hyprland-$(git describe --tags --always).tar.gz .
            echo "Packaged into out/"
        fi'
