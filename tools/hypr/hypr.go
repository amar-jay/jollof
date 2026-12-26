// Package hypr is a small, dependency-free client for Hyprland's IPC.
//
// Hyprland exposes two Unix sockets under $XDG_RUNTIME_DIR/hypr/<instance-signature>/:
//
//	.socket.sock   request/response: write a command ("j/clients"), read until EOF
//	.socket2.sock  event stream: newline-separated "EVENT>>DATA" lines
//
// Read-only queries (clients, monitors, workspaces, activewindow, version, ...) are stable
// across versions. Since 0.57 dispatchers take Lua expressions, e.g.
// `dispatch hl.dsp.focus({ workspace = 2 })`.
package hypr

import (
	"bufio"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"time"
)

// Client talks to one Hyprland instance.
type Client struct {
	Dir     string        // $XDG_RUNTIME_DIR/hypr/<signature>
	Timeout time.Duration // per request; 0 means 5s
}

// Discover finds the running instance: $HYPRLAND_INSTANCE_SIGNATURE if set, otherwise the
// most recently started instance directory that has a live request socket.
func Discover() (*Client, error) {
	base := runtimeDir()
	if sig := os.Getenv("HYPRLAND_INSTANCE_SIGNATURE"); sig != "" {
		return &Client{Dir: filepath.Join(base, sig)}, nil
	}
	entries, err := os.ReadDir(base)
	if err != nil {
		return nil, fmt.Errorf("no Hyprland runtime dir %s: %w", base, err)
	}
	var best string
	var bestTime time.Time
	for _, e := range entries {
		dir := filepath.Join(base, e.Name())
		fi, err := os.Stat(filepath.Join(dir, ".socket.sock"))
		if err != nil || fi.Mode()&os.ModeSocket == 0 {
			continue
		}
		if fi.ModTime().After(bestTime) {
			best, bestTime = dir, fi.ModTime()
		}
	}
	if best == "" {
		return nil, errors.New("no running Hyprland instance found (is Hyprland running?)")
	}
	return &Client{Dir: best}, nil
}

func runtimeDir() string {
	if x := os.Getenv("XDG_RUNTIME_DIR"); x != "" {
		return filepath.Join(x, "hypr")
	}
	return filepath.Join("/run/user", fmt.Sprint(os.Getuid()), "hypr")
}

// Request sends a raw command (e.g. "j/monitors", "version") and returns the full reply.
func (c *Client) Request(ctx context.Context, cmd string) ([]byte, error) {
	timeout := c.Timeout
	if timeout == 0 {
		timeout = 5 * time.Second
	}
	ctx, cancel := context.WithTimeout(ctx, timeout)
	defer cancel()

	var d net.Dialer
	conn, err := d.DialContext(ctx, "unix", filepath.Join(c.Dir, ".socket.sock"))
	if err != nil {
		return nil, err
	}
	defer conn.Close()
	if dl, ok := ctx.Deadline(); ok {
		_ = conn.SetDeadline(dl)
	}
	if _, err := io.WriteString(conn, cmd); err != nil {
		return nil, err
	}
	return io.ReadAll(conn) // the server closes the connection after replying
}

// JSON runs a query with the JSON flag ("clients" -> "j/clients") and decodes it into v.
func (c *Client) JSON(ctx context.Context, query string, v any) error {
	raw, err := c.Request(ctx, "j/"+query)
	if err != nil {
		return err
	}
	if err := json.Unmarshal(raw, v); err != nil {
		return fmt.Errorf("decode %q reply %q: %w", query, truncate(raw, 200), err)
	}
	return nil
}

// Event is one line from the event socket, split at ">>".
type Event struct {
	Name string
	Data string
}

// Events streams events until ctx is cancelled or the socket closes.
func (c *Client) Events(ctx context.Context, fn func(Event)) error {
	var d net.Dialer
	conn, err := d.DialContext(ctx, "unix", filepath.Join(c.Dir, ".socket2.sock"))
	if err != nil {
		return err
	}
	defer conn.Close()
	go func() { <-ctx.Done(); conn.Close() }()

	sc := bufio.NewScanner(conn)
	sc.Buffer(make([]byte, 64*1024), 1024*1024)
	for sc.Scan() {
		name, data, _ := strings.Cut(sc.Text(), ">>")
		fn(Event{Name: name, Data: data})
	}
	if ctx.Err() != nil {
		return nil
	}
	return sc.Err()
}

// Signature is the instance signature (the name of the instance directory).
func (c *Client) Signature() string { return filepath.Base(c.Dir) }

// Hyprctl shells out to the hyprctl binary for this instance, for commands that are easier
// via the CLI. HYPRLAND_INSTANCE_SIGNATURE is set so it works from shells (docker exec, ssh,
// cron) that did not inherit Hyprland's environment.
func (c *Client) Hyprctl(ctx context.Context, args ...string) (string, error) {
	cmd := exec.CommandContext(ctx, "hyprctl", args...)
	cmd.Env = append(os.Environ(), "HYPRLAND_INSTANCE_SIGNATURE="+c.Signature())
	out, err := cmd.CombinedOutput()
	return string(out), err
}

func truncate(b []byte, n int) string {
	if len(b) > n {
		return string(b[:n]) + "..."
	}
	return string(b)
}

// Common reply shapes (only the fields most tools need; add more as required).

type Workspace struct {
	ID      int    `json:"id"`
	Name    string `json:"name"`
	Monitor string `json:"monitor"`
	Windows int    `json:"windows"`
}

type Monitor struct {
	ID              int     `json:"id"`
	Name            string  `json:"name"`
	Width           int     `json:"width"`
	Height          int     `json:"height"`
	RefreshRate     float64 `json:"refreshRate"`
	Focused         bool    `json:"focused"`
	ActiveWorkspace struct {
		ID   int    `json:"id"`
		Name string `json:"name"`
	} `json:"activeWorkspace"`
}

type ClientWindow struct {
	Address   string `json:"address"`
	Class     string `json:"class"`
	Title     string `json:"title"`
	PID       int    `json:"pid"`
	Workspace struct {
		ID   int    `json:"id"`
		Name string `json:"name"`
	} `json:"workspace"`
}
