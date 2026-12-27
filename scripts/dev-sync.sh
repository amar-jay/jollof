#!/usr/bin/env bash
# Runs inside the dev session: copies the repo's dotfiles (mounted read-only at /src/config)
# into ~/.config. Quickshell and the matugen templates are mounted live instead. Files the
# theme pipeline generates are only seeded when missing, so the current colours survive.
set -euo pipefail
cd /src/config
generated=(-name colors.lua -o -name colors.ini -o -name colors.css -o -name jollof.conf -o -path '*/themes/jollof.theme')
for d in hypr nvim tmux foot btop fastfetch gtk-3.0 gtk-4.0; do
    [[ -d $d ]] || continue
    find "$d" -type f ! \( "${generated[@]}" \) ! -path 'tmux/plugins/*' ! -name lazy-lock.json \
        -exec cp --parents {} "$HOME/.config/" \;
    find "$d" -type f \( "${generated[@]}" \) -exec cp -n --parents {} "$HOME/.config/" \;
done
