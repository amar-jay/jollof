# jollof

A complete Material You desktop for **Hyprland 0.57**, built on **Quickshell 0.3**, plus the Docker
environment that builds and tests all of it headlessly.

Pick a wallpaper and everything re-themes from it: the shell, Hyprland's borders, the terminal,
GTK apps and btop. On first start, jollof generates its own procedural wallpapers.

| | |
|---|---|
| **Shell** | floating bar · magnifying dock · launcher / command palette · control centre · notification centre · calendar + weather · workspace overview with live previews · lock screen · power menu · OSDs · Settings app |
| **Theming** | matugen palettes from the wallpaper (or a fixed accent), 9 scheme styles, light/dark, palette cross-fade, wallpaper parallax |
| **Tools** | `jollof` Go CLI (system stats, wallpaper generator, theming, screenshots) · screen recorder · clipboard history · emoji picker · calculator · colour picker · night light · keep-awake · idle lock/DPMS/suspend |
| **Compositor** | rotating gradient borders · soft themed shadows · Dual-Kawase blur (windows, popups, shell layers) with noise and vibrancy · spring window, fullscreen and workspace transitions · per-layer slide animations · inactive dimming · interactive trackpad gestures |
| **Apps** | zsh (oh-my-zsh + powerlevel10k), Neovim (LazyVim) and tmux from amar-jay/.dotfiles · yazi · zathura · imv · mpv with uosc · lazygit · zoxide, eza, bat, fzf |
| **Configs** | Hyprland (Lua, modular, 91 described binds), foot, GTK 3/4, Qt (qt5ct/qt6ct), btop, fastfetch, matugen templates for every app above (+ Vesktop, Pywalfox) |

## Contents

```
config/                       dotfiles, installed to ~/.config
  hypr/hyprland.lua           entry point; requires jollof/*.lua, then your own user.lua
  hypr/jollof/                look, input, rules, binds, autostart, colors (generated)
  quickshell/                 the shell (see "Shell architecture")
  jollof/matugen/             matugen config + templates for every themed app
  nvim/ tmux/ zsh/            amar-jay's LazyVim, tmux and zsh configs (+ jollof theming)
  yazi/ zathura/ imv/ mpv/    terminal file manager, PDF/image/video viewers
  qt5ct/ qt6ct/ lazygit/      Qt palette and lazygit, themed from the wallpaper
  foot/ gtk-3.0/ gtk-4.0/ btop/ fastfetch/
tools/                        Go module: hypr/ IPC client, cmd/jollof CLI, cmd/hyprinfo example
scripts/build.sh              build Hyprland, Quickshell and the Go tools in Docker
scripts/run.sh                run the container (headless / nested / shell) with GPU passthrough
scripts/run-hyprland.sh       in-container session launcher (installed as run-hyprland)
scripts/install.sh            install configs + jollof CLI on a real machine
scripts/dev*.sh, Makefile     dev loop: live session, screenshots, tour, clip, checks
Dockerfile                    Arch image with every build and runtime dependency
```

## Quick start (container)

```sh
docker build --build-arg UID=$(id -u) --build-arg GID=$(id -g) -t hyprland-dev .
scripts/build.sh               # clones + builds Hyprland, Quickshell and tools/ (~7 min cold)
scripts/run.sh headless        # full desktop with no display (drive it with qs ipc / hyprctl)
scripts/run.sh nested          # the desktop as a window on your Wayland session
```

## Install on a real machine

```sh
scripts/install.sh --deps      # packages + configs + jollof CLI (backs up old configs)
scripts/install.sh --link      # symlink configs instead, so `git pull` updates the live desktop
```

`--deps` works on **Arch** (pacman) and **Ubuntu 26.04+** (apt). On Ubuntu, Hyprland 0.57,
Quickshell 0.3 and matugen come from the `cppiber/hyprland` and `duxlabs/dux-repo` PPAs, which are
added only if the archive's versions are too old. Everything either distro doesn't package (on
Ubuntu: yazi, satty, gitui, adw-gtk3, the Material Symbols and JetBrainsMono Nerd fonts) is
fetched at pinned versions into `~/.local` by `scripts/extras.sh`, which also adds `bat`/`fd`
shims for Ubuntu's `batcat`/`fdfind`. `--yes` skips the package manager's prompt.

