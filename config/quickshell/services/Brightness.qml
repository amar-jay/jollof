// Backlight via brightnessctl. Hidden everywhere when no backlight device exists.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool available: false
    property real value: 0          // 0..1
    property string device: ""
    signal key                      // key/IPC change (drives the OSD)

    function set(v) {
        v = Math.max(0.01, Math.min(1, v));
        value = v;
        setter.command = ["brightnessctl", "-q", "-c", "backlight", "set", Math.round(v * 100) + "%"];
        setter.running = true;
    }
    function refresh() { probe.running = true; }

    Component.onCompleted: refresh()
    Process {
        id: probe
        command: ["brightnessctl", "-m", "-c", "backlight", "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                // name,class,current,percent%,max
                const f = text.trim().split(",");
                root.available = f.length >= 5 && f[1] === "backlight";
                if (root.available) { root.device = f[0]; root.value = parseInt(f[2]) / parseInt(f[4]); }
            }
        }
    }
    Process { id: setter }

    IpcHandler {
        target: "brightness"
        function up(): void { root.set(root.value + 0.05); root.key(); }
        function down(): void { root.set(root.value - 0.05); root.key(); }
        function set(percent: int): void { root.set(percent / 100); root.key(); }
    }
}
