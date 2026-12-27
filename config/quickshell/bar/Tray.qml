// StatusNotifier system tray: left click activates, right click (or menu-only items)
// opens the item's menu, middle click is the secondary action.
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.common

Rectangle {
    id: root

    visible: SystemTray.items.values.length > 0
    implicitHeight: Theme.pillHeight
    implicitWidth: row.implicitWidth + Theme.spacingS * 2
    radius: height / 2
    color: Theme.tile(Theme.surfaceContainerHigh)
    Behavior on implicitWidth { Anim {} }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacingXS

        Repeater {
            model: SystemTray.items

            Item {
                id: entry
                required property SystemTrayItem modelData
                implicitWidth: Theme.pillHeight - Theme.spacingS
                implicitHeight: implicitWidth

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Theme.surfaceText
                    opacity: mouse.containsMouse ? Theme.stateLayerHover : 0
                    Behavior on opacity { EffectAnim {} }
                }
                IconImage {
                    anchors.centerIn: parent
                    source: entry.modelData.icon
                    implicitSize: Theme.iconSize
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: m => {
                        const item = entry.modelData;
                        if (m.button === Qt.MiddleButton) {
                            item.secondaryActivate();
                        } else if (m.button === Qt.RightButton || item.onlyMenu) {
                            if (!item.hasMenu) return;
                            const win = entry.QsWindow.window;
                            const p = win.contentItem.mapFromItem(entry, 0, entry.height + Theme.spacingS);
                            item.display(win, p.x, p.y);
                        } else {
                            item.activate();
                        }
                    }
                    onWheel: w => entry.modelData.scroll(w.angleDelta.y, false)
                }
            }
        }
    }
}
