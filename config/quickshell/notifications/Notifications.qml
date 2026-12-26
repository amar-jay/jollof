// Notification daemon (org.freedesktop.Notifications) + popup stack under the bar.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.common

Scope {
    id: root

    NotificationServer {
        id: server
        keepOnReload: false
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        onNotification: n => n.tracked = true
    }

    PanelWindow {
        visible: server.trackedNotifications.values.length > 0
        anchors { top: true; right: true }
        margins { top: Theme.barGap; right: Theme.barGap * 2 }
        implicitWidth: 380
        implicitHeight: Math.max(1, stack.implicitHeight)
        exclusionMode: ExclusionMode.Normal
        color: "transparent"
        WlrLayershell.namespace: "jollof-notifications"
        WlrLayershell.layer: WlrLayer.Overlay

        Column {
            id: stack
            width: parent.width
            spacing: Theme.spacingS
            move: Transition { Anim { properties: "y" } }

            Repeater {
                model: server.trackedNotifications
                NotificationCard {}
            }
        }
    }
}
