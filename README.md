# Hyprland + Quickshell (+ Go tools) in Docker

A reproducible Arch Linux container for building and testing
[Hyprland](https://github.com/hyprwm/Hyprland) with a
[Quickshell](https://quickshell.org) bar, plus a Go environment for custom utilities that talk to
Hyprland's IPC. All sources live on the host and are mounted into the container, so edits, `git`
and build outputs stay in your working tree.

| Component  | Default ref | Notes |
|------------|-------------|-------|
| Hyprland   | `v0.57.2`   | Matches the aquamarine/hyprutils/hyprlang versions Arch ships. Config is **Lua** (`hyprland.lua`) since 0.57. |
| Quickshell | `v0.3.2`    | Built against the image's Qt (6.12). Quickshell uses private Qt APIs and must be rebuilt for every Qt release. |
| Go         | 1.27 (Arch `go`) | Toolchain for `tools/`. `GOTOOLCHAIN=local`; the module uses only the standard library. |

## Layout

```
Dockerfile                 Arch image: toolchain, Hyprland + Quickshell deps, dev user, test runtime
config/hyprland.lua        Minimal Hyprland test config; starts Quickshell and foot
config/quickshell/         The shell: bar, dock, notifications, volume OSD (see "The shell")
scripts/build.sh           Clone (if needed) + build Hyprland and Quickshell in the container
scripts/run.sh             Start the container with mounts + GPU passthrough
scripts/run-hyprland.sh    In-container launcher (installed as `run-hyprland`)
tools/                     Go module `jollof/tools`: hypr/ IPC package + cmd/hyprinfo example
hyprland-src/ quickshell-src/   Source checkouts (git-ignored)
out/                       Packaged install trees + tarballs (git-ignored)
```

## Quick start

```sh
docker build --build-arg UID=$(id -u) --build-arg GID=$(id -g) -t hyprland-dev .
scripts/build.sh               # clones + builds Hyprland, Quickshell and tools/ (~7 min cold on 16 cores)
scripts/run.sh headless        # Hyprland + Quickshell, no display needed
scripts/run.sh nested          # same, but as a window on your host Wayland session
scripts/run.sh                 # interactive shell (Hyprland/hyprctl/quickshell on PATH)
```

### Build script

```sh
scripts/build.sh [hyprland|quickshell|tools ...] [--clean] [--package]
HYPR_REF=v0.57.2 QS_REF=v0.3.2 BUILD_TYPE=Debug scripts/build.sh --clean
```

* Builds incrementally; `--clean` wipes `build/`. A cache configured from a different mount path
  is wiped automatically.
* `--package` stages `cmake --install` into `out/<project>/root/` with prefix `/usr` and writes
  `out/hyprland-<tag>.tar.gz` and `out/quickshell-<tag>.tar.gz`. For tools it writes
  `out/tools/root/usr/bin/*` and `out/tools.tar.gz`.
* Building Hyprland's git `main` usually needs newer aquamarine/hyprutils than Arch has. If you
  bump `HYPR_REF`, also build those libraries or wait for Arch to update them.

### Testing modes

**headless** starts an invisible **labwc** (wlroots, headless backend, GLES2 on a render node) and
nests Hyprland inside it. Drive it with `hyprctl` and capture output with `grim`:

```sh
docker exec -it hyprland-dev bash
export HYPRLAND_INSTANCE_SIGNATURE=$(ls $XDG_RUNTIME_DIR/hypr | head -1)
hyprctl clients; hyprctl layers               # shell surfaces: jollof-bar, jollof-dock, ...
WAYLAND_DISPLAY=wayland-1 grim /tmp/shot.png  # wayland-1 = the nested Hyprland
```

Why not plain headless? Aquamarine 0.16's headless backend has no buffer allocator of its own.
The DRM backend needs a seat and DRM master, which a container shouldn't take from your host
compositor. labwc is the parent because aquamarine binds `xdg_wm_base` v6; sway, weston and cage
only offer v5, and Hyprland's connection to them dies with a protocol error.

**nested** bind-mounts your host's Wayland socket, so Hyprland opens as a window and you can use
it interactively. `SUPER+Return` opens foot, `SUPER+SHIFT+R` reloads Quickshell, and
`SUPER+SHIFT+E` exits.

## The shell

`config/quickshell/` is a Material 3 "expressive" desktop shell. It's cherry-picked from two
MIT-licensed projects: [dux-shell](https://github.com/duxlabs-dev/dux-shell) (formerly
DankMaterialShell) for the design system and bar widgets, and
[crawraps/widgets-collection](https://github.com/crawraps/widgets-collection) for the dock.
dux-shell's widgets depend on its own settings store, services and Go daemon, so they were
**re-implemented as standalone files** rather than copied verbatim. Attribution and licences are
in `config/quickshell/THIRD_PARTY.md`.

```
shell.qml                    root: per-screen Bar + Dock, Notifications, VolumeOsd
common/Theme.qml             tokens: dux "Purple" palette, spacing, type, M3 motion curves
common/{Anim,EffectAnim,ColorAnim}.qml   expressive spatial / effect / colour animations
common/{Pill,Icon,Label}.qml chip with hover state layer, Material Symbols glyph, Inter text
bar/Bar.qml                  floating bar: Workspaces, FocusedApp | Clock, Media | Tray, Volume, Battery
bar/Workspaces.qml           focused workspace stretches into a labelled pill; occupied = filled dot
bar/FocusedApp.qml           app icon + window title
bar/Clock.qml                date + time (click toggles seconds)
bar/Media.qml                MPRIS: play/pause, level bars, title • artist (right-click next, scroll skip)
bar/Tray.qml                 StatusNotifier tray (left activate, right menu, middle secondary)
bar/Volume.qml               PipeWire default sink (scroll to change, click to mute)
bar/Battery.qml              UPower; hidden when there is no laptop battery
dock/Dock.qml                magnifying dock with running-app dots; edit `pinned` to choose apps
notifications/*.qml          notification daemon + cards (actions, markup, auto-expire, slide-in)
osd/VolumeOsd.qml            volume pill on change
```

To re-theme, edit the palette in `common/Theme.qml`. dux-shell's other stock palettes
(`quickshell/Common/StockThemes.js` upstream) drop straight in.

Fonts: **Inter** and **Material Symbols Rounded** (`inter-font`, `ttf-material-symbols-variable`).

### Testing the shell headlessly

Headless mode runs a session D-Bus (needed for notifications, the tray and MPRIS) and PipeWire
with a virtual sink, so every widget except Battery can be exercised. Battery needs the
*system* bus. To skip audio, set `AUDIO=0`. Hyprland is launched through its `start-hyprland`
watchdog; set `WATCHDOG=0` to run it directly, e.g. under gdb.

```sh
docker exec -it hyprland-dev bash
export WAYLAND_DISPLAY=wayland-1 HYPRLAND_INSTANCE_SIGNATURE=$(ls $XDG_RUNTIME_DIR/hypr | head -1)
export DBUS_SESSION_BUS_ADDRESS=$(tr '\0' '\n' </proc/$(pgrep -x quickshell)/environ | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p')
export PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native
notify-send -a Demo -A ok=OK "Hello" "<b>markup</b> works"          # notification card
mpv --no-video --loop av://lavfi:sine --force-media-title=Demo &     # media chip
pactl set-sink-volume @DEFAULT_SINK@ 35%                              # volume chip + OSD
quickshell log                                                        # QML warnings/errors
grim /tmp/shot.png                                                    # screenshot
```

### Editing the shell

`config/quickshell/` and `config/hyprland.lua` are copied into the image at
`~/.config/quickshell/` and `~/.config/hypr/`. To iterate without rebuilding the image, mount them:

```sh
docker run ... -v $PWD/config/quickshell:/home/dev/.config/quickshell \
               -v $PWD/config/hyprland.lua:/home/dev/.config/hypr/hyprland.lua ...
```

Quickshell hot-reloads when any file in the config changes.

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

## Installing on the host

The binaries are built against **Arch's** glibc, Qt 6.12 and Hypr* libraries.

**Arch host (same repos, up to date):**

```sh
scripts/build.sh --package
sudo pacman -S --needed $(docker run --rm hyprland-dev bash -c \
  "pacman -Si hyprland quickshell | sed -n 's/^Depends On *: //p'" | tr -s ' ' '\n' | grep -v '\.so' | sed 's/[<>=].*//')
sudo tar -C / -xzf out/hyprland-v0.57.2.tar.gz
sudo tar -C / -xzf out/quickshell-v0.3.2.tar.gz
mkdir -p ~/.config/hypr ~/.config/quickshell
cp -n config/hyprland.lua ~/.config/hypr/ && cp -rn config/quickshell/. ~/.config/quickshell/
sudo pacman -S --needed inter-font ttf-material-symbols-variable   # fonts the shell uses
```

This writes into `/usr` outside pacman's knowledge, and the files will clash with the `hyprland`
and `quickshell` packages. For something cleaner, extract into `/usr/local` (rebuild with
`-DCMAKE_INSTALL_PREFIX=/usr/local`) or wrap `out/<project>/root` in a PKGBUILD. Rebuild
Quickshell after every Qt upgrade.

**Non-Arch host (Ubuntu, Fedora, ...):** don't extract the tarballs. They will fail with
missing or mismatched `.so` versions, and Quickshell will crash on a Qt ABI mismatch. Choose one:

1. Keep running them in the container: `scripts/run.sh nested` on your host session.
2. Build natively on the host with the same commands
   (`cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release && cmake --build build && sudo cmake --install build`),
   after building aquamarine, hyprutils, hyprlang, hyprcursor, hyprgraphics, hyprwire and
   hyprwayland-scanner from source (your distro's versions are usually too old).
3. Use your distro's packages or a Nix flake for the host, and keep this container for development.

After installing, start a session from a TTY with `start-hyprland` (or `Hyprland`), or pick
"Hyprland" in your display manager (`/usr/share/wayland-sessions/hyprland.desktop`).
