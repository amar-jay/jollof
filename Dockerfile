# Hyprland development container (Arch Linux base).
# Source is NOT baked in: mount your Hyprland checkout at /src.
FROM archlinux:latest

ARG USERNAME=dev
ARG UID=1000
ARG GID=1000

# Runtime deps are taken from the repo's own hyprland package metadata so they
# always match the library versions Arch ships (aquamarine, hyprutils, ...).
RUN pacman -Syu --noconfirm --needed \
        base-devel git cmake ninja meson pkgconf gdb sudo \
        hyprwayland-scanner hyprland-protocols glaze \
    && deps=$(pacman -Si hyprland | sed -n 's/^Depends On *: //p' \
              | tr -s ' ' '\n' | grep -v '\.so' | sed 's/[<>=].*//' | sort -u) \
    && pacman -S --noconfirm --needed $deps \
        mesa vulkan-swrast foot seatd xorg-xwayland wayland-utils sway \
        ttf-dejavu \
    && pacman -Scc --noconfirm

# Dev user whose UID/GID match the host so files in the /src volume stay yours.
RUN groupadd -g ${GID} ${USERNAME} 2>/dev/null || true \
    && useradd -m -u ${UID} -g ${GID} -G video,input,seat -s /bin/bash ${USERNAME} \
    && echo "${USERNAME} ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/${USERNAME}

COPY config/hyprland.lua       /home/${USERNAME}/.config/hypr/hyprland.lua
COPY scripts/run-hyprland.sh   /usr/local/bin/run-hyprland
RUN chown -R ${UID}:${GID} /home/${USERNAME}/.config && chmod +x /usr/local/bin/run-hyprland

ENV XDG_RUNTIME_DIR=/tmp/xdg-runtime
USER ${USERNAME}
WORKDIR /src
VOLUME ["/src"]
CMD ["bash"]
