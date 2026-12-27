// Default PipeWire sink: icon + percentage. Scroll to change, click to mute.
import QtQuick
import Quickshell.Services.Pipewire
import qs.common

Pill {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink?.audio ?? null
    readonly property real volume: audio?.volume ?? 0
    readonly property bool muted: audio?.muted ?? false

    visible: !!audio
    onClicked: m => m.button === Qt.RightButton ? Panels.toggle("controlcenter") : (audio && (audio.muted = !audio.muted))
    onScrolled: d => {
        if (!audio) return;
        audio.volume = Math.max(0, Math.min(1.5, volume + (d > 0 ? 0.05 : -0.05)));
    }

    PwObjectTracker { objects: [root.sink] }

    Icon {
        name: root.muted ? "volume_off" : root.volume === 0 ? "volume_mute" : root.volume < 0.5 ? "volume_down" : "volume_up"
        color: root.muted ? Theme.surfaceVariantText : Theme.primary
        filled: true
    }
    Label {
        text: Math.round(root.volume * 100) + "%"
        color: root.muted ? Theme.surfaceVariantText : Theme.surfaceText
        font.features: ({ "tnum": 1 })
    }
}
