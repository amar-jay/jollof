// Network / Bluetooth / mode indicators + notification bell with unread badge.
// Click opens the control centre.
import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import Quickshell.Bluetooth
import qs.common
import qs.services

Pill {
    id: root
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var net: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property bool wired: Networking.devices.values.some(d => d.type === DeviceType.Wired && d.connected)
    readonly property var adapter: Bluetooth.defaultAdapter

    spacing: Theme.spacingS
    onClicked: Panels.toggle("controlcenter")

    Icon {
        visible: root.wired || root.wifi !== null
        name: root.wired ? "lan" : !Networking.wifiEnabled ? "wifi_off" : !root.net ? "wifi_find"
            : root.net.signalStrength > 0.75 ? "wifi" : root.net.signalStrength > 0.4 ? "wifi_2_bar" : "wifi_1_bar"
        color: Theme.surfaceText
    }
    Icon {
        visible: root.adapter?.enabled ?? false
        name: (root.adapter?.devices.values ?? []).some(d => d.connected) ? "bluetooth_connected" : "bluetooth"
        color: Theme.surfaceText
    }
    Icon { visible: Idle.caffeine; name: "coffee"; color: Theme.tertiary; filled: true }
    Icon { visible: NightLight.enabled; name: "nightlight"; color: Theme.tertiary; filled: true }
    Item {
        implicitWidth: bell.implicitWidth
        implicitHeight: bell.implicitHeight
        Icon {
            id: bell
            name: Settings.data.notifications.dnd ? "notifications_off" : Notifs.unread > 0 ? "notifications_unread" : "notifications"
            color: Notifs.unread > 0 && !Settings.data.notifications.dnd ? Theme.primary : Theme.surfaceText
            filled: Notifs.unread > 0
        }
        Rectangle {
            visible: Notifs.unread > 0 && !Settings.data.notifications.dnd
            anchors { right: parent.right; top: parent.top; rightMargin: -5; topMargin: -3 }
            implicitWidth: Math.max(14, badge.implicitWidth + 6)
            implicitHeight: 14
            radius: 7
            color: Theme.error
            Label { id: badge; anchors.centerIn: parent; text: Notifs.unread > 9 ? "9+" : Notifs.unread; font.pixelSize: 9; font.weight: Font.Bold; color: Theme.errorText }
        }
    }
}
