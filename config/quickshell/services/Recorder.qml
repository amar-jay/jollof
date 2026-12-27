// Screen recording with wf-recorder: full screen (focused monitor) or a slurp region,
// optional desktop audio. Saves to ~/Videos/Recordings and notifies with Open/Show folder.
// IPC: qs ipc call recorder toggle | screen | region | stop
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root
    readonly property bool recording: proc.running
    property string file: ""
    property real startedAt: 0
    property int elapsed: 0
    property bool withAudio: false

    function start(mode, audio) {
        if (recording) return;
        withAudio = audio ?? false;
        if (mode === "region") { regionPick.running = true; return; }
        const mon = Hyprland.focusedMonitor?.name ?? "";
        begin(mon ? ["-o", mon] : []);
    }
    function begin(target) {
        file = Paths.recordings + "/Recording_" + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss") + ".mp4";
        proc.command = ["sh", "-c", 'mkdir -p "$(dirname "$1")" && shift && exec wf-recorder "$@"', "sh", file]
            .concat(target, withAudio ? ["--audio"] : [], ["-f", file]);
        proc.running = true;
        startedAt = Date.now();
        elapsed = 0;
    }
    function stop() { if (recording) proc.signal(2); }   // SIGINT lets wf-recorder finalise the file
    function toggle() { recording ? stop() : start("screen", false); }
    function fmt(s) { return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0"); }

    Process {
        id: regionPick
        command: ["slurp", "-d"]
        stdout: StdioCollector { onStreamFinished: { const g = text.trim(); if (g) root.begin(["-g", g]); } }
    }
    Process {
        id: proc
        onExited: code => {
            Quickshell.execDetached(["sh", "-c",
                'test -s "$1" || exit 0; a=$(notify-send -a "Screen recorder" -i video-x-generic -A open=Open -A folder="Show folder" "Recording saved" "$(basename "$1")"); case "$a" in open) xdg-open "$1";; folder) xdg-open "$(dirname "$1")";; esac',
                "sh", root.file]);
        }
    }
    Timer {
        running: root.recording
        interval: 1000
        repeat: true
        onTriggered: root.elapsed = Math.floor((Date.now() - root.startedAt) / 1000)
    }

    IpcHandler {
        target: "recorder"
        function toggle(): void { root.toggle(); }
        function screen(): void { root.start("screen", false); }
        function screenAudio(): void { root.start("screen", true); }
        function region(): void { root.start("region", false); }
        function stop(): void { root.stop(); }
        function status(): string { return root.recording ? "recording " + root.fmt(root.elapsed) + " " + root.file : "idle"; }
    }
}
