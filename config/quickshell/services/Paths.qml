// XDG locations used across the shell.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    readonly property string user: Quickshell.env("USER") || Quickshell.env("LOGNAME") || home.split("/").pop()
    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || home + "/.config"
    readonly property string state: Quickshell.env("XDG_STATE_HOME") || home + "/.local/state"
    readonly property string runtime: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"

    readonly property string settingsFile: config + "/jollof/settings.json"
    readonly property string colorsFile: state + "/jollof/colors.json"
    readonly property string launcherStats: state + "/jollof/launcher.json"
    readonly property string notificationHistory: state + "/jollof/notifications.json"
    readonly property string pictures: home + "/Pictures"
    readonly property string defaultWallpaperDir: pictures + "/Wallpapers"
    readonly property string screenshots: pictures + "/Screenshots"
    readonly property string recordings: home + "/Videos/Recordings"
    readonly property string avatar: home + "/.face"
    // empty until ~/.face exists, so Image doesn't warn on every open
    readonly property string avatarUrl: avatarFile.exists ? "file://" + avatar : ""

    FileView {
        id: avatarFile
        property bool exists: false
        path: root.avatar
        watchChanges: true
        printErrors: false
        onLoaded: exists = true
        onLoadFailed: exists = false
        onFileChanged: reload()
    }

    function url(path) { return path.startsWith("/") ? "file://" + path : path; }
    function shellQuote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
}
