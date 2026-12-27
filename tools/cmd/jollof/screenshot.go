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

// cmdScreenshot captures with grim (+slurp for regions), saves to ~/Pictures/Screenshots,
// copies to the clipboard, and posts a notification with Open/Edit actions.
func cmdScreenshot(args []string) error {
	if len(args) == 0 {
		return fmt.Errorf("usage: jollof screenshot region|window|screen|all [-edit] [-no-copy] [-no-notify] [-dir DIR]")
	}
	target := args[0]
	fs := flag.NewFlagSet("screenshot", flag.ExitOnError)
	edit := fs.Bool("edit", false, "open the capture in satty")
	noCopy := fs.Bool("no-copy", false, "don't copy to the clipboard")
	noNotify := fs.Bool("no-notify", false, "don't send a notification")
	dir := fs.String("dir", filepath.Join(home(), "Pictures", "Screenshots"), "output directory")
	fs.Parse(args[1:])

	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Minute)
	defer cancel()

	var grimArgs []string
	switch target {
	case "region":
		geom, err := exec.CommandContext(ctx, "slurp", "-d").Output()
		if err != nil {
			return fmt.Errorf("selection cancelled")
		}
		grimArgs = []string{"-g", strings.TrimSpace(string(geom))}
	case "window", "screen":
		c, err := hypr.Discover()
		if err != nil {
			return err
		}
		if target == "window" {
			var w struct {
				At   [2]int `json:"at"`
				Size [2]int `json:"size"`
			}
			if err := c.JSON(ctx, "activewindow", &w); err != nil || w.Size[0] == 0 {
				return fmt.Errorf("no active window")
			}
			grimArgs = []string{"-g", fmt.Sprintf("%d,%d %dx%d", w.At[0], w.At[1], w.Size[0], w.Size[1])}
		} else {
			var mons []hypr.Monitor
			if err := c.JSON(ctx, "monitors", &mons); err != nil {
				return err
			}
			for _, m := range mons {
				if m.Focused {
					grimArgs = []string{"-o", m.Name}
				}
			}
			if grimArgs == nil {
				return fmt.Errorf("no focused monitor")
			}
		}
	case "all":
	default:
		return fmt.Errorf("unknown target %q", target)
	}

	if err := os.MkdirAll(*dir, 0o755); err != nil {
		return err
	}
	path := filepath.Join(*dir, time.Now().Format("Screenshot_2006-01-02_15-04-05.png"))
	if out, err := exec.CommandContext(ctx, "grim", append(grimArgs, path)...).CombinedOutput(); err != nil {
		return fmt.Errorf("grim: %v: %s", err, strings.TrimSpace(string(out)))
	}
	if !*noCopy {
		if f, err := os.Open(path); err == nil {
			cp := exec.Command("wl-copy", "--type", "image/png")
			cp.Stdin = f
			_ = cp.Run()
			f.Close()
		}
	}
	if *edit {
		return exec.Command("satty", "--filename", path, "--output-filename", path, "--early-exit", "--copy-command", "wl-copy").Run()
	}
	if !*noNotify {
		// detached so the CLI returns immediately; the action handler outlives us
		script := `a=$(notify-send -a Screenshot -i "$1" -A open=Open -A edit=Edit -A folder="Show folder" "Screenshot saved" "$(basename "$1") · copied to clipboard")
case "$a" in
  open) xdg-open "$1" ;;
  edit) satty --filename "$1" --output-filename "$1" --early-exit --copy-command wl-copy ;;
  folder) xdg-open "$(dirname "$1")" ;;
esac`
		n := exec.Command("sh", "-c", script, "sh", path)
		n.Stdout, n.Stderr = nil, nil
		_ = n.Start()
		_ = n.Process.Release()
	}
	fmt.Println(path)
	return nil
}
