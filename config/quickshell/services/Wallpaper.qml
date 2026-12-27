// Wallpaper state + theming. Setting a wallpaper re-runs `jollof theme apply`, which
// regenerates colours for the shell, Hyprland, foot, GTK and btop.
// On first run with no wallpapers, it generates a procedural set with `jollof wallpaper gen`.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

Singleton {
    id: root

    readonly property string dir: Settings.data.wallpaperDir || Paths.defaultWallpaperDir
    readonly property string current: Settings.data.wallpaper
    property var list: []
    property bool theming: false

    function set(path) {
        if (!path) return;
        Settings.data.wallpaper = path;
        applyTheme();
    }
    function random() {
        const choices = list.filter(p => p !== current);
        if (choices.length) set(choices[Math.floor(Math.random() * choices.length)]);
    }
    function next(step) {
        if (!list.length) return;
        const i = list.indexOf(current);
        set(list[((i < 0 ? 0 : i) + (step ?? 1) + list.length) % list.length]);
    }
    function applyTheme() {
        const src = Settings.data.dynamicColors ? current : Settings.data.accentColor;
        if (!src) return;
        themeProc.command = ["jollof", "theme", "apply", src, "-mode", Settings.data.themeMode, "-scheme", Settings.data.scheme];
        themeProc.running = false;
        themeProc.running = true;
    }
    function refresh() { lister.running = false; lister.running = true; }

    // re-theme when the mode/scheme/source settings change
    Connections {
        target: Settings.data
        function onThemeModeChanged() { root.applyTheme(); }
        function onSchemeChanged() { root.applyTheme(); }
        function onDynamicColorsChanged() { root.applyTheme(); }
        function onAccentColorChanged() { if (!Settings.data.dynamicColors) root.applyTheme(); }
        function onWallpaperDirChanged() { root.refresh(); }
    }
    Connections {
        target: Settings
        function onReadyChanged() { if (Settings.ready) root.refresh(); }
    }
    Component.onCompleted: if (Settings.ready) refresh()

    Process {
        id: lister
        // lists images, and flags when no colour scheme has been generated yet
        command: ["sh", "-c", "mkdir -p \"$1\" && find -L \"$1\" -maxdepth 3 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) | sort; test -f \"$2\" || echo __NOCOLORS__", "sh", root.dir, Paths.colorsFile]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").filter(l => l);
                const noColors = lines.includes("__NOCOLORS__");
                root.list = lines.filter(l => l !== "__NOCOLORS__");
                if (root.list.length === 0)
                    generator.running = true;           // first run: make some
                else if (!root.current)
                    root.set(root.list[0]);             // also themes
                else if (noColors)
                    root.applyTheme();
            }
        }
    }
    Process {
        id: generator
        command: ["jollof", "wallpaper", "gen", "-n", "8", "-dir", root.dir + "/jollof"]
        onExited: (code) => { if (code === 0) root.refresh(); }
    }
    Process {
        id: themeProc
        onRunningChanged: root.theming = running
        // the colours file may not have existed (so was not watched) until now
        onExited: code => { if (code === 0) Theme.reload(); }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("theme:", text.trim()) }
    }

    IpcHandler {
        target: "wallpaper"
        function set(path: string): void { root.set(path); }
        function random(): void { root.random(); }
        function next(): void { root.next(1); }
        function prev(): void { root.next(-1); }
        function get(): string { return root.current; }
        function mode(mode: string): void { Settings.data.themeMode = mode; }
        function toggleMode(): void { Settings.data.themeMode = Settings.data.themeMode === "dark" ? "light" : "dark"; }
    }
}
