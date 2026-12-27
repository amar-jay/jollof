// Caffeine (idle inhibition). The inhibitor itself lives in each bar window, which is
// always mapped; idle timeouts are handled by the lock module.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool caffeine: false

    IpcHandler {
        target: "idle"
        function caffeine(): void { root.caffeine = !root.caffeine; }
        function get(): bool { return root.caffeine; }
    }
}