Then log out and pick **Hyprland** on the login screen (GDM, SDDM, ...); your previous desktop
stays installed. `chsh -s /usr/bin/zsh` makes zsh your login shell. Personal tweaks go in
`~/.config/hypr/user.lua`, which is loaded last and never overwritten.

**NVIDIA:** driver 555+ with `nvidia_drm` modeset (the default since 560) is all Hyprland needs;
if `nvidia-vaapi-driver` is installed, hardware video decoding is switched on automatically.

**Testing the Ubuntu path:** `make ubuntu-test` runs the installer on a clean Ubuntu 26.04
container, starts the result headlessly and checks it; `NAME=jollof-ubuntu SHOTS=out/shots/ubuntu
make tour` then screenshots it.

## Using it

### Keybinds (highlights)

All binds have descriptions. **Settings → Keybinds** lists every one, read live from `hyprctl binds`.

| Keys | Action | Keys | Action |
|---|---|---|---|
| `Super Space` | Launcher | `Super Tab` | Workspace overview |
| `Super V` | Clipboard history | `Super .` | Emoji picker |
| `Super N` | Control centre | `Super C` | Calendar |
| `Super ,` | Settings | `Super Esc` | Power menu |
| `Super Shift Return` | Terminal in tmux (session `main`) | `Super Alt Return` | Neovim |
| `Super Alt E` | Yazi (terminal file manager) | | |
| `Super L` | Lock | `Super Return` | Terminal |
| `Print` / `Shift Print` / `Ctrl Print` | Screenshot region / screen / window | `Super Shift S` | Region screenshot → annotate (satty) |
| `Super Shift R` | Record screen (again to stop) | `Super Alt R` | Record a region |
| `Super Shift W` | Random wallpaper | `Super Shift T` | Toggle dark / light |
| `Super Shift C` | Colour picker | `Super Shift N` / `I` | Do not disturb / keep-awake |
| `Super 1-0`, `Super Shift 1-0` | Workspace, move window | `Super S` / `Super Alt S` | Scratchpad / send to it |
| `Super h j k` + arrows | Focus | `Super Shift hjkl` | Move window |
| `Super Ctrl arrows` | Resize | `Super F` / `Shift F` | Fullscreen / float |

Media, volume, brightness and the lid switch also work on the lock screen.

### Trackpad gestures

These follow your fingers and snap back if you let go early.

| Gesture | Action | Gesture | Action |
|---|---|---|---|
| 3 fingers left / right | Switch workspace (past the last one: a new one) | 3 fingers down | Pull down the scratchpad |
| 3 fingers up | Workspace overview | 4-finger pinch | Fullscreen / back |
| `Super` + 3-finger swipe | Drag the window | `Super` + 3-finger pinch | Float / tile |

### Compositor effects

All in `config/hypr/jollof/look.lua` and `rules.lua`; colours come from the wallpaper.

* **Borders:** primary → tertiary gradient on the focused window, slowly rotating (`borderangle`);
  14 px squircle corners (`rounding_power`).
* **Shadows:** soft and offset downwards, lighter on unfocused windows.
* **Blur:** Dual-Kawase behind translucent windows, popups, input methods and every `jollof-*`
  shell layer, with grain (`noise`) and a saturation boost (`vibrancy`). Shell panels tint it
  with the theme's surface colour. **Settings → Appearance → Blur style** switches live between
  Off, Standard, Frost, Acrylic, Prism, Aurora and Haze (with previews). **Blur strength** sets the
  Kawase radius and passes (lighter keeps soft shapes behind the glass, so Frost reads as frosted)
  and **Panel transparency** sets how much of it shows through the bar, dock, panels and popups.
  The blur choices are saved to `~/.local/state/jollof/hypr-settings.lua`, which `look.lua`
  reads, so they survive reloads.
  Acrylic and Aurora use themed tint colours. `user.lua` still overrides everything.
