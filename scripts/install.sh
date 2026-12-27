#!/usr/bin/env bash
# Install the jollof desktop configs (and optionally its dependencies) on this machine.
#
#   scripts/install.sh            copy configs into ~/.config (existing ones are backed up)
#   scripts/install.sh --link     symlink instead, so `git pull` updates the live config
#   scripts/install.sh --deps     also install packages with pacman (Arch-based systems)
#   scripts/install.sh --dry-run  show what would happen
#
# Hyprland 0.57+ and Quickshell 0.3+ are required. On non-Arch systems install them (and the
# tools listed below) yourself, or build them with scripts/build.sh.
set -euo pipefail
cd "$(dirname "$0")/.."

LINK=0; DEPS=0; DRY=0
for a in "$@"; do case "$a" in
    --link) LINK=1;; --deps) DEPS=1;; --dry-run) DRY=1;;
    -h|--help) sed -n '2,12p' "$0"; exit 0;;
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

if [[ $DEPS == 1 ]]; then
    command -v pacman >/dev/null || { echo "--deps needs pacman (Arch-based systems)"; exit 1; }
    run sudo pacman -S --needed "${PACKAGES[@]}"
fi

# --- configs -----------------------------------------------------------------------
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
