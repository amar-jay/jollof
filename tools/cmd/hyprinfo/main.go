// hyprinfo is an example utility built on the hypr package.
//
//	hyprinfo               summary of monitors, workspaces and windows (via the IPC socket)
//	hyprinfo events        stream Hyprland events (socket2) until Ctrl-C
//	hyprinfo raw <cmd>     send a raw IPC command, e.g. `hyprinfo raw j/activewindow`
//	hyprinfo ctl <args>    shell out to hyprctl, e.g. `hyprinfo ctl version`
package main

import (
	"context"
	"fmt"
	"os"
	"os/signal"
	"strings"
	"syscall"

	"jollof/tools/hypr"
)

func main() {
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	if err := run(ctx, os.Args[1:]); err != nil {
		fmt.Fprintln(os.Stderr, "hyprinfo:", err)
		os.Exit(1)
	}
}

func run(ctx context.Context, args []string) error {
	c, err := hypr.Discover()
	if err != nil {
		return err
	}

	switch {
	case len(args) == 0:
		return summary(ctx, c)
	case args[0] == "events":
		return c.Events(ctx, func(e hypr.Event) { fmt.Printf("%-20s %s\n", e.Name, e.Data) })
	case args[0] == "ctl":
		out, err := c.Hyprctl(ctx, args[1:]...)
		fmt.Print(out)
		return err
	case args[0] == "raw" && len(args) > 1:
		out, err := c.Request(ctx, strings.Join(args[1:], " "))
		fmt.Println(string(out))
		return err
	default:
		return fmt.Errorf("usage: hyprinfo [events | raw <cmd> | ctl <hyprctl args>]")
	}
}

func summary(ctx context.Context, c *hypr.Client) error {
	var mons []hypr.Monitor
	var wss []hypr.Workspace
	var wins []hypr.ClientWindow
	for q, v := range map[string]any{"monitors": &mons, "workspaces": &wss, "clients": &wins} {
		if err := c.JSON(ctx, q, v); err != nil {
			return err
		}
	}
	fmt.Println("Monitors:")
	for _, m := range mons {
		mark := " "
		if m.Focused {
			mark = "*"
		}
		fmt.Printf(" %s %-10s %dx%d@%.0f  workspace %s\n", mark, m.Name, m.Width, m.Height, m.RefreshRate, m.ActiveWorkspace.Name)
	}
	fmt.Println("Workspaces:")
	for _, w := range wss {
		fmt.Printf("   %-4s on %-10s %d window(s)\n", w.Name, w.Monitor, w.Windows)
	}
	fmt.Println("Windows:")
	for _, w := range wins {
		fmt.Printf("   [%s] %-12s %s\n", w.Workspace.Name, w.Class, w.Title)
	}
	return nil
}
