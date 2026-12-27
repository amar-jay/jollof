// Magnifying app dock. Ported from crawraps/widgets-collection (MIT, careem): the
// falloff/scale/damp magnification model and OutBack bounce come from its Dock/DockItem;
// restyled with our Theme, plus running-app dots and a hover label.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.common
import qs.services

PanelWindow {
    id: dock
    required property ShellScreen modelData
    screen: modelData

    // --- config (was configs/default.json in widgets-collection) ---
    readonly property var pinned: Settings.data.dock.pinned ?? []
    property int iconSize: 44
    property real scaleFactor: 0.45   // extra size of the hovered icon
    property int falloff: 3            // how many neighbours grow with it
    property real damp: 1

    readonly property var apps: {
        const all = DesktopEntries.applications.values;
        let list = pinned.map(id => DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id)).filter(e => e);
        if (list.length === 0)
            list = all.filter(e => !e.noDisplay && e.icon).slice(0, 8);
        return list;
    }
    readonly property var runningClasses: Hyprland.toplevels.values
        .map(t => (t.lastIpcObject?.class ?? "").toLowerCase()).filter(c => c)
    property int current: -1
    readonly property bool autoHide: Settings.data.dock.autoHide
    readonly property bool revealed: !autoHide || hover.hovered || current >= 0

    visible: Settings.data.dock.enabled
    anchors.bottom: true
    margins.bottom: dock.autoHide ? 0 : Theme.barGap   // with auto-hide the edge strip must touch the screen edge
    implicitWidth: tray.width + iconSize * 2
    implicitHeight: iconSize * (1 + scaleFactor) + Theme.spacingS * 2 + 30   // room for magnify + label
    color: "transparent"
    // only the tray (or, while hidden, a thin strip at the edge) takes input
    mask: Region { item: dock.revealed ? tray : edge }
    exclusiveZone: autoHide ? 0 : iconSize + Theme.spacingS * 2 + Theme.barGap
    WlrLayershell.namespace: "jollof-dock"

    // widgets-collection's DockItem.pseudoScale, unchanged in behaviour
    function magnify(index) {
        if (current === -1) return 0;
        let diff = Math.max(0, falloff - Math.abs(index - current));
        const d = falloff - Math.max(1, diff);
        let sc = scaleFactor;
        if (d) sc /= d * damp;
        return diff / falloff * sc;
    }

    HoverHandler { id: hover }
    Item {
        id: edge
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: tray.width
        height: 6
    }

    Rectangle {
        id: tray
        anchors.bottom: parent.bottom
        anchors.bottomMargin: !dock.revealed ? -(height + 4) : dock.autoHide ? Theme.barGap : 0
        Behavior on anchors.bottomMargin { Anim { duration: Theme.durDefaultSpatial } }
        anchors.horizontalCenter: parent.horizontalCenter
        width: row.width + Theme.spacingS * 2
        height: dock.iconSize + Theme.spacingS * 2
        radius: Theme.radiusXL
        color: Theme.withAlpha(Theme.surface, Theme.panelAlpha)
        border.color: Theme.outlineVariant
        border.width: 1

        Row {
            id: row
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.spacingS
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.spacingXS

            Repeater {
                model: dock.apps

                Item {
                    id: item
                    required property var modelData
                    required property int index
                    readonly property real size: dock.iconSize * (1 + dock.magnify(index))
                    readonly property bool running: {
                        const e = modelData;
                        const keys = [e.startupClass, e.id, e.name].filter(k => k).map(k => k.toLowerCase());
                        return dock.runningClasses.some(c => keys.includes(c));
                    }

                    width: size
                    height: dock.iconSize
                    Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

                    Image {
                        id: img
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: item.size * (mouse.pressed ? 0.9 : 1)
                        height: width
                        sourceSize: Qt.size(128, 128)
                        source: Quickshell.iconPath(item.modelData.icon, "application-x-executable")
                        smooth: true
                        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                    }

                    Rectangle {   // running indicator
                        anchors.top: parent.bottom
                        anchors.topMargin: 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: item.running ? 12 : 0
                        height: 3
                        radius: 1.5
                        color: Theme.primary
                        Behavior on width { Anim {} }
                    }

                    Rectangle {   // hover label (replaces the ToolTip popup)
                        anchors.bottom: img.top
                        anchors.bottomMargin: Theme.spacingS
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: label.implicitWidth + Theme.spacingM * 2
                        height: 24
                        radius: height / 2
                        color: Theme.surfaceContainerHighest
                        opacity: mouse.containsMouse ? 1 : 0
                        visible: opacity > 0
                        Behavior on opacity { EffectAnim {} }
                        Label {
                            id: label
                            anchors.centerIn: parent
                            text: item.modelData.name
                            font.pixelSize: Theme.fontSizeSmall
                        }
                    }

                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        anchors.topMargin: -(item.size - dock.iconSize)
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: dock.current = item.index
                        onExited: if (dock.current === item.index) dock.current = -1
                        onClicked: Hypr.launch(item.modelData)
                    }
                }
            }
        }
    }
}
