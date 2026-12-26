package hypr

import (
	"context"
	"io"
	"net"
	"path/filepath"
	"testing"
	"time"
)

// fakeHyprland serves canned replies on .socket.sock and events on .socket2.sock.
func fakeHyprland(t *testing.T, replies map[string]string, events string) *Client {
	t.Helper()
	dir := t.TempDir()
	req, err := net.Listen("unix", filepath.Join(dir, ".socket.sock"))
	if err != nil {
		t.Fatal(err)
	}
	ev, err := net.Listen("unix", filepath.Join(dir, ".socket2.sock"))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { req.Close(); ev.Close() })

	go func() {
		for {
			c, err := req.Accept()
			if err != nil {
				return
			}
			buf := make([]byte, 1024)
			n, _ := c.Read(buf)
			io.WriteString(c, replies[string(buf[:n])])
			c.Close()
		}
	}()
	go func() {
		c, err := ev.Accept()
		if err != nil {
			return
		}
		io.WriteString(c, events)
		c.Close()
	}()
	return &Client{Dir: dir, Timeout: 2 * time.Second}
}

func TestJSONQuery(t *testing.T) {
	c := fakeHyprland(t, map[string]string{
		"j/monitors": `[{"id":0,"name":"WAYLAND-1","width":1280,"height":720,"focused":true,"activeWorkspace":{"id":1,"name":"1"}}]`,
	}, "")
	var mons []Monitor
	if err := c.JSON(context.Background(), "monitors", &mons); err != nil {
		t.Fatal(err)
	}
	if len(mons) != 1 || mons[0].Name != "WAYLAND-1" || mons[0].ActiveWorkspace.ID != 1 {
		t.Fatalf("unexpected monitors: %+v", mons)
	}
}

func TestEvents(t *testing.T) {
	c := fakeHyprland(t, nil, "workspace>>2\nactivewindow>>foot,~/src\n")
	var got []Event
	if err := c.Events(context.Background(), func(e Event) { got = append(got, e) }); err != nil {
		t.Fatal(err)
	}
	if len(got) != 2 || got[0] != (Event{"workspace", "2"}) || got[1].Data != "foot,~/src" {
		t.Fatalf("unexpected events: %+v", got)
	}
}
