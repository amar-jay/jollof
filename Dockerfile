# Hyprland + Quickshell development container (Arch Linux base).
# Sources are NOT baked in: mount them at /src/hyprland, /src/quickshell and /src/tools.
FROM archlinux:latest

ARG USERNAME=dev
ARG UID=1000
ARG GID=1000

# Toolchain + Hyprland makedeps. Hyprland runtime deps are read from the repo's own
# hyprland package so they match the libs Arch ships (aquamarine, hyprutils, ...).
RUN pacman -Syu --noconfirm --needed \
        base-devel git cmake ninja meson pkgconf gdb sudo \
        hyprwayland-scanner hyprland-protocols glaze \
    && deps=$(pacman -Si hyprland | sed -n 's/^Depends On *: //p' \
              | tr -s ' ' '\n' | grep -v '\.so' | sed 's/[<>=].*//' | sort -u) \
    && pacman -S --noconfirm --needed $deps \
    && pacman -Scc --noconfirm

# Quickshell build deps (per Quickshell BUILD.md). On Arch, QtQuick Controls 2,
# QtQuick Shapes and the core QML modules all ship inside qt6-declarative.
RUN pacman -S --noconfirm --needed \
        qt6-base qt6-declarative qt6-svg qt6-wayland qt6-shadertools \
        spirv-tools cli11 cpptrace jemalloc libpipewire pam polkit glib2 \
        libxcb libdrm mesa vulkan-headers wayland wayland-protocols \
    && pacman -Scc --noconfirm

# Go toolchain for custom utilities that talk to Hyprland's IPC sockets / hyprctl.
RUN pacman -S --noconfirm --needed go && pacman -Scc --noconfirm

# Runtime/test helpers: terminal, Xwayland, software GL, labwc as a headless parent, the
# shell's fonts (Inter, Material Symbols), and a session bus + PipeWire + notify-send/mpv
# so the notification, tray, volume and media widgets can be exercised headlessly.
# labwc is used because aquamarine 0.16 binds xdg_wm_base v6; sway/weston/cage only
# offer v5 and the nested connection dies with a protocol error.
# wlroots compositors may ship file capabilities (cap_sys_nice) that Docker's bounding
# set blocks (exec fails with EPERM), so strip them.
RUN pacman -S --noconfirm --needed \
        foot seatd xorg-xwayland wayland-utils labwc vulkan-swrast ttf-dejavu \
        grim adwaita-cursors \
        inter-font ttf-material-symbols-variable adwaita-icon-theme noto-fonts-emoji \
        dbus pipewire wireplumber pipewire-pulse libpulse libnotify mpv mpv-mpris \
    && { setcap -r "$(readlink -f /usr/bin/labwc)" 2>/dev/null || true; } \
    && pacman -Scc --noconfirm

# Desktop toolkit the shell drives: theming (matugen), clipboard (cliphist), capture
# (grim/slurp/satty/wf-recorder), calculator (qalc), night light, colour picker, input
# synthesis for headless tests (wtype), plus icon/GTK themes and a Nerd Font for foot.
# btop ships cap_perfmon, which Docker's bounding set blocks like labwc's caps above.
RUN pacman -S --noconfirm --needed \
        matugen cliphist wl-clipboard slurp satty wf-recorder libqalculate \
        brightnessctl playerctl hyprsunset hyprpicker wtype xdg-utils \
        papirus-icon-theme adw-gtk-theme ttf-jetbrains-mono-nerd btop fastfetch \
    && { setcap -r "$(readlink -f /usr/bin/btop)" 2>/dev/null || true; } \
    && pacman -Scc --noconfirm

# Terminal workflow: Neovim (amar-jay's LazyVim config) and tmux, plus what LazyVim's pickers,
# Mason and treesitter expect: ripgrep, fd, fzf, lazygit/gitui, node/npm, the tree-sitter CLI.
RUN pacman -S --noconfirm --needed \
        neovim tmux ripgrep fd fzf lazygit gitui nodejs npm tree-sitter-cli unzip wget \
    && pacman -Scc --noconfirm

# Shell and desktop apps: zsh (amar-jay's oh-my-zsh + powerlevel10k config), yazi and its preview
# helpers, zathura, imv, Qt theming (qt5ct/qt6ct) and modern CLI tools (zoxide, eza, bat).
RUN pacman -S --noconfirm --needed \
        zsh yazi poppler ffmpegthumbnailer 7zip jq imagemagick resvg \
        zathura zathura-pdf-mupdf imv qt6ct qt5ct zoxide eza bat \
    && pacman -Scc --noconfirm

# Dev user whose UID/GID match the host so files in the mounted sources stay yours.
RUN groupadd -g ${GID} ${USERNAME} 2>/dev/null || true \
    && useradd -m -u ${UID} -g ${GID} -G video,input,seat -s /bin/zsh ${USERNAME} \
    && echo "${USERNAME} ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/${USERNAME} \
    && echo "${USERNAME}:${USERNAME}" | chpasswd   # test-only password so the lock screen's PAM login works

# All dotfiles (hypr, quickshell, jollof, foot, gtk, btop, nvim, tmux) land in ~/.config.
COPY config/                  /home/${USERNAME}/.config/
COPY scripts/run-hyprland.sh  /usr/local/bin/run-hyprland
COPY scripts/mpv-scripts.sh   /usr/local/bin/jollof-mpv-scripts
# Plugin dirs exist up front so `make up/view` can mount persistent volumes over them;
# `qs` is the short name installs provide, pointed at the mounted dev build.
RUN mkdir -p /home/${USERNAME}/.local/share/nvim /home/${USERNAME}/.local/state \
             /home/${USERNAME}/.config/tmux/plugins \
    && jollof-mpv-scripts /home/${USERNAME}/.config/mpv \
    && chown -R ${UID}:${GID} /home/${USERNAME}/.config /home/${USERNAME}/.local \
    && chmod +x /usr/local/bin/run-hyprland \
    && ln -sf /src/quickshell/build/src/quickshell /usr/local/bin/qs

# GOTOOLCHAIN=local: never auto-download another Go; build caches live in the mounted
# tools dir so incremental builds survive container restarts.
ENV XDG_RUNTIME_DIR=/tmp/xdg-runtime \
    GOTOOLCHAIN=local \
    GOCACHE=/src/tools/.cache/go-build \
    GOMODCACHE=/src/tools/.cache/go-mod \
    PATH=/src/tools/bin:/src/hyprland/build:/src/hyprland/build/hyprctl:/src/quickshell/build/src:$PATH
USER ${USERNAME}
WORKDIR /src
VOLUME ["/src/hyprland", "/src/quickshell", "/src/tools"]
CMD ["bash"]
