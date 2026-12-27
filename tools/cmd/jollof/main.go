// jollof is the desktop's helper CLI. The Quickshell shell and Hyprland keybinds call it
// for work that is easier in Go than in QML:
//
//	jollof sysinfo [-interval 2s] [-once]        stream CPU/mem/temp/disk/net stats as JSON lines
//	jollof wallpaper gen [-n 8] [-dir D] [-size WxH] [-seed S]   procedural wallpapers
//	jollof theme apply IMAGE [-mode dark|light] [-scheme tonal-spot]   matugen theming
//	jollof screenshot region|window|screen|all [-edit] [-no-copy] [-no-notify]
//	jollof version
package main

import (
	"fmt"
	"os"
)

var version = "0.1.0"

func main() {
	if len(os.Args) < 2 {
		usage()
		os.Exit(2)
	}
	var err error
	switch os.Args[1] {
	case "sysinfo":
		err = cmdSysinfo(os.Args[2:])
	case "wallpaper":
		err = cmdWallpaper(os.Args[2:])
	case "theme":
		err = cmdTheme(os.Args[2:])
	case "screenshot":
		err = cmdScreenshot(os.Args[2:])
	case "version", "-v", "--version":
		fmt.Println("jollof", version)
	case "help", "-h", "--help":
		usage()
	default:
		usage()
		os.Exit(2)
	}
	if err != nil {
		fmt.Fprintln(os.Stderr, "jollof:", err)
		os.Exit(1)
	}
}

func usage() {
	fmt.Fprint(os.Stderr, `usage: jollof <command> [args]

commands:
  sysinfo      stream system stats as JSON lines (used by the bar)
  wallpaper    gen: render procedural wallpapers
  theme        apply: generate Material You colours from a wallpaper via matugen
  screenshot   region | window | screen | all
  version
`)
}

// home returns $HOME, falling back to "." so path joins never panic.
func home() string {
	if h, err := os.UserHomeDir(); err == nil {
		return h
	}
	return "."
}

func xdg(env, fallback string) string {
	if v := os.Getenv(env); v != "" {
		return v
	}
	return fallback
}
