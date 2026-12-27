#!/usr/bin/env bash
# Runs inside the dev session (via `make tour`): fills the desktop with some content, captures
# every shell surface into /shots/tour/NN-name.png and tiles them into /shots/tour/sheet.png.
set -uo pipefail
source /src/scripts/dev-env.sh
out=/shots/tour
rm -rf "$out"; mkdir -p "$out"
cd "$out"

# Content: two terminals, a playing track and a couple of notifications (only once per session).
if [[ "$(hyprctl clients | grep -c '^Window')" == 0 ]]; then
    hyprctl dispatch 'hl.dsp.exec_cmd("foot --hold fastfetch")' >/dev/null; sleep 1
    hyprctl dispatch 'hl.dsp.exec_cmd("foot btop")' >/dev/null
    setsid mpv --no-video --loop --force-media-title="Northern Lights" \
        /usr/share/sounds/freedesktop/stereo/complete.oga >/dev/null 2>&1 &
    setsid notify-send -a Firefox -i firefox "Download complete" "jollof-wallpapers.zip (24 MB)" &
    setsid notify-send -a foot "Build finished" "hyprland: 0 errors, 2 warnings" &
    sleep 3
fi

n=0
snap() { n=$((n + 1)); grim "$(printf '%02d' $n)-$1.png"; echo "  $(printf '%02d' $n)-$1"; }
scene() {   # scene NAME [settle]: open the panel, capture, close it
    panel "$1" open; sleep "${2:-1}"; snap "$1"; panel "$1" close; sleep 0.7
}

snap desktop
scene launcher
qs ipc call launcher open ":" >/dev/null; sleep 0.4; wtype heart; sleep 0.8; snap emoji
qs ipc call launcher close >/dev/null; sleep 0.7
scene controlcenter
scene calendar
scene overview 1.3
scene powermenu
qs ipc call settingsapp open appearance >/dev/null; sleep 1.5; snap settings
qs ipc call settingsapp toggle >/dev/null; sleep 0.7
scene lock 1.5

ffmpeg -y -loglevel error -pattern_type glob -i '[0-9]*.png' \
    -vf "scale=640:-1,tile=3x3:padding=12:margin=12:color=0x121014" -frames:v 1 sheet.png
[[ "$(qs ipc call lock isLocked 2>/dev/null)" == false ]] || echo "warning: session is still locked"
