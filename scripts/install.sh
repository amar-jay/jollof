#!/usr/bin/env bash
# Install the jollof desktop configs (and optionally its dependencies) on this machine.
#
#   scripts/install.sh            copy configs into ~/.config (existing ones are backed up)
#   scripts/install.sh --link     symlink instead, so `git pull` updates the live config
#   scripts/install.sh --deps     also install packages: pacman (Arch) or apt (Ubuntu 26.04+),
#                                 plus anything unpackaged (scripts/extras.sh)
#   scripts/install.sh --yes      don't ask before installing packages
#   scripts/install.sh --dry-run  show what would happen
#
# Hyprland 0.57+ and Quickshell 0.3+ are required. On Ubuntu, --deps adds the cppiber/hyprland
# and duxlabs/dux-repo PPAs when the archive's versions are too old. Elsewhere install them
# yourself, or build them with scripts/build.sh.
set -euo pipefail
cd "$(dirname "$0")/.."

LINK=0; DEPS=0; DRY=0; YES=0
for a in "$@"; do case "$a" in
    --link) LINK=1;; --deps) DEPS=1;; --dry-run) DRY=1;; --yes|-y) YES=1;;
    -h|--help) sed -n '2,15p' "$0"; exit 0;;
    *) echo "unknown option $a"; exit 2;;
esac; done

run() { echo "+ $*"; [[ $DRY == 1 ]] || "$@"; }
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN="$HOME/.local/bin"
STAMP=$(date +%Y%m%d-%H%M%S)

PACKAGES=(
    hyprland quickshell xdg-desktop-portal-hyprland hyprpolkitagent
    matugen cliphist wl-clipboard grim slurp satty wf-recorder libqalculate
    brightnessctl playerctl hyprsunset hyprpicker wtype xdg-utils libnotify
    pipewire wireplumber pipewire-pulse networkmanager bluez bluez-utils power-profiles-daemon
    foot btop fastfetch
    neovim tmux git ripgrep fd fzf lazygit gitui nodejs npm tree-sitter-cli unzip
    zsh yazi poppler ffmpegthumbnailer 7zip jq imagemagick resvg zoxide eza bat
    zathura zathura-pdf-mupdf imv mpv mpv-mpris qt6ct qt5ct
    inter-font ttf-material-symbols-variable ttf-jetbrains-mono-nerd noto-fonts-emoji
    papirus-icon-theme adw-gtk-theme adwaita-cursors
    go
)

# Ubuntu 26.04 names for the same set (bat/fd become batcat/fdfind; extras.sh adds shims).
# Ubuntu splits Qt's QML modules into packages that the Quickshell package doesn't pull in.
APT_PACKAGES=(
    hyprland quickshell matugen xdg-desktop-portal-hyprland hyprpolkitagent hyprpicker hyprsunset
    qml6-module-qtquick qml6-module-qtquick-layouts qml6-module-qtquick-effects qml6-module-qtquick-controls
    qml6-module-qtquick-templates qml6-module-qtquick-window qml6-module-qtquick-shapes
    qml6-module-qtqml-workerscript qml6-module-qtqml-models qt6-wayland qt6-svg-plugins qt6-image-formats-plugins
    cliphist wl-clipboard grim slurp wf-recorder qalc brightnessctl playerctl wtype xdg-utils
    libnotify-bin pipewire wireplumber pipewire-pulse network-manager bluez power-profiles-daemon
    foot btop fastfetch curl xz-utils file
    neovim tmux git ripgrep fd-find fzf lazygit nodejs npm tree-sitter-cli unzip
    zsh poppler-utils ffmpeg ffmpegthumbnailer 7zip jq imagemagick resvg zoxide eza bat
    zathura zathura-pdf-poppler imv mpv mpv-mpris qt6ct qt5ct libgtk-4-1 libadwaita-1-0
    fonts-inter fonts-noto-color-emoji papirus-icon-theme adwaita-icon-theme fontconfig
    golang-go
)

