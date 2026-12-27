// User settings, persisted to ~/.config/jollof/settings.json. Edits from the Settings panel
// write back immediately; hand edits to the file are picked up live.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property alias data: adapter
    property bool ready: false

    // qs ipc call settings set bar.position bottom | get weather.city
    // Values are parsed as JSON when possible (true, 5), otherwise kept as strings. List settings
    // also take comma-separated values (qs splits bracketed arguments): set bar.left launcher,clock
    function resolve(path) {
        const parts = path.split(".");
        let obj = adapter;
        for (let i = 0; i < parts.length - 1; i++) obj = obj?.[parts[i]];
        return [obj, parts[parts.length - 1]];
    }
    IpcHandler {
        target: "settings"
        function set(path: string, value: string): string {
            const [obj, key] = root.resolve(path);
            if (!obj || !(key in obj)) return "unknown setting: " + path;
            let v = value;
            try { v = JSON.parse(value); } catch (e) {}
            if (Array.isArray(obj[key]) && !Array.isArray(v))
                v = String(value).split(",").map(x => x.trim()).filter(x => x !== "");
            obj[key] = v;
            return path + " = " + JSON.stringify(obj[key]);
        }
        function get(path: string): string {
            const [obj, key] = root.resolve(path);
            return obj && key in obj ? JSON.stringify(obj[key]) : "unknown setting: " + path;
        }
    }

    FileView {
        id: file
        path: Paths.settingsFile
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.ready = true
        onLoadFailed: err => {
            // first run: write the defaults below
            if (err === FileViewError.FileNotFound) writeAdapter();
            root.ready = true;
        }
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: adapter

            // --- appearance ---
            property string wallpaper: ""
            property string wallpaperDir: ""          // empty: ~/Pictures/Wallpapers
            property bool parallax: true              // wallpaper drifts with the workspace
            property string themeMode: "dark"         // dark | light
            property string scheme: "tonal-spot"      // matugen scheme
            property bool dynamicColors: true         // colours from the wallpaper
            property string accentColor: "#8f6cd6"    // used when dynamicColors is false
            property real cornerScale: 1.0
            property string blurStyle: "kawase"       // off | kawase | frost | acrylic | prism | aurora | haze
            property real panelOpacity: 0.75          // 0.35 (glassy) .. 1 (solid) for the bar, dock and panels
            property real blurStrength: 0.5           // 0 light .. 1 strong (Kawase radius and passes)
            property bool animations: true

            property JsonObject bar: JsonObject {
                property string position: "top"       // top | bottom
                property bool background: false       // full-width strip behind the widgets
                // widget ids per side, in order; ids not listed are hidden (see bar/Bar.qml)
                property var left: ["launcher", "workspaces", "focusedApp"]
                property var center: ["clock", "media", "recording"]
                property var right: ["sysstats", "tray", "volume", "battery", "status", "power"]
                property bool showSeconds: false
                property bool use24h: true
                property int workspaces: 5            // minimum workspace dots
            }
            property JsonObject dock: JsonObject {
                property bool enabled: true
                property bool autoHide: false
                property bool showRunning: true       // open apps that aren't pinned, after a divider
                property int iconSize: 44             // px
                property real magnification: 0.45     // extra size of the hovered icon (0 = off)
                property var pinned: ["foot", "org.gnome.Nautilus", "firefox", "code", "org.neovim.nvim", "btop", "org.gnome.Settings"]
            }
            property JsonObject desktop: JsonObject {
                property bool clock: true
            }
            property JsonObject notifications: JsonObject {
                property bool dnd: false
                property int timeout: 6               // seconds
                property int historyLimit: 100
            }
            property JsonObject idle: JsonObject {
                property int lockMinutes: 5           // 0 disables
                property int screenOffMinutes: 8
                property int suspendMinutes: 0
            }
            property JsonObject nightLight: JsonObject {
                property bool enabled: false
                property int temperature: 4500
            }
            property JsonObject weather: JsonObject {
                property bool enabled: false
                property real latitude: 0
                property real longitude: 0
                property string city: ""
                property bool fahrenheit: false
            }
            property JsonObject apps: JsonObject {
                property string terminal: "foot"
                property string fileManager: "nautilus"
                property string browser: "firefox"
                property string searchUrl: "https://duckduckgo.com/?q=%s"
            }
        }
    }
}
