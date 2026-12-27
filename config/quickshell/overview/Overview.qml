// Workspace overview with live window previews (hyprland-toplevel-export).
// Click a window to focus it, click a workspace to switch, drag a window onto another
// workspace to move it, middle-click to close. Arrows/1-9 + Enter work from the keyboard.
// IPC: qs ipc call overview toggle
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.common
import qs.services

Scope {
    id: ov
    property int selected: 1

    readonly property var monitor: Hyprland.focusedMonitor
    readonly property real monW: (monitor?.width ?? 1920) / (monitor?.scale ?? 1)
    readonly property real monH: (monitor?.height ?? 1080) / (monitor?.scale ?? 1)
    readonly property int count: Math.max(Settings.data.bar.workspaces + 1,
        ...Hyprland.workspaces.values.filter(w => w.id > 0).map(w => w.id + 1))
    readonly property int columns: count <= 4 ? count : count <= 6 ? 3 : count <= 8 ? 4 : 5

    function go(id) { host.open = false; Hypr.focusWorkspace(id); }

    PanelHost {
        id: host
        namespace: "jollof-overview"
        scrimOpacity: 0.6
        onOpenChanged: if (open) { Hyprland.refreshToplevels(); ov.selected = Hyprland.focusedWorkspace?.id ?? 1; }
        content: Component {
            Item {
                id: area
                focus: true
                Keys.onPressed: e => {
                    const n = ov.count, c = ov.columns;
                    if (e.key === Qt.Key_Right || e.key === Qt.Key_L) ov.selected = Math.min(n, ov.selected + 1);
                    else if (e.key === Qt.Key_Left || e.key === Qt.Key_H) ov.selected = Math.max(1, ov.selected - 1);
                    else if (e.key === Qt.Key_Down || e.key === Qt.Key_J) ov.selected = Math.min(n, ov.selected + c);
                    else if (e.key === Qt.Key_Up || e.key === Qt.Key_K) ov.selected = Math.max(1, ov.selected - c);
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) ov.go(ov.selected);
                    else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) ov.go(e.key - Qt.Key_0);
                    else return;
                    e.accepted = true;
                }

                readonly property real cardW: Math.min(420, (width - 160 - (ov.columns - 1) * Theme.spacingXL) / ov.columns)
                readonly property real cardH: cardW * ov.monH / ov.monW

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Theme.spacingXL
                    opacity: host.shown ? 1 : 0
                    scale: host.shown ? 1 : 0.92
                    Behavior on opacity { EffectAnim {} }
                    Behavior on scale { Anim { duration: Theme.durPanel } }

                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Workspaces"
                        font.pixelSize: Theme.fontSizeHeadline
                        font.weight: Font.Medium
                        color: Theme.surfaceText
                    }

                    GridLayout {
                        columns: ov.columns
                        columnSpacing: Theme.spacingXL
                        rowSpacing: Theme.spacingXL

                        Repeater {
                            model: ov.count
                            ColumnLayout {
                                id: wsCol
                                required property int index
                                readonly property int wsId: index + 1
                                readonly property bool isFocused: Hyprland.focusedWorkspace?.id === wsId
                                readonly property bool isSelected: ov.selected === wsId
                                readonly property var windows: Hyprland.toplevels.values.filter(t => t.workspace?.id === wsId)
                                spacing: Theme.spacingS

                                Rectangle {
                                    id: card
                                    implicitWidth: area.cardW
                                    implicitHeight: area.cardH
                                    radius: Theme.radiusL
                                    color: Theme.withAlpha(Theme.surfaceContainer, 0.85)
                                    border.width: drop.containsDrag ? 3 : wsCol.isSelected || wsCol.isFocused ? 2 : 1
                                    border.color: drop.containsDrag ? Theme.tertiary : wsCol.isSelected ? Theme.primary : wsCol.isFocused ? Theme.secondary : Theme.outlineVariant
                                    clip: true
                                    Behavior on border.color { ColorAnim {} }

                                    // wallpaper thumbnail
                                    Image {
                                        anchors.fill: parent
                                        source: Paths.url(Wallpaper.current)
                                        fillMode: Image.PreserveAspectCrop
                                        sourceSize: Qt.size(card.width, card.height)
                                        opacity: 0.55
                                        asynchronous: true
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onEntered: ov.selected = wsCol.wsId
                                        onClicked: ov.go(wsCol.wsId)
                                    }
                                    DropArea {
                                        id: drop
                                        anchors.fill: parent
                                        keys: ["jollof-window"]
                                        onDropped: d => Hypr.moveWindowToWorkspace(d.source.address, wsCol.wsId)
                                    }

                                    Repeater {
                                        model: wsCol.windows
                                        Item {
                                            id: win
                                            required property var modelData
                                            readonly property var ipc: modelData.lastIpcObject ?? {}
                                            readonly property real sx: card.width / ov.monW
                                            readonly property string address: modelData.address
                                            readonly property var entry: DesktopEntries.heuristicLookup(ipc.class ?? "")
                                            x: ((ipc.at?.[0] ?? 0) - (ov.monitor?.x ?? 0)) * sx
                                            y: ((ipc.at?.[1] ?? 0) - (ov.monitor?.y ?? 0)) * sx
                                            width: Math.max(24, (ipc.size?.[0] ?? 200) * sx)
                                            height: Math.max(18, (ipc.size?.[1] ?? 120) * sx)
                                            z: dragArea.drag.active ? 10 : 1
                                            Drag.active: dragArea.drag.active
                                            Drag.keys: ["jollof-window"]
                                            Drag.source: win
                                            Drag.hotSpot.x: width / 2
                                            Drag.hotSpot.y: height / 2

                                            ClippingRectangle {
                                                anchors.fill: parent
                                                radius: Theme.radiusS
                                                color: Theme.surfaceContainerHigh
                                                border.width: dragArea.containsMouse ? 2 : 0
                                                border.color: Theme.primary
                                                ScreencopyView {
                                                    anchors.fill: parent
                                                    captureSource: host.shown ? win.modelData.wayland : null
                                                    live: true
                                                    paintCursor: false
                                                }
                                            }
                                            IconImage {
                                                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: -10 }
                                                implicitSize: Math.min(32, Math.max(18, parent.height * 0.3))
                                                source: win.entry?.icon ? Quickshell.iconPath(win.entry.icon, true) : ""
                                                visible: source !== ""
                                            }
                                            MouseArea {
                                                id: dragArea
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                                cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                                drag.target: win
                                                onEntered: ov.selected = wsCol.wsId
                                                onClicked: e => {
                                                    if (e.button === Qt.MiddleButton) Hypr.closeWindow(win.address);
                                                    else { host.open = false; Hypr.focusWindow(win.address); }
                                                }
                                                onReleased: {
                                                    if (drag.active) win.Drag.drop();
                                                    Hyprland.refreshToplevels();
                                                }
                                            }
                                        }
                                    }
                                }
                                RowLayout {
                                    Layout.alignment: Qt.AlignHCenter
                                    spacing: Theme.spacingXS
                                    Rectangle {
                                        implicitWidth: 22; implicitHeight: 22; radius: 11
                                        color: wsCol.isFocused ? Theme.primary : Theme.surfaceContainerHighest
                                        Label { anchors.centerIn: parent; text: wsCol.wsId; font.pixelSize: Theme.fontSizeSmall; font.weight: Font.Bold; color: wsCol.isFocused ? Theme.primaryText : Theme.surfaceText }
                                    }
                                    Label {
                                        text: wsCol.windows.length === 0 ? "Empty" : wsCol.windows.length + (wsCol.windows.length === 1 ? " window" : " windows")
                                        color: Theme.surfaceText
                                        opacity: 0.8
                                        font.pixelSize: Theme.fontSizeSmall
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "overview"
        function toggle(): void { host.toggle(); }
    }
    Connections {
        target: Panels
        function onRequested(name) { if (name === "overview") host.toggle(); }
    }
}
