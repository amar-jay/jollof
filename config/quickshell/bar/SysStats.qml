// CPU / RAM / temperature chip fed by `jollof sysinfo`. Colours warn as values climb.
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.services

Pill {
    id: root
    visible: SysInfo.available   // placement/visibility: Settings -> Bar -> Widgets
    spacing: Theme.spacingM
    onClicked: Quickshell.execDetached([Settings.data.apps.terminal, "-e", "btop"])

    function tint(v, warn, crit) {
        return v >= crit ? Theme.error : v >= warn ? Theme.yellow : Theme.surfaceText;
    }

    component Stat: RowLayout {
        property string icon
        property string value
        property color tone: Theme.surfaceText
        spacing: Theme.spacingXS
        Icon { name: parent.icon; color: Theme.primary; size: 16; filled: true }
        Label {
            text: parent.value
            color: parent.tone
            font.features: ({ "tnum": 1 })
            Layout.minimumWidth: 30
        }
    }

    Stat { icon: "memory"; value: Math.round(SysInfo.cpu) + "%"; tone: root.tint(SysInfo.cpu, 70, 90) }
    Stat { icon: "memory_alt"; value: Math.round(SysInfo.mem) + "%"; tone: root.tint(SysInfo.mem, 75, 90) }
    Stat {
        visible: SysInfo.temp > 0
        icon: "device_thermostat"
        value: Math.round(SysInfo.temp) + "°"
        tone: root.tint(SysInfo.temp, 75, 88)
    }
}
