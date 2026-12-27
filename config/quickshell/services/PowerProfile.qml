// power-profiles-daemon wrapper (needs the system bus; hidden when unavailable).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool available: false
    property string profile: ""
    readonly property var order: ["power-saver", "balanced", "performance"]
    readonly property string glyph: profile === "performance" ? "bolt" : profile === "power-saver" ? "eco" : "balance"
    readonly property string label: profile === "performance" ? "Performance" : profile === "power-saver" ? "Power saver" : "Balanced"

    function cycle() {
        const next = order[(order.indexOf(profile) + 1) % order.length];
        Quickshell.execDetached(["powerprofilesctl", "set", next]);
        profile = next;
    }
    Component.onCompleted: getter.running = true
    Process {
        id: getter
        command: ["powerprofilesctl", "get"]
        stdout: StdioCollector { onStreamFinished: { root.profile = text.trim(); } }
        onExited: code => root.available = code === 0 && root.profile !== ""
    }
}
