// One OSD pill for volume, microphone and brightness changes.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.services

Scope {
    id: root
    property string kind: "volume"     // volume | mic | brightness
    property bool armed: false         // ignore values reported at startup
    property bool shown: false
    property bool loaded: false

    readonly property real value: kind === "brightness" ? Brightness.value : kind === "mic" ? Audio.micVolume : Audio.volume
    readonly property bool muted: kind === "mic" ? Audio.micMuted : kind === "volume" ? Audio.muted : false
    readonly property string glyph: kind === "brightness" ? (value < 0.3 ? "brightness_low" : value < 0.7 ? "brightness_medium" : "brightness_high")
                                  : kind === "mic" ? (muted ? "mic_off" : "mic")
                                  : muted ? "volume_off" : value === 0 ? "volume_mute" : value < 0.5 ? "volume_down" : "volume_up"

    function show(k) {
        if (!armed) return;
        kind = k;
        loaded = true;
        shown = true;
        unload.stop();
        hide.restart();
    }
    Timer { running: true; interval: 2000; onTriggered: root.armed = true }
    Timer { id: hide; interval: 1500; onTriggered: { root.shown = false; unload.restart(); } }
    Timer { id: unload; interval: 400; onTriggered: root.loaded = false }

    Connections {
        target: Audio
        function onVolumeChanged() { root.show("volume"); }
        function onMutedChanged() { root.show("volume"); }
        function onMicKey() { root.show("mic"); }
        function onMicMutedChanged() { root.show("mic"); }
    }
    Connections {
        target: Brightness
        function onKey() { root.show("brightness"); }
    }

    LazyLoader {
        active: root.loaded
        PanelWindow {
            anchors.bottom: true
            margins.bottom: Settings.data.dock.enabled ? 110 : 64
            implicitWidth: 320
            implicitHeight: 60
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            mask: Region {}
            WlrLayershell.namespace: "jollof-osd"
            WlrLayershell.layer: WlrLayer.Overlay

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: Theme.glass(Theme.surfaceContainer)
                border.color: Theme.outlineVariant
                border.width: 1
                opacity: root.shown ? 1 : 0
                scale: root.shown ? 1 : 0.9
                Behavior on opacity { EffectAnim {} }
                Behavior on scale { Anim {} }

                RowLayout {
                    anchors { fill: parent; leftMargin: Theme.spacingL; rightMargin: Theme.spacingL }
                    spacing: Theme.spacingM
                    Rectangle {
                        implicitWidth: 36; implicitHeight: 36; radius: 18
                        color: root.muted ? Theme.surfaceContainerHighest : Theme.primaryContainer
                        Icon { anchors.centerIn: parent; name: root.glyph; size: 22; filled: true; color: root.muted ? Theme.outline : Theme.primaryContainerText }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 10
                        radius: 5
                        color: Theme.surfaceContainerHighest
                        Rectangle {
                            height: parent.height
                            radius: parent.radius
                            color: root.muted ? Theme.outline : Theme.primary
                            width: parent.width * Math.min(1, root.value)
                            Behavior on width { Anim {} }
                        }
                    }
                    Label {
                        text: Math.round(root.value * 100)
                        font.features: ({ "tnum": 1 })
                        font.weight: Font.DemiBold
                        Layout.preferredWidth: 30
                        horizontalAlignment: Text.AlignRight
                    }
                }
            }
        }
    }
}