* **Motion:** windows pop in on a spring and spring to new geometry when moved, resized,
  maximised or fullscreened; windows behind a fullscreen one fade. Workspaces slide (the
  scratchpad drops in vertically), and inactive windows dim with a fade.
* **Layers:** the bar and dock slide in from their edge and notifications from the right. The
  full-screen popouts (launcher, overview, panels, power menu) and the OSD animate their own
  content, so Hyprland's layer animation is turned off for them.

### Neovim and tmux

Both configs come from [amar-jay/.dotfiles](https://github.com/amar-jay/.dotfiles) (nvim from
`amar-jay/my-lazyvim-conf`). Plugins install on first start (LazyVim via lazy.nvim, tmux via tpm).

* **tmux** — prefix `Ctrl a`, `|` / `_` split, `Ctrl h j k l` move between tmux panes and Neovim
  splits (vim-tmux-navigator), mouse on, vi copy mode copying to the Wayland clipboard. The
  status bar and borders take the wallpaper colours from `~/.config/tmux/jollof.conf`; delete
  the `source-file` line in `tmux.conf` to go back to the original orange/purple theme.
* **Neovim** — LazyVim with telescope, LSPs via Mason, Copilot, and the Codex sidekick
  (`Space aa`). It keeps its `onedark` theme; `:colorscheme jollof` switches to the wallpaper
  palette, which then follows wallpaper changes live (make it the default in
  `lua/common/lazy.lua`).
* Terminal apps (nvim, btop, ...) launched from the launcher or dock open in your terminal.

### Shell and apps

* **zsh** — amar-jay's oh-my-zsh + powerlevel10k config (`config/zsh`, used via `ZDOTDIR`). It
  installs oh-my-zsh, powerlevel10k and zsh-autosuggestions on first start; the prompt takes
  the wallpaper colours. `jollof.zsh` adds **zoxide** (`z dir`, `zi`, replacing the z plugins),
  **fzf** (`Ctrl R` history, `Ctrl T` files, `Alt C` cd), **eza** (`ls`, `ll`, `la`, `lt`), **bat**
  (`cat`, man pages) and `y` to open yazi and cd to where you quit. Make zsh your login shell
  with `chsh -s /usr/bin/zsh`.
* **yazi** (`Super Alt E`, `y` in zsh, `Space f y` in Neovim) — previews images inline in foot,
  plus PDFs, video thumbnails and archives; opens images in **imv**, video in **mpv**, PDFs in
  **zathura** and text in Neovim.
* **zathura** — PDF/EPUB with vim keys; `Ctrl R` recolours pages into the wallpaper palette.
* **imv** — image viewer; `Shift W` makes the current image your wallpaper, `Shift C` copies it.
* **mpv** — the **uosc** interface with **thumbfast** seek previews (fetched at pinned versions by
  `scripts/mpv-scripts.sh`, since neither is packaged), coloured from the wallpaper.
* **Qt apps** — `QT_QPA_PLATFORMTHEME=qt6ct` gives Qt 6 apps the wallpaper palette, Fusion style
  and Papirus icons. qt5ct gets the same palette; run a Qt 5 app with `QT_QPA_PLATFORMTHEME=qt5ct`.
* **lazygit** — `config.yml` is yours; the wallpaper theme is layered on via `LG_CONFIG_FILE`.
* **Vesktop / Firefox** — not installed by jollof, but themed when you do: in Vesktop enable the
  `jollof` theme (Settings → Themes). For Firefox, `pip install --user pywalfox && pywalfox
  install` and add the Pywalfox extension; it re-themes on every wallpaper change.

### Launcher prefixes

| Prefix | Mode | Prefix | Mode |
|---|---|---|---|
| *(none)* | apps by frequency, inline maths, actions, web fallback | `=` | calculator (qalc) |
| `;` | clipboard history (`Del` removes) | `:` | emoji (copies and types it) |
| `/` | open windows | `>` | run a command (`Ctrl Enter`: in a terminal) |
| `?` | web search | `!` | actions: lock, power, theme, wallpapers, screenshots, recording, picker, DND, night light |

