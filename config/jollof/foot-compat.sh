#!/bin/sh
# foot 1.26+ names its two colour themes [colors-dark]/[colors-light] (initial-color-theme=dark);
# older foot (Ubuntu 26.04 ships 1.25) only knows [colors]/[colors2] (initial-color-theme=1).
# jollof writes the new names; if the installed foot rejects them, rewrite colors.ini in place.
# Run by the installer and after every theme change (matugen post_hook).
dir="${XDG_CONFIG_HOME:-$HOME/.config}/foot"
command -v foot >/dev/null 2>&1 && [ -f "$dir/colors.ini" ] && [ -f "$dir/foot.ini" ] || exit 0
foot --check-config -c "$dir/foot.ini" >/dev/null 2>&1 && exit 0   # this foot is happy as is
tmp=$(mktemp) || exit 0
sed -e 's/^\[colors-dark\]/[colors]/' -e 's/^\[colors-light\]/[colors2]/' \
    -e 's/^initial-color-theme=dark/initial-color-theme=1/' -e 's/^initial-color-theme=light/initial-color-theme=2/' \
    "$dir/colors.ini" > "$tmp" && mv "$tmp" "$dir/colors.ini"
