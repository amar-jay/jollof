// PipeWire output/input helpers + IPC for media keys.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Singleton {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var sources: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio && !(n.name ?? "").endsWith(".monitor"))
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && n.audio && n.isSink)

    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property real micVolume: source?.audio?.volume ?? 0
    readonly property bool micMuted: source?.audio?.muted ?? false

    signal volumeKey      // a key/IPC change happened (drives the OSD)
    signal micKey

    PwObjectTracker { objects: [root.sink, root.source].concat(root.sinks, root.sources, root.streams) }

    function name(node) { return node?.description || node?.nickname || node?.name || "Unknown"; }
    function setVolume(v) { if (sink?.audio) { sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(1.5, v)); } }
    function toggleMute() { if (sink?.audio) sink.audio.muted = !sink.audio.muted; }
    function setMic(v) { if (source?.audio) { source.audio.muted = false; source.audio.volume = Math.max(0, Math.min(1.5, v)); } }
    function toggleMic() { if (source?.audio) source.audio.muted = !source.audio.muted; }
    function setDefaultSink(node) { Pipewire.preferredDefaultAudioSink = node; }
    function setDefaultSource(node) { Pipewire.preferredDefaultAudioSource = node; }

    IpcHandler {
        target: "audio"
        function up(): void { root.setVolume(root.volume + 0.05); root.volumeKey(); }
        function down(): void { root.setVolume(root.volume - 0.05); root.volumeKey(); }
        function mute(): void { root.toggleMute(); root.volumeKey(); }
        function micMute(): void { root.toggleMic(); root.micKey(); }
        function get(): string { return Math.round(root.volume * 100) + (root.muted ? " muted" : ""); }
    }
}