`Tab` cycles modes; `Ctrl J/K` or arrows move.

### Control centre

Quick toggles for Wi-Fi/Ethernet, Bluetooth, DND, night light, keep-awake, dark mode, microphone,
screen recording (right-click: region) and power profile. Each one hides when its backend is
missing. There are volume, mic and brightness sliders, a media card with blurred art and seeking,
and the notification history. Detail pages cover Wi-Fi networks (with password entry), Bluetooth
devices (pairing, battery) and sound routing with a **per-app volume mixer**.

### Settings

`Super ,` opens a real window for everything in `~/.config/jollof/settings.json`:
- **Appearance:** wallpaper gallery, generate a new set, mode, scheme style, accent, roundness, animations, blur style, blur strength, panel transparency
- **Bar:** position, an optional full-width background strip (off: widgets float as glass pills),
  clock format, and **Widgets**: put each widget on the left, centre or right (or turn it off),
  reorder it, with a live preview
- **Dock:** auto-hide, show open apps that aren't pinned (after a divider), icon size,
  magnification, and pinned apps: reorder them, or search installed apps to pin. In the dock,
  click opens an app or switches to it (again cycles its windows), middle-click opens a new
  window, right-click pins or unpins
- **Notifications**
- **Power & idle:** lock, screen-off and suspend timeouts
- **Night light**
- **Weather:** off by default
- **Default apps**
- **Keybinds**
- **About**

The file can also be edited by hand, since changes are picked up live, or over IPC:

```sh
qs ipc call settings set bar.position bottom
qs ipc call settings set bar.left launcher,workspaces,clock     # lists: comma-separated
qs ipc call settings get weather.city
```

### IPC reference

Everything the binds do is available to scripts through `qs ipc call <target> <function>`:

| Target | Functions |
|---|---|
| `launcher` | `toggle`, `open <prefix>`, `close` |
| `controlcenter` · `calendar` · `overview` · `settingsapp` | `toggle` (+ `open`/`close`, `open <section>`) |
| `wallpaper` | `set <path>`, `random`, `next`, `prev`, `get`, `mode <dark\|light>`, `toggleMode` |
| `settings` | `set <path> <json>`, `get <path>` |
| `session` | `lock`, `logout`, `suspend`, `reboot`, `poweroff`, `menu` |
| `lock` | `lock`, `isLocked` |
| `audio` | `up`, `down`, `mute`, `micMute`, `get` |
| `brightness` | `up`, `down`, `set <percent>` |
| `recorder` | `toggle`, `screen`, `screenAudio`, `region`, `stop`, `status` |
| `notifications` | `clear`, `dnd`, `count` |
| `nightlight` · `idle` | `toggle` · `caffeine`, `get` |

## Theming pipeline

```
wallpaper ──► jollof theme apply IMG -mode dark -scheme tonal-spot
                 └─ matugen (config/jollof/matugen) renders:
                      ~/.local/state/jollof/colors.json   → shell (cross-fades live)
                      ~/.config/hypr/jollof/colors.lua    → gradient borders, shadows, blur tints (Hyprland reloads)
                      ~/.config/foot/colors.ini           → terminal, ANSI colours harmonised to the wallpaper
                      ~/.config/gtk-{3,4}.0/colors.css    → libadwaita / adw-gtk3 named colours
                      ~/.config/btop/themes/jollof.theme
                      ~/.config/tmux/jollof.conf          → tmux status bar, borders, copy mode
                      ~/.local/state/jollof/nvim-palette.lua → `:colorscheme jollof` (applies live)
                      ~/.local/state/jollof/zsh-colors.zsh   → powerlevel10k prompt, fzf, autosuggestions
                      ~/.config/qt{5,6}ct/colors/jollof.conf → Qt apps (Fusion style)
                      ~/.config/yazi/flavors/jollof.yazi    → yazi
                      ~/.config/zathura/jollof-colors       → zathura (Ctrl+R recolours pages too)
                      ~/.config/mpv/jollof.conf             → mpv's uosc interface
                      ~/.config/lazygit/jollof.yml          → lazygit
                      ~/.config/vesktop/themes/jollof.css   → Vesktop / Discord (if installed)
                      ~/.cache/wal/colors.json              → Firefox via Pywalfox (if installed)
```

