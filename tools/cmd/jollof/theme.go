package main

import (
	"context"
	"flag"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"time"

	"jollof/tools/hypr"
)

// cmdTheme runs matugen with jollof's template set, then reloads Hyprland so the new border
// colours apply. The shell watches the generated colors.json itself.
func cmdTheme(args []string) error {
	if len(args) < 2 || args[0] != "apply" {
		return fmt.Errorf("usage: jollof theme apply IMAGE|#RRGGBB [-mode dark|light] [-scheme tonal-spot|vibrant|expressive|...]")
	}
	image := args[1]
	fs := flag.NewFlagSet("theme apply", flag.ExitOnError)
	mode := fs.String("mode", "dark", "dark | light")
	scheme := fs.String("scheme", "tonal-spot", "matugen scheme without the scheme- prefix")
	cfg := fs.String("config", filepath.Join(xdg("XDG_CONFIG_HOME", filepath.Join(home(), ".config")), "jollof", "matugen", "config.toml"), "matugen config")
	noReload := fs.Bool("no-reload", false, "don't reload Hyprland afterwards")
	fs.Parse(args[2:])

	fromColor := strings.HasPrefix(image, "#")
	if !fromColor {
		if _, err := os.Stat(image); err != nil {
			return fmt.Errorf("wallpaper: %w", err)
		}
	}
	if *mode != "dark" && *mode != "light" {
		return fmt.Errorf("-mode must be dark or light")
	}
	// templates write into ~/.local/state/jollof and ~/.config/{hypr,foot,gtk-*}
	state := filepath.Join(xdg("XDG_STATE_HOME", filepath.Join(home(), ".local", "state")), "jollof")
	if err := os.MkdirAll(state, 0o755); err != nil {
		return err
	}

	ctx, cancel := context.WithTimeout(context.Background(), 60*time.Second)
	defer cancel()
	src := []string{"image", image}
	if fromColor {
		src = []string{"color", "hex", image}
	}
	cmd := exec.CommandContext(ctx, "matugen", append(src,
		"-c", *cfg, "-m", *mode, "-t", "scheme-"+strings.TrimPrefix(*scheme, "scheme-"),
		"--prefer", "saturation", "-q")...)
	if out, err := cmd.CombinedOutput(); err != nil {
		return fmt.Errorf("matugen: %v: %s", err, strings.TrimSpace(string(out)))
	}
	// remember what was applied, for `jollof theme status` style tooling and debugging
	_ = os.WriteFile(filepath.Join(state, "theme"), []byte(fmt.Sprintf("%s\n%s\n%s\n", image, *mode, *scheme)), 0o644)

	if !*noReload {
		if c, err := hypr.Discover(); err == nil {
			_, _ = c.Request(ctx, "reload")
		}
	}
	fmt.Println("applied", *mode, *scheme, "from", image)
	return nil
}