# apt candidate version of a package ("" if none)
apt_candidate() { apt-cache policy "$1" 2>/dev/null | sed -n 's/^ *Candidate: //p' | grep -v '(none)' || true; }
# add a PPA unless the archive already has $pkg >= $min
ensure_ppa() { # ppa pkg min
    local v; v=$(apt_candidate "$2")
    if [[ -n $v ]] && dpkg --compare-versions "$v" ge "$3"; then return; fi
    command -v add-apt-repository >/dev/null || run sudo apt-get install -y software-properties-common
    run sudo add-apt-repository -y "ppa:$1"
}

if [[ $DEPS == 1 ]]; then
    if command -v pacman >/dev/null; then
        run sudo pacman -S --needed $([[ $YES == 1 ]] && echo --noconfirm) "${PACKAGES[@]}"
    elif command -v apt-get >/dev/null; then
        ensure_ppa cppiber/hyprland hyprland 0.57
        ensure_ppa duxlabs/dux-repo quickshell 0.3
        run sudo apt-get update
        run sudo apt-get install $([[ $YES == 1 ]] && echo -y) "${APT_PACKAGES[@]}"
    else
        echo "! --deps knows pacman and apt; install the packages listed in this script yourself"
    fi
    run scripts/extras.sh
fi

# --- configs -----------------------------------------------------------------------
run mkdir -p "$CONFIG"   # fresh accounts may not have ~/.config yet
for src in config/*/; do
    name=$(basename "$src")
    dest="$CONFIG/$name"
    if [[ -e "$dest" || -L "$dest" ]]; then
        if [[ -L "$dest" && "$(readlink -f "$dest")" == "$(readlink -f "$src")" ]]; then
            echo "= $dest already linked"; continue
        fi
        run mv "$dest" "$dest.bak-$STAMP"
    fi
    if [[ $LINK == 1 ]]; then
        run ln -s "$(readlink -f "$src")" "$dest"
    else
        run cp -r "$src" "$dest"
    fi
done

# foot < 1.26 (Ubuntu 26.04) needs older colour-section names
run sh "$CONFIG/jollof/foot-compat.sh"

# --- mpv interface (uosc + thumbfast aren't packaged) ----------------------------------
run scripts/mpv-scripts.sh "$CONFIG/mpv" || echo "! couldn't fetch uosc/thumbfast (offline?); mpv falls back to its own OSC"

# --- jollof CLI ----------------------------------------------------------------------
run mkdir -p "$BIN"
if command -v go >/dev/null; then
    (cd tools && run env CGO_ENABLED=0 go build -trimpath -o "$BIN/" ./cmd/jollof)
elif [[ -x tools/bin/jollof ]]; then
    run install -m755 tools/bin/jollof "$BIN/jollof"   # static binary from scripts/build.sh tools
else
    echo "! jollof CLI not installed: install Go, or run scripts/build.sh tools first"
fi
case ":$PATH:" in *":$BIN:"*) ;; *) echo "! add $BIN to your PATH (the shell and keybinds call 'jollof')";; esac

# --- GTK theme (best effort) -------------------------------------------------------------
if command -v gsettings >/dev/null; then
    run gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark || true
    run gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark || true
    run gsettings set org.gnome.desktop.interface font-name "Inter 11" || true
    run gsettings set org.gnome.desktop.interface color-scheme prefer-dark || true
fi

if [[ "$(basename "${SHELL:-}")" != zsh ]] && command -v zsh >/dev/null; then
    echo "! your login shell is ${SHELL:-unknown}: \`chsh -s $(command -v zsh)\` to use the zsh config"
fi

cat <<MSG

Done. Log into Hyprland (start-hyprland from a TTY, or pick it in your display manager).
On first start the shell generates wallpapers in ~/Pictures/Wallpapers/jollof and themes
everything from one of them. SUPER+, opens Settings; SUPER+Space opens the launcher.
Personal Hyprland tweaks go in $CONFIG/hypr/user.lua (never overwritten).
MSG