To theme another app, add a `[templates.x]` block to `config/jollof/matugen/config.toml`, using
`{{colors.<role>.default.hex}}` in the template. With **Colours from wallpaper** off, the same
pipeline runs from the accent colour (`jollof theme apply '#3e8ed0'`).

## The `jollof` CLI

```sh
jollof sysinfo [-interval 2s] [-once]        # JSON lines: cpu, cores, mem, swap, disk, temp, net, load, uptime
jollof wallpaper gen [-n 8] [-dir D] [-size 2560x1440] [-seed N] [-style aurora|waves|mixed]
jollof theme apply IMAGE|#hex [-mode dark|light] [-scheme tonal-spot|vibrant|expressive|...]
jollof screenshot region|window|screen|all [-edit] [-no-copy] [-no-notify]
```

The bar's stats chip is fed by `jollof sysinfo`. The wallpaper generator renders domain-warped
"aurora" light fields and layered "waves" landscapes with grain. It's deterministic per seed, and
each wallpaper uses a different base hue, so every one themes differently.

## Shell architecture

```
config/quickshell/
  shell.qml          wires everything up (pragma IconTheme Papirus-Dark)
  common/            Theme (tokens + live palette), Anim curves, Pill, Icon, Label, Slider,
                     IconButton, PanelHost (create-on-open overlay host for popouts)
  services/          Settings (JsonAdapter), Paths, Wallpaper, SysInfo, Notifs (daemon + history),
                     Audio, Brightness, NightLight, PowerProfile, Idle, Weather, Recorder,
                     Session, Hypr (Lua/legacy dispatch), Panels (open-by-name bus)
  bar/ dock/ launcher/ controlcenter/ notifications/ calendar/ overview/
  lock/ powermenu/ osd/ wallpaper/ settings/
```

Design notes:
* **Popouts are created per open.** Hyprland only hands a layer surface exclusive keyboard focus
  when it maps, so `PanelHost` and the launcher build a fresh window on each open and destroy it
  after the close animation.
* **The lock screen uses `ext-session-lock`.** If the shell crashes, the compositor keeps the
  session locked. PAM uses `lock/pam/password.conf` (`pam_unix`).
* **Panels are translucent** (`Theme.panelAlpha`), and Hyprland layer rules blur behind every
  `jollof-*` namespace.
* Design is adapted from dux-shell (DankMaterialShell) and crawraps/widgets-collection, both MIT.
  See `config/quickshell/THIRD_PARTY.md`.

## Dev loop (`make`)

`make` lists every target. The session runs in the container with `config/quickshell` and the
matugen templates mounted live, so shell edits reload as soon as you save.

```
make build                 once: image + Hyprland + Quickshell + Go tools
make view                  the desktop as a live window on your Wayland desktop
make up                    or: a headless session in the background (RES=2560x1440 to change size)
make shot P=controlcenter  screenshot, optionally with a panel open → out/shots/
make tour                  every panel + a contact sheet → out/shots/tour/sheet.png
make clip                  ~12 s animation demo → out/shots/clip.mp4
make sync                  after editing config/hypr: copy it in and reload Hyprland
make check                 Hyprland config errors, Quickshell warnings, go vet + tests
make logs / sh / down      Quickshell log, a shell inside the session, stop it
```

Results open in your image viewer; `OPEN=0` turns that off.

`make view` finds a live Wayland socket even when `$WAYLAND_DISPLAY` is stale. If your desktop
renders on NVIDIA's proprietary driver, it borrows the host driver through the NVIDIA container
toolkit (`nvidia-ctk`), because nested Hyprland always uses the parent's GPU.

## Testing headlessly

