#!/usr/bin/env bash
# Fetch the pieces jollof needs that your distro doesn't package (on Ubuntu 26.04: yazi, satty,
# gitui, the adw-gtk3 theme, the Material Symbols and JetBrainsMono Nerd fonts). Only what is
# missing is downloaded, at pinned versions, into ~/.local (no root). Also adds `bat`/`fd`/`imv`
# shims where Debian/Ubuntu install them as batcat/fdfind/imv-wayland.
#   scripts/extras.sh [--dry-run]
set -euo pipefail

YAZI=v26.9.1            # MIT
SATTY=v0.23.1           # MPL-2.0
GITUI=v0.28.1           # MIT
ADW_GTK3=v6.5           # LGPL-2.1
NERD_FONTS=v3.5.1       # OFL-1.1 (JetBrainsMono Nerd Font)
MATERIAL_SYMBOLS=10ecc14790612ca8fd164e3f4ffe9c16fc50d5b7   # Apache-2.0, google/material-design-icons

DRY=0; [[ ${1:-} == --dry-run ]] && DRY=1
BIN="$HOME/.local/bin"; FONTS="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"; THEMES="${XDG_DATA_HOME:-$HOME/.local/share}/themes"
ARCH=$(uname -m)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

say()  { echo "+ $*"; }
have() { command -v "$1" >/dev/null 2>&1; }
font() { [[ -n $(fc-list "$1" family 2>/dev/null) ]]; }   # fc-list matches; no grep -q under pipefail
get()  { curl -fsSL --retry 3 -o "$2" "$1"; }
mkdir -p "$BIN"

if [[ $ARCH != x86_64 ]]; then
    echo "! extras: prebuilt downloads are x86_64-only; install yazi, satty, gitui and the fonts for $ARCH yourself"
    exit 0
fi

# --- tools ---------------------------------------------------------------------------
if ! have yazi; then
    say "yazi $YAZI -> $BIN"
    if [[ $DRY == 0 ]]; then
        get "https://github.com/sxyazi/yazi/releases/download/$YAZI/yazi-x86_64-unknown-linux-gnu.zip" "$tmp/yazi.zip"
        unzip -qo "$tmp/yazi.zip" -d "$tmp/yazi"
        install -m755 "$tmp"/yazi/*/yazi "$tmp"/yazi/*/ya "$BIN/"
    fi
fi
if ! have satty; then
    say "satty $SATTY -> $BIN"
    if [[ $DRY == 0 ]]; then
        get "https://github.com/gabm/Satty/releases/download/$SATTY/satty-x86_64-unknown-linux-gnu.tar.gz" "$tmp/satty.tgz"
        mkdir -p "$tmp/satty" && tar -xzf "$tmp/satty.tgz" -C "$tmp/satty"
        install -m755 "$(find "$tmp/satty" -type f -name satty -perm -u+x | head -1)" "$BIN/satty"
    fi
fi
if ! have gitui; then
    say "gitui $GITUI -> $BIN"
    if [[ $DRY == 0 ]]; then
        get "https://github.com/gitui-org/gitui/releases/download/$GITUI/gitui-linux-x86_64.tar.gz" "$tmp/gitui.tgz"
        tar -xzf "$tmp/gitui.tgz" -C "$tmp" && install -m755 "$tmp/gitui" "$BIN/gitui"
    fi
fi

# Debian/Ubuntu ship bat, fd and imv as batcat, fdfind and imv-wayland
for pair in bat:batcat fd:fdfind imv:imv-wayland; do
    name=${pair%%:*}; real=${pair##*:}
    if ! have "$name" && have "$real"; then
        say "shim $BIN/$name -> $(command -v "$real")"
        [[ $DRY == 1 ]] || ln -sf "$(command -v "$real")" "$BIN/$name"
    fi
done

# --- theme and fonts -------------------------------------------------------------------
if [[ ! -d /usr/share/themes/adw-gtk3 && ! -d $THEMES/adw-gtk3 ]]; then
    say "adw-gtk3 $ADW_GTK3 -> $THEMES"
    if [[ $DRY == 0 ]]; then
        get "https://github.com/lassekongo83/adw-gtk3/releases/download/$ADW_GTK3/adw-gtk3${ADW_GTK3}.tar.xz" "$tmp/adw.tar.xz"
        mkdir -p "$THEMES" && tar -xJf "$tmp/adw.tar.xz" -C "$THEMES"
    fi
fi
fonts_changed=0
if ! font "Material Symbols Rounded"; then
    say "Material Symbols Rounded -> $FONTS"
    if [[ $DRY == 0 ]]; then
        mkdir -p "$FONTS"
        get "https://raw.githubusercontent.com/google/material-design-icons/$MATERIAL_SYMBOLS/variablefont/MaterialSymbolsRounded%5BFILL,GRAD,opsz,wght%5D.ttf" \
            "$FONTS/MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf"
        fonts_changed=1
    fi
fi
if ! font "JetBrainsMono Nerd Font"; then
    say "JetBrainsMono Nerd Font $NERD_FONTS -> $FONTS"
    if [[ $DRY == 0 ]]; then
        get "https://github.com/ryanoasis/nerd-fonts/releases/download/$NERD_FONTS/JetBrainsMono.tar.xz" "$tmp/jbm.tar.xz"
        mkdir -p "$FONTS/JetBrainsMonoNerd" && tar -xJf "$tmp/jbm.tar.xz" -C "$FONTS/JetBrainsMonoNerd"
        fonts_changed=1
    fi
fi
[[ $fonts_changed == 1 ]] && fc-cache -f "$FONTS" >/dev/null
echo "extras: done"
