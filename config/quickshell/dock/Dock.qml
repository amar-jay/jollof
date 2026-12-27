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
    readonly property int iconSize: Settings.data.dock.iconSize ?? 44
    readonly property real scaleFactor: Settings.data.dock.magnification ?? 0.45   // extra size of the hovered icon
    readonly property bool showRunning: Settings.data.dock.showRunning ?? true
    property int falloff: 3            // how many neighbours grow with it
    property real damp: 1

    // Pinned apps first, then (optionally) open apps that aren't pinned, after a divider.
    // Each item: { entry, id, name, icon, pinned, windows: [HyprlandToplevel] }.
    function keysOf(e) { return [e.startupClass, e.id, e.name].filter(k => k).map(k => k.toLowerCase()); }
    readonly property var toplevels: Hyprland.toplevels.values.filter(t => (t.lastIpcObject?.class ?? "") !== "")
    readonly property var items: {
        const out = [], claimed = new Set();
        for (const id of pinned) {
            const e = DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id);
            if (!e) continue;
            const keys = keysOf(e);
            const wins = toplevels.filter(t => keys.includes(t.lastIpcObject.class.toLowerCase()));
            wins.forEach(t => claimed.add(t));
            out.push({ entry: e, id: id, name: e.name, icon: e.icon, pinned: true, windows: wins });
        }
        if (showRunning) {
            const byClass = {};
            for (const t of toplevels) {
                if (claimed.has(t)) continue;
                const cls = t.lastIpcObject.class;
                (byClass[cls] = byClass[cls] ?? []).push(t);
            }
            for (const cls in byClass) {
                const e = DesktopEntries.heuristicLookup(cls);
                out.push({ entry: e, id: e?.id ?? cls, name: e?.name ?? cls, icon: e?.icon ?? "", pinned: false, windows: byClass[cls] });
            }
        }
        if (out.length === 0)   // nothing pinned or open yet: offer a few apps
            return DesktopEntries.applications.values.filter(e => !e.noDisplay && e.icon).slice(0, 8)
                .map(e => ({ entry: e, id: e.id, name: e.name, icon: e.icon, pinned: false, windows: [] }));
        return out;
    }
    readonly property int firstUnpinned: items.findIndex(i => !i.pinned)

    // A toplevel's lastIpcObject (class, ...) is only filled in by refreshToplevels(), so refresh
    // on window events (debounced) to keep running dots and open apps current.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["openwindow", "closewindow", "movewindow", "windowtitle"].includes(event.name)) refresh.restart();
        }
    }
    Timer { id: refresh; interval: 150; onTriggered: Hyprland.refreshToplevels() }
    Component.onCompleted: Hyprland.refreshToplevels()

    // click: focus the app's window (cycling through several), or launch it
    function activate(it) {
        if (it.windows.length) {
            const i = it.windows.indexOf(Hyprland.activeToplevel);
            Hypr.focusWindow(it.windows[(i + 1) % it.windows.length].address);
        } else if (it.entry) {
            Hypr.launch(it.entry);
        }
    }
    function togglePin(it) {
        if (!it.entry) return;
        Settings.data.dock.pinned = it.pinned ? pinned.filter(x => x !== it.id) : pinned.concat([it.entry.id]);
    }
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
        color: Theme.glass(Theme.surface)
        border.color: Theme.outlineVariant
        border.width: 1

        Row {
            id: row
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.spacingS
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.spacingXS

            Repeater {
                model: dock.items

                Item {
                    id: item
                    required property var modelData
                    required property int index
                    readonly property real size: dock.iconSize * (1 + dock.magnify(index))
                    readonly property int count: modelData.windows.length
                    readonly property bool running: count > 0
                    readonly property real gap: index === dock.firstUnpinned && index > 0 ? 14 : 0   // pinned | open divider

                    width: size + gap
                    height: dock.iconSize
                    Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

                    Rectangle {   // divider between pinned and open-but-unpinned apps
                        visible: item.gap > 0
                        x: item.gap / 2 - 1
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2; height: dock.iconSize * 0.6; radius: 1
                        color: Theme.outlineVariant
                    }

                    Image {
                        id: img
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.horizontalCenterOffset: item.gap / 2
                        width: item.size * (mouse.pressed ? 0.9 : 1)
                        height: width
                        sourceSize: Qt.size(128, 128)
                        source: Quickshell.iconPath(item.modelData.icon || "application-x-executable", "application-x-executable")
                        smooth: true
                        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                    }

                    Rectangle {   // running indicator (wider with several windows)
                        anchors.top: parent.bottom
                        anchors.topMargin: 2
                        anchors.horizontalCenter: img.horizontalCenter
                        width: item.count > 1 ? 20 : item.running ? 10 : 0
                        height: 3
                        radius: 1.5
                        color: Theme.primary
                        Behavior on width { Anim {} }
                    }

                    Rectangle {   // hover label (replaces the ToolTip popup)
                        anchors.bottom: img.top
                        anchors.bottomMargin: Theme.spacingS
                        anchors.horizontalCenter: img.horizontalCenter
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
                            text: item.modelData.name + (item.count > 1 ? `  (${item.count})` : "")
                            font.pixelSize: Theme.fontSizeSmall
                        }
                    }

                    MouseArea {
                        // left: focus/launch · middle: new window · right: pin / unpin
                        id: mouse
                        anchors.fill: parent
                        anchors.leftMargin: item.gap
                        anchors.topMargin: -(item.size - dock.iconSize)
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        onEntered: dock.current = item.index
                        onExited: if (dock.current === item.index) dock.current = -1
                        onClicked: m => {
                            if (m.button === Qt.RightButton) dock.togglePin(item.modelData);
                            else if (m.button === Qt.MiddleButton) Hypr.launch(item.modelData.entry);
                            else dock.activate(item.modelData);
                        }
                    }
                }
            }
        }
    }
}