`scripts/run.sh headless` starts a session D-Bus, PipeWire with a virtual sink, and an invisible
labwc on the GPU, with Hyprland nested inside it. The shell and every popout can be driven and
captured from a shell in the container:

```sh
docker exec -it hyprland-dev bash
export WAYLAND_DISPLAY=wayland-1 HYPRLAND_INSTANCE_SIGNATURE=$(ls $XDG_RUNTIME_DIR/hypr | head -1)
export DBUS_SESSION_BUS_ADDRESS=$(tr '\0' '\n' </proc/$(pgrep -x quickshell)/environ | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p')
setsid wtype -s 3600000 &        # a persistent virtual keyboard (see below)
qs ipc call launcher toggle; wtype "fire"; grim /tmp/shot.png
qs ipc call lock lock; wtype dev; wtype -k Return       # the image's test password is "dev"
quickshell log                   # QML warnings / errors
```

Gotchas the harness handles:
* **No real keyboard.** Each `wtype` call creates and destroys a virtual keyboard. While none
  exists, the seat has no keyboard capability and focus can't be delivered. A long-lived
  `wtype -s` keeps one present, like a real session.
* **No physical monitor size.** `scale = "auto"` would pick 2×, so headless mode exports
  `JOLLOF_SCALE=1`, which `hyprland.lua` honours.
* **No system bus.** NetworkManager, Bluetooth, UPower and power-profiles widgets hide
  themselves. They're written against Quickshell's APIs but untested here.
* `notify-send -A …` blocks until an action is chosen, so run it with `setsid … &`.
* **Watchdog.** Hyprland runs under `start-hyprland`; set `WATCHDOG=0` to run it bare
  (e.g. under gdb). `AUDIO=0` skips PipeWire.

## Building

```sh
scripts/build.sh [hyprland|quickshell|tools ...] [--clean] [--package]
HYPR_REF=v0.57.2 QS_REF=v0.3.2 BUILD_TYPE=Debug scripts/build.sh --clean
```

`--package` stages `cmake --install` trees in `out/<project>/root/` with tarballs. Hyprland is
pinned to the release that matches Arch's aquamarine and hyprutils. Quickshell must be rebuilt
against every Qt release.

## Go environment and custom utilities

The image ships Arch's `go`, and `tools/` (mounted at `/src/tools`) is a Go module for
utilities that drive Hyprland. `GOCACHE` and `GOMODCACHE` point into `tools/.cache/`, so
incremental builds survive container restarts. Built binaries go to `tools/bin/`, which is on
the container's `PATH`.

```
tools/
  go.mod                module jollof/tools (go 1.27, stdlib only)
  hypr/hypr.go          IPC client: Discover, Request, JSON, Events, Hyprctl + reply structs
  hypr/hypr_test.go     tests against a fake Hyprland socket (run by build.sh)
  cmd/hyprinfo/main.go  example utility
```

**How Hyprland IPC works.** Each instance has a directory
`$XDG_RUNTIME_DIR/hypr/<HYPRLAND_INSTANCE_SIGNATURE>/` with two sockets:

* `.socket.sock` (request/response). Connect, write one command, and read until the server
  closes. A `j/` prefix returns JSON (`j/clients`, `j/monitors`, `j/workspaces`,
  `j/activewindow`). `dispatch <expr>` runs a dispatcher. **Since 0.57 dispatchers are Lua
  expressions**, e.g. `dispatch hl.dsp.focus({ workspace = 3 })`.
* `.socket2.sock` (events). A stream of `EVENT>>DATA` lines such as `workspace>>3`,
  `openwindow>>addr,ws,class,title` and `activewindow>>class,title`.

`hypr.Discover()` uses `$HYPRLAND_INSTANCE_SIGNATURE` when it's set. Otherwise it picks the newest
live instance, so tools also work from `docker exec`, ssh or cron. `Client.Hyprctl` shells out to
`hyprctl` with the signature set.

**Try it** (with `scripts/run.sh headless` running):

