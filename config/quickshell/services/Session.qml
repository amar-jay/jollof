// Session actions shared by the launcher, power menu, control centre and idle handling.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    signal lockRequested
    signal powerMenuRequested
    property bool locked: false

    function lock() { lockRequested(); }
    function logout() { Hypr.exit(); }
    function suspend() { lock(); suspendTimer.start(); }   // lock first so resume is safe
    function hibernate() { lock(); Quickshell.execDetached(["systemctl", "hibernate"]); }
    function reboot() { Quickshell.execDetached(["systemctl", "reboot"]); }
    function poweroff() { Quickshell.execDetached(["systemctl", "poweroff"]); }

    Timer { id: suspendTimer; interval: 600; onTriggered: Quickshell.execDetached(["systemctl", "suspend"]) }

    IpcHandler {
        target: "session"
        function lock(): void { root.lock(); }
        function logout(): void { root.logout(); }
        function suspend(): void { root.suspend(); }
        function reboot(): void { root.reboot(); }
        function poweroff(): void { root.poweroff(); }
        function menu(): void { root.powerMenuRequested(); }
    }
}
