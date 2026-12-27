// Blue-light filter: runs hyprsunset at the configured temperature while enabled.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property bool enabled: Settings.data.nightLight.enabled
    readonly property int temperature: Settings.data.nightLight.temperature

    Process {
        id: proc
        running: root.enabled
        command: ["hyprsunset", "-t", String(root.temperature)]
    }
    onTemperatureChanged: if (enabled) { proc.running = false; proc.running = true; }

    IpcHandler {
        target: "nightlight"
        function toggle(): void { Settings.data.nightLight.enabled = !Settings.data.nightLight.enabled; }
    }
}
