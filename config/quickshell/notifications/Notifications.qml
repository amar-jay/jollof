// Popup stack under the bar (right side). The daemon and history live in services/Notifs.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.services

Scope {
    PanelWindow {
        visible: Notifs.popups.length > 0
        anchors { top: !Theme.barAtBottom; bottom: Theme.barAtBottom; right: true }
        margins { top: Theme.barGap; bottom: Theme.barGap; right: Theme.barGap * 2 }
        implicitWidth: 390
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
            add: Transition { EffectAnim { property: "opacity"; from: 0; to: 1 } }

            Repeater {
                model: Notifs.popups
                NotificationCard { popup: true }
            }
        }
    }
}
