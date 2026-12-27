// Hosts a popout panel in a full-screen overlay layer on the focused monitor.
// The window is created on open and destroyed after the close animation, because
// Hyprland grants a layer keyboard focus when it maps. Clicking outside the panel or
// pressing Escape closes it. Content positions itself inside the full-screen area and
// keys its animations off `host.shown`.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common

Scope {
    id: host
    property bool open: false
    property string namespace: "jollof-panel"
    property real scrimOpacity: 0
    property Component content
    property bool shown: false
    readonly property var screen: Quickshell.screens.find(s => Hyprland.monitorFor(s)?.focused) ?? Quickshell.screens[0]

    function toggle() { open = !open; }

    property bool loaded: false
    onOpenChanged: open ? (loaded = true) : unload.restart()
    Timer { id: unload; interval: Theme.durPanel + 140; onTriggered: if (!host.open) host.loaded = false }

    LazyLoader {
        active: host.loaded
        PanelWindow {
            id: win
            screen: host.screen
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: host.namespace
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            Component.onCompleted: Qt.callLater(() => host.shown = Qt.binding(() => host.open))
            Component.onDestruction: host.shown = false

            Rectangle {
                anchors.fill: parent
                color: Theme.scrim
                opacity: host.shown ? host.scrimOpacity : 0
                Behavior on opacity { EffectAnim {} }
            }
            MouseArea { anchors.fill: parent; onClicked: host.open = false }
            Loader {
                anchors.fill: parent
                sourceComponent: host.content
                focus: true
                Keys.onEscapePressed: host.open = false
            }
        }
    }
}
