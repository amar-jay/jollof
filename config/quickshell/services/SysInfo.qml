// Live system stats streamed from `jollof sysinfo` (JSON lines).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property real cpu: 0
    property var cores: []
    property real mem: 0
    property real memUsed: 0
    property real memTotal: 0
    property real swap: 0
    property real disk: 0
    property real temp: 0
    property real netRx: 0
    property real netTx: 0
    property real uptime: 0
    property var cpuHistory: []     // last 40 samples, for sparklines
    property bool available: false

    function bytes(n) {
        const u = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (n >= 1024 && i < u.length - 1) { n /= 1024; i++; }
        return (i === 0 ? n.toFixed(0) : n.toFixed(1)) + " " + u[i];
    }
    function duration(s) {
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
        return (d ? d + "d " : "") + (h ? h + "h " : "") + m + "m";
    }

    Process {
        id: proc
        running: true
        command: ["jollof", "sysinfo", "-interval", "2s"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const s = JSON.parse(line);
                    root.cpu = s.cpu; root.cores = s.cores ?? [];
                    root.mem = s.mem.pct; root.memUsed = s.mem.used; root.memTotal = s.mem.total;
                    root.swap = s.swap.pct; root.disk = s.disk.pct; root.temp = s.temp;
                    root.netRx = s.netRx; root.netTx = s.netTx; root.uptime = s.uptime;
                    root.cpuHistory = root.cpuHistory.concat([s.cpu]).slice(-40);
                    root.available = true;
                } catch (e) {}
            }
        }
        // restart if jollof exits (e.g. upgraded binary)
        onExited: restart.start()
    }
    Timer { id: restart; interval: 5000; onTriggered: proc.running = true }
}
