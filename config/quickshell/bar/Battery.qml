// UPower battery chip; hidden on machines without a laptop battery.
import QtQuick
import Quickshell.Services.UPower
import qs.common

Pill {
    id: root

    readonly property var dev: UPower.displayDevice
    readonly property real pct: (dev?.percentage ?? 0) * 100
    readonly property bool charging: dev?.state === UPowerDeviceState.Charging
    readonly property bool full: dev?.state === UPowerDeviceState.FullyCharged
    readonly property bool low: !charging && pct <= 15

    visible: dev?.isLaptopBattery ?? false
    interactive: false
    color: low ? Theme.withAlpha(Theme.error, 0.2) : Theme.surfaceContainerHigh

    Icon {
        name: root.charging ? "battery_charging_full"
            : root.full ? "battery_full"
            : "battery_" + Math.min(6, Math.floor(root.pct / 100 * 7)) + "_bar"
        color: root.low ? Theme.error : root.charging ? Theme.primary : Theme.surfaceText
        filled: true
        rotation: 90
    }
    Label {
        text: Math.round(root.pct) + "%"
        color: root.low ? Theme.error : Theme.surfaceText
        font.features: ({ "tnum": 1 })
    }
}
