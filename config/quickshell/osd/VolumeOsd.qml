// Volume OSD: a pill near the bottom edge whenever the default sink's volume/mute changes.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import qs.common

Scope {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink?.audio ?? null
    property bool armed: false   // ignore the initial values reported at startup
    property bool shown: false
    property bool loaded: false  // stays true briefly after hiding so the fade-out can play

    PwObjectTracker { objects: [root.sink] }

    Timer { running: true; interval: 1500; onTriggered: root.armed = true }
    Timer { id: hide; interval: 1400; onTriggered: { root.shown = false; unload.restart(); } }
    Timer { id: unload; interval: 400; onTriggered: root.loaded = false }

    function poke() {
        if (!armed) return;
        loaded = true;
        shown = true;
        unload.stop();
        hide.restart();
    }

    Connections {
        target: root.audio
        function onVolumeChanged() { root.poke(); }
        function onMutedChanged() { root.poke(); }
    }

    LazyLoader {
        active: root.loaded

        PanelWindow {
            anchors.bottom: true
            margins.bottom: 96
            implicitWidth: 300
            implicitHeight: 56
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            mask: Region {}   // click-through
            WlrLayershell.namespace: "jollof-osd"
            WlrLayershell.layer: WlrLayer.Overlay

            Rectangle {
                id: osdPill
                anchors.fill: parent
                radius: height / 2
                color: Theme.surfaceContainer
                border.color: Theme.outlineVariant
                border.width: 1
                opacity: root.shown ? 1 : 0
                scale: root.shown ? 1 : 0.9
                Behavior on opacity { EffectAnim {} }
                Behavior on scale { Anim {} }

                RowLayout {
                    anchors { fill: parent; leftMargin: Theme.spacingL; rightMargin: Theme.spacingL }
                    spacing: Theme.spacingM

                    Icon {
                        readonly property real v: root.audio?.volume ?? 0
                        name: (root.audio?.muted ?? false) ? "volume_off" : v < 0.5 ? "volume_down" : "volume_up"
                        color: Theme.primary
                        size: 24
                        filled: true
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 8
                        radius: 4
                        color: Theme.surfaceContainerHighest
                        Rectangle {
                            height: parent.height
                            radius: parent.radius
                            color: (root.audio?.muted ?? false) ? Theme.outline : Theme.primary
                            width: parent.width * Math.min(1, root.audio?.volume ?? 0)
                            Behavior on width { Anim {} }
                        }
                    }
                    Label {
                        text: Math.round((root.audio?.volume ?? 0) * 100)
                        font.features: ({ "tnum": 1 })
                        Layout.preferredWidth: 28
                        horizontalAlignment: Text.AlignRight
                    }
                }
            }
        }
    }
}