```sh
docker exec -it hyprland-dev bash
hyprinfo                                            # monitors / workspaces / windows
hyprinfo events                                     # live event stream (Ctrl-C to stop)
hyprinfo raw 'dispatch hl.dsp.focus({ workspace = 3 })'
hyprinfo ctl dispatch 'hl.dsp.exec_cmd("foot")'     # via hyprctl
```

**Writing a new utility:**

```sh
mkdir -p tools/cmd/mytool && $EDITOR tools/cmd/mytool/main.go
scripts/build.sh tools        # go vet + go test + build every ./cmd/... into tools/bin/
```

```go
package main

import (
	"context"
	"fmt"

	"jollof/tools/hypr"
)

func main() {
	c, err := hypr.Discover()
	if err != nil {
		panic(err)
	}
	// e.g. log every window that opens
	c.Events(context.Background(), func(e hypr.Event) {
		if e.Name == "openwindow" {
			fmt.Println("opened:", e.Data)
		}
	})
}
```

For quick iteration inside a container shell, run `cd /src/tools && go run ./cmd/mytool`.
Third-party modules work (`go get` downloads into `tools/.cache/go-mod`), but the scaffold
deliberately avoids them.

Tools build with `CGO_ENABLED=0`, so the binaries are **static**. Unlike Hyprland and Quickshell,
they run on any Linux x86-64 host, Ubuntu included. Install them with
`sudo install -Dm755 -t /usr/local/bin tools/bin/*`, or extract `out/tools.tar.gz`.

## GPU passthrough

`scripts/run.sh` passes `/dev/dri` through and adds the container user to the groups that own the
render nodes (`--group-add $(stat -c %g /dev/dri/renderD*)`). Group IDs differ between host and
image, so it adds the numeric GIDs rather than names.

* **Intel / AMD (Mesa):** works out of the box. `run-hyprland` picks the first render node
  that isn't driven by `nvidia`. To override, set `-e RENDER_NODE=/dev/dri/renderD129`.
* **NVIDIA proprietary:** the image's Mesa can't drive it. Install the
  [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/),
  then run with `GPU=nvidia scripts/run.sh ...`, which adds `--gpus all -e NVIDIA_DRIVER_CAPABILITIES=all`.
  The toolkit injects the host's matching driver userspace. Without it, use an iGPU node.
* **Hybrid laptops:** list nodes with
  `for n in /dev/dri/renderD*; do echo $n $(basename $(readlink -f /sys/class/drm/${n##*/}/device/driver)); done`.
* **No GPU:** headless mode needs a render node. As an alternative you can use nested mode on
  a host session, or vgem with llvmpipe (not set up here).
* To run the **DRM backend on a real TTY** (`--privileged`, a seatd in the container, and the TTY
  passed in), you'd take over the display from your host compositor. Do that only on a spare
  VT or machine.

## Building on the host

`scripts/install.sh` handles configs and the CLI. The compositor and shell themselves come from
your distro, or from the container build:

* **Arch:** `pacman -S hyprland quickshell` (what `--deps` does), or extract
  `out/*.tar.gz` from `scripts/build.sh --package`. Those are built against the same repos, but
  they write into `/usr` outside pacman, so wrap them in a PKGBUILD for anything long-lived.
* **Ubuntu 26.04+:** `scripts/install.sh --deps` (packages from the archive plus two PPAs).
**Other hosts (Fedora, ...):** don't extract the tarballs. They will fail with
missing or mismatched `.so` versions, and Quickshell will crash on a Qt ABI mismatch. Choose one:

1. Keep running them in the container: `scripts/run.sh nested` on your host session.
2. Build natively on the host with the same commands
   (`cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release && cmake --build build && sudo cmake --install build`),
   after building aquamarine, hyprutils, hyprlang, hyprcursor, hyprgraphics, hyprwire and
   hyprwayland-scanner from source (your distro's versions are usually too old).
3. Use your distro's packages or a Nix flake for the host, and keep this container for development.

After installing, start a session from a TTY with `start-hyprland` (or `Hyprland`), or pick
"Hyprland" in your display manager (`/usr/share/wayland-sessions/hyprland.desktop`).
