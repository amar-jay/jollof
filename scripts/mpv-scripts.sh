#!/usr/bin/env bash
# Install mpv's uosc interface and thumbfast (seek-bar previews) at pinned versions; neither is
# packaged in the Arch repos. Usage: scripts/mpv-scripts.sh [mpv config dir]
set -euo pipefail
dest=${1:-${XDG_CONFIG_HOME:-$HOME/.config}/mpv}
UOSC=5.13.0                                          # LGPL-2.1, github.com/tomasklaen/uosc
THUMBFAST=330d25ff55c749046051370a2afe5cd045e8f9fe   # MPL-2.0, github.com/po5/thumbfast

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
curl -fsSL -o "$tmp/uosc.zip" "https://github.com/tomasklaen/uosc/releases/download/$UOSC/uosc.zip"
unzip -qo "$tmp/uosc.zip" -d "$tmp/uosc"
mkdir -p "$dest/scripts" "$dest/fonts"
rm -rf "$dest/scripts/uosc"
cp -r "$tmp/uosc/scripts/uosc" "$dest/scripts/"
cp -r "$tmp/uosc/fonts/." "$dest/fonts/"
curl -fsSL -o "$dest/scripts/thumbfast.lua" "https://raw.githubusercontent.com/po5/thumbfast/$THUMBFAST/thumbfast.lua"
echo "mpv: uosc $UOSC and thumbfast ${THUMBFAST:0:7} installed in $dest"
