// Wallpaper layer: cross-fade + slow zoom on change, parallax drift with the focused
// workspace (Android-style), and an optional desktop clock.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common
import qs.services

PanelWindow {
    id: win
    required property ShellScreen modelData
    screen: modelData

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.surfaceContainerLowest
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "jollof-wallpaper"

    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property int wsId: monitor?.activeWorkspace?.id ?? 1
    readonly property real overscan: Settings.data.parallax ? 1.07 : 1
    // workspaces 1..10 map to the full overscan travel
    readonly property real drift: Math.max(0, Math.min(1, (wsId - 1) / 9))

    property string shown: ""
    property bool frontIsA: true

    function load(path) {
        if (!path || path === shown) return;
        const back = frontIsA ? imgB : imgA;
        const url = Paths.url(path);
        shown = path;
        // Switching back to the image the hidden layer still holds changes nothing, so no
        // statusChanged fires: swap to it directly instead of waiting for a load.
        if (back.source.toString() === url && back.status === Image.Ready)
            frontIsA = (back === imgA);
        else
            back.source = url;
    }
    Component.onCompleted: load(Wallpaper.current)
    Connections {
        target: Wallpaper
        function onCurrentChanged() { win.load(Wallpaper.current); }
    }

    Item {
        id: stage
        width: win.width * win.overscan
        height: win.height * win.overscan
        x: -(width - win.width) * win.drift
        y: -(height - win.height) / 2
        Behavior on x { NumberAnimation { duration: 900 * Theme.motion; easing.type: Easing.OutCubic } }

        component WallImage: Image {
            id: img
            readonly property bool front: (win.frontIsA ? imgA : imgB) === img
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            sourceSize: Qt.size(stage.width, stage.height)
            opacity: front ? 1 : 0
            scale: front ? 1 : 1.06
            z: front ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 800 * Theme.motion; easing.type: Easing.InOutQuad } }
            Behavior on scale { NumberAnimation { duration: 1400 * Theme.motion; easing.type: Easing.OutCubic } }
            onStatusChanged: {
                // the newly loaded back image becomes the front once decoded
                if (status === Image.Ready && !front && source !== "")
                    win.frontIsA = (img === imgA);
            }
        }
        WallImage { id: imgA }
        WallImage { id: imgB }
    }

    // ---- desktop clock -------------------------------------------------------
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Item {
        id: deskClock
        visible: Settings.data.desktop.clock
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 64
        anchors.bottomMargin: Settings.data.dock.enabled ? 120 : 64
        width: col.implicitWidth
        height: col.implicitHeight

        Column {
            id: col
            spacing: -6
            Text {
                text: Qt.formatDateTime(clock.date, Settings.data.bar.use24h ? "HH:mm" : "h:mm")
                color: Theme.primaryContainerText
                font.family: Theme.font
                font.pixelSize: 112
                font.weight: Font.Light
                font.features: ({ "tnum": 1 })
            }
            Text {
                leftPadding: 6
                text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
                color: Theme.primaryContainerText
                opacity: 0.85
                font.family: Theme.font
                font.pixelSize: 26
                font.weight: Font.Medium
            }
        }
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theme.withAlpha("black", 0.55)
            shadowBlur: 0.8
            shadowVerticalOffset: 3
        }
    }
}
