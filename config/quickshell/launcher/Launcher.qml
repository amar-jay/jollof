// App launcher + command palette.
//   (none) apps, inline calculator, actions, web fallback
//   =  calculator (qalc)     >  run a command (Ctrl+Enter: in a terminal)
//   ;  clipboard history     :  emoji (copies and types it)
//   /  open windows          ?  web search
//   !  session & shell actions
// IPC: qs ipc call launcher toggle | open [prefix] | close
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common
import qs.services
import "Fuzzy.js" as Fuzzy

Scope {
    id: root

    property bool open: false
    property string query: ""
    property var results: []
    property int current: 0
    property string calcResult: ""
    property string calcFor: ""
    property var clipItems: []
    property bool clipLoaded: false

    readonly property var modes: [
        { id: "all", prefix: "", label: "All", glyph: "apps" },
        { id: "clipboard", prefix: ";", label: "Clipboard", glyph: "content_paste" },
        { id: "emoji", prefix: ":", label: "Emoji", glyph: "mood" },
        { id: "windows", prefix: "/", label: "Windows", glyph: "select_window" },
        { id: "calc", prefix: "=", label: "Calculate", glyph: "calculate" },
        { id: "command", prefix: ">", label: "Run", glyph: "terminal" },
        { id: "web", prefix: "?", label: "Web", glyph: "travel_explore" },
        { id: "actions", prefix: "!", label: "Actions", glyph: "bolt" }
    ]
    readonly property var mode: modes.find(m => m.prefix !== "" && query.startsWith(m.prefix)) ?? modes[0]
    readonly property string term: (mode.prefix ? query.slice(mode.prefix.length) : query).trim()

    readonly property var actions: [
        { id: "lock", title: "Lock screen", glyph: "lock", keys: "lock screen secure" },
        { id: "logout", title: "Log out", glyph: "logout", keys: "logout exit quit session" },
        { id: "suspend", title: "Suspend", glyph: "bedtime", keys: "suspend sleep" },
        { id: "reboot", title: "Restart", glyph: "restart_alt", keys: "reboot restart" },
        { id: "poweroff", title: "Shut down", glyph: "power_settings_new", keys: "shutdown poweroff power off" },
        { id: "darkmode", title: "Toggle dark / light mode", glyph: "dark_mode", keys: "theme dark light mode" },
        { id: "wallpaper", title: "Random wallpaper", glyph: "wallpaper", keys: "wallpaper background random" },
        { id: "wallgen", title: "Generate new wallpapers", glyph: "auto_awesome", keys: "wallpaper generate procedural new" },
        { id: "shot-region", title: "Screenshot region", glyph: "screenshot_region", keys: "screenshot capture region area" },
        { id: "shot-screen", title: "Screenshot screen", glyph: "screenshot_monitor", keys: "screenshot capture screen monitor" },
        { id: "rec-screen", title: "Record screen", glyph: "screen_record", keys: "record video screen capture recording" },
        { id: "rec-region", title: "Record region", glyph: "screen_record", keys: "record video region area recording" },
        { id: "rec-stop", title: "Stop recording", glyph: "stop_circle", keys: "stop recording video" },
        { id: "overview", title: "Workspace overview", glyph: "grid_view", keys: "overview expose workspaces windows" },
        { id: "picker", title: "Pick a colour", glyph: "colorize", keys: "color colour picker eyedropper hyprpicker" },
        { id: "dnd", title: "Toggle Do Not Disturb", glyph: "notifications_off", keys: "dnd do not disturb notifications silence" },
        { id: "nightlight", title: "Toggle night light", glyph: "nightlight", keys: "night light blue filter warm hyprsunset" },
        { id: "clipclear", title: "Clear clipboard history", glyph: "delete_sweep", keys: "clipboard clear history wipe" },
        { id: "settings", title: "Settings", glyph: "settings", keys: "settings preferences config" }
    ]

    // ------------------------------------------------------------------ open/close
    function toggle() { open ? close() : show(""); }
    function show(prefix) {
        query = prefix ?? "";
        open = true;
        clipLoaded = false;
        refresh();
    }
    function close() { open = false; }
    function setMode(id) {
        const m = modes.find(x => x.id === id);
        if (m) query = m.prefix + term;
    }
    function cycleMode(dir) {
        const i = modes.indexOf(mode);
        setMode(modes[(i + dir + modes.length) % modes.length].id);
    }

    // Deferred: dependent bindings (mode, term) update after this handler runs.
    onQueryChanged: Qt.callLater(queryUpdated)
    function queryUpdated() {
        current = 0;
        if (mode.id === "clipboard" && !clipLoaded) loadClipboard();
        if (mode.id === "calc" || (mode.id === "all" && Fuzzy.looksLikeMath(term))) calcTimer.restart();
        refresh();
    }
    // A fresh layer surface per open: Hyprland grants exclusive keyboard focus on map, and a
    // re-shown surface would not get it back. Kept alive until the close animation ends.
    property bool loaded: false
    onOpenChanged: open ? (loaded = true) : unloadTimer.restart()
    Timer { id: unloadTimer; interval: Theme.durPanel + 80; onTriggered: if (!root.open) root.loaded = false }

    // ------------------------------------------------------------------ results
    function appResults(limit) {
        const apps = DesktopEntries.applications.values.filter(a => !a.noDisplay);
        const counts = stats.counts ?? {};
        const scored = [];
        for (const a of apps) {
            const freq = counts["app:" + a.id] ?? 0;
            let s = term ? Fuzzy.best(term, [[a.name, 1], [a.genericName, 0.6], [(a.keywords ?? []).join(" "), 0.5], [a.id, 0.45], [a.comment, 0.25]]) : 1;
            if (s < 0) continue;
            s += Math.log2(1 + freq) * (term ? 40 : 100);
            scored.push({ kind: "app", entry: a, title: a.name, subtitle: a.comment || a.genericName || "", icon: a.icon, glyph: "apps", hint: freq ? "" : "", score: s });
        }
        scored.sort((x, y) => y.score - x.score || x.title.localeCompare(y.title));
        return scored.slice(0, limit);
    }
    function actionResults(limit) {
        return actions.map((a, i) => ({ kind: "action", id: a.id, title: a.title, glyph: a.glyph, subtitle: "", hint: "Action", order: i,
                                        score: term ? Fuzzy.best(term, [[a.title, 1], [a.keys, 0.7]]) : 1 }))
            .filter(a => a.score >= 0).sort((x, y) => y.score - x.score || x.order - y.order).slice(0, limit);
    }
    function refresh() {
        let r = [];
        switch (mode.id) {
        case "all":
            if (calcResult && calcFor === term && Fuzzy.looksLikeMath(term))
                r.push({ kind: "calc", title: calcResult, subtitle: term, glyph: "calculate", hint: "Copy" });
            r = r.concat(appResults(term ? 8 : 14));
            if (term) {
                r = r.concat(actionResults(3).filter(a => a.score > 300));
                r.push({ kind: "web", title: `Search the web for “${term}”`, subtitle: Settings.data.apps.searchUrl.replace("%s", "…"), glyph: "travel_explore", hint: "Web" });
            }
            break;
        case "calc":
            if (term)
                r.push({ kind: "calc", title: calcFor === term && calcResult ? calcResult : "…", subtitle: term, glyph: "calculate", hint: "Copy" });
            break;
        case "command":
            if (term) {
                r.push({ kind: "command", title: term, subtitle: "Run in the background", glyph: "terminal", hint: "⏎" });
                r.push({ kind: "command", terminal: true, title: term, subtitle: "Run in " + Settings.data.apps.terminal, glyph: "terminal", hint: "Ctrl ⏎" });
            }
            break;
        case "web":
            if (term) r.push({ kind: "web", title: term, subtitle: "Search the web", glyph: "travel_explore", hint: "Open" });
            break;
        case "actions":
            r = actionResults(actions.length);
            break;
        case "windows":
            for (const t of Hyprland.toplevels.values) {
                const cls = t.lastIpcObject?.class ?? "";
                const s = term ? Fuzzy.best(term, [[t.title, 1], [cls, 0.8]]) : 1;
                if (s < 0) continue;
                const entry = cls ? DesktopEntries.heuristicLookup(cls) : null;
                r.push({ kind: "window", address: t.address, title: t.title || cls, subtitle: cls, icon: entry?.icon ?? "", glyph: "select_window",
                         hint: "WS " + (t.workspace?.name ?? "?"), score: s });
            }
            r.sort((x, y) => y.score - x.score);
            break;
        case "clipboard":
            for (const line of clipItems) {
                const tab = line.indexOf("\t");
                const preview = tab >= 0 ? line.slice(tab + 1) : line;
                if (term && Fuzzy.score(term, preview) < 0) continue;
                const binary = preview.startsWith("[[ binary data");
                r.push({ kind: "clip", line: line, title: preview.replace(/\s+/g, " ").slice(0, 140), subtitle: binary ? "Image" : "",
                         glyph: binary ? "image" : "content_paste", hint: "" });
                if (r.length >= 60) break;
            }
            break;
        case "emoji":
            const scored = [];
            const all = emojiData.entries;
            for (let i = 0; i < all.length; i++) {
                const [e, name] = all[i];
                const s = term ? Fuzzy.score(term, name) : 1;
                if (s >= 0) scored.push({ kind: "emoji", emoji: e, title: name.replace(/\b\w/g, c => c.toUpperCase()), subtitle: "", score: s, order: i });
            }
            scored.sort((x, y) => y.score - x.score || x.order - y.order);
            r = scored.slice(0, 80);
            break;
        }
        results = r;
        current = Math.min(current, Math.max(0, r.length - 1));
    }

    // ------------------------------------------------------------------ activation
    function activate(r, alt) {
        if (!r) return;
        close();
        switch (r.kind) {
        case "app":
            bump("app:" + r.entry.id);
            Hypr.launch(r.entry);
            break;
        case "calc":
            Quickshell.execDetached(["wl-copy", "--", r.title]);
            break;
        case "command":
            if (r.terminal || alt) Quickshell.execDetached([Settings.data.apps.terminal, "-e", "sh", "-c", r.title + "; exec $SHELL"]);
            else Hypr.exec(r.title);
            break;
        case "web":
            Quickshell.execDetached(["xdg-open", Settings.data.apps.searchUrl.replace("%s", encodeURIComponent(term))]);
            break;
        case "window":
            Hypr.focusWindow(r.address);
            break;
        case "clip":
            Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist decode | wl-copy", "sh", r.line]);
            break;
        case "emoji":
            Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy; sleep 0.25; command -v wtype >/dev/null && wtype \"$1\"", "sh", r.emoji]);
            break;
        case "action":
            runAction(r.id);
            break;
        }
    }
    function runAction(id) {
        switch (id) {
        case "lock": Session.lock(); break;
        case "logout": Session.logout(); break;
        case "suspend": Session.suspend(); break;
        case "reboot": Session.reboot(); break;
        case "poweroff": Session.poweroff(); break;
        case "darkmode": Settings.data.themeMode = Settings.data.themeMode === "dark" ? "light" : "dark"; break;
        case "wallpaper": Wallpaper.random(); break;
        case "wallgen": Quickshell.execDetached(["sh", "-c", `jollof wallpaper gen -n 8 -seed $(date +%s) -dir ${Paths.shellQuote(Wallpaper.dir + "/jollof")} && qs ipc call wallpaper random`]); break;
        case "shot-region": Hypr.exec("sleep 0.3; jollof screenshot region"); break;
        case "shot-screen": Hypr.exec("sleep 0.3; jollof screenshot screen"); break;
        case "rec-screen": recTimer.mode = "screen"; recTimer.start(); break;
        case "rec-region": recTimer.mode = "region"; recTimer.start(); break;
        case "rec-stop": Recorder.stop(); break;
        case "overview": Panels.toggle("overview"); break;
        case "picker": Hypr.exec("sleep 0.3; hyprpicker -a -f hex && notify-send -a 'Colour picker' \"$(wl-paste)\" 'Copied to clipboard'"); break;
        case "dnd": Settings.data.notifications.dnd = !Settings.data.notifications.dnd; break;
        case "nightlight": Settings.data.nightLight.enabled = !Settings.data.nightLight.enabled; break;
        case "clipclear": Hypr.exec("cliphist wipe"); break;
        case "settings": Panels.toggle("settings"); break;
        }
    }

    Timer { id: recTimer; property string mode; interval: 400; onTriggered: Recorder.start(mode, false) }

    // ------------------------------------------------------------------ data sources
    function loadClipboard() {
        clipLoaded = true;
        clipProc.running = false;
        clipProc.running = true;
    }
    Process {
        id: clipProc
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: { root.clipItems = text.split("\n").filter(l => l); root.refresh(); }
        }
    }
    Timer {
        id: calcTimer
        interval: 120
        onTriggered: {
            if (!root.term) return;
            calcProc.expr = root.term;
            calcProc.running = false;
            calcProc.running = true;
        }
    }
    Process {
        id: calcProc
        property string expr
        command: ["qalc", "-t", "-m", "400", expr]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim().split("\n").pop() ?? "";
                if (out && !/error|warning/i.test(out)) {
                    root.calcResult = out;
                    root.calcFor = calcProc.expr;
                    root.refresh();
                }
            }
        }
    }
    FileView {
        id: emojiData
        path: Quickshell.shellPath("launcher/emoji.json")
        property var entries: []
        onLoaded: entries = JSON.parse(text())
    }
    // launch counts for frequency ranking
    FileView {
        path: Paths.launcherStats
        printErrors: false
        onAdapterUpdated: writeAdapter()
        onLoadFailed: writeAdapter()
        JsonAdapter {
            id: stats
            property var counts: ({})
        }
    }
    function bump(key) {
        const c = Object.assign({}, stats.counts);
        c[key] = (c[key] ?? 0) + 1;
        stats.counts = c;
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { root.toggle(); }
        function open(prefix: string): void { root.show(prefix); }
        function close(): void { root.close(); }
    }
    Connections {
        target: Panels
        function onRequested(name) { if (name === "launcher") root.toggle(); }
    }

    // ------------------------------------------------------------------ window
    LazyLoader {
    active: root.loaded
    PanelWindow {
        id: win
        // starts hidden, then follows root.open so the entrance animates
        property bool shown: false
        Component.onCompleted: Qt.callLater(() => shown = Qt.binding(() => root.open))
        screen: Quickshell.screens.find(s => Hyprland.monitorFor(s)?.focused) ?? Quickshell.screens[0]
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "jollof-launcher"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Rectangle {
            anchors.fill: parent
            color: Theme.scrim
            opacity: win.shown ? 0.4 : 0
            Behavior on opacity { EffectAnim {} }
            MouseArea { anchors.fill: parent; onClicked: root.close() }
        }

        Rectangle {
            id: panel
            width: Math.min(700, parent.width - 48)
            height: layout.implicitHeight + Theme.spacingL * 2
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.14
            radius: Theme.radiusXXL
            color: Theme.glass(Theme.surfaceContainer)
            border.color: Theme.outlineVariant
            border.width: 1
            opacity: win.shown ? 1 : 0
            scale: win.shown ? 1 : 0.94
            transformOrigin: Item.Top
            Behavior on opacity { EffectAnim {} }
            Behavior on scale { Anim { duration: Theme.durPanel } }
            Behavior on height { Anim {} }
            MouseArea { anchors.fill: parent }   // swallow clicks

            ColumnLayout {
                id: layout
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacingL }
                spacing: Theme.spacingM

                // search field
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 52
                    radius: height / 2
                    color: Theme.tile(Theme.surfaceContainerHighest)
                    RowLayout {
                        anchors { fill: parent; leftMargin: Theme.spacingL; rightMargin: Theme.spacingS }
                        spacing: Theme.spacingM
                        Icon { name: root.mode.id === "all" ? "search" : root.mode.glyph; color: Theme.primary; size: 22 }
                        TextInput {
                            id: input
                            Layout.fillWidth: true
                            text: root.query
                            onTextChanged: if (text !== root.query) root.query = text
                            color: Theme.surfaceText
                            selectionColor: Theme.primary
                            selectedTextColor: Theme.primaryText
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeLarge + 1
                            clip: true
                            focus: true
                            Component.onCompleted: forceActiveFocus()
                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: !input.text
                                text: "Search apps, or type  =  >  ;  :  /  ?  !"
                                color: Theme.surfaceVariantText
                                opacity: 0.7
                                font: input.font
                            }
                            Keys.onPressed: e => {
                                if (!root.open) { e.accepted = true; return; }
                                const ctrl = e.modifiers & Qt.ControlModifier;
                                if (e.key === Qt.Key_Escape) { root.close(); e.accepted = true; }
                                else if (e.key === Qt.Key_Down || (ctrl && (e.key === Qt.Key_J || e.key === Qt.Key_N))) { root.current = Math.min(root.current + 1, root.results.length - 1); e.accepted = true; }
                                else if (e.key === Qt.Key_Up || (ctrl && (e.key === Qt.Key_K || e.key === Qt.Key_P))) { root.current = Math.max(root.current - 1, 0); e.accepted = true; }
                                else if (e.key === Qt.Key_Tab) { root.cycleMode(1); e.accepted = true; }
                                else if (e.key === Qt.Key_Backtab) { root.cycleMode(-1); e.accepted = true; }
                                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { root.activate(root.results[root.current], ctrl); e.accepted = true; }
                                else if (e.key === Qt.Key_Delete && root.mode.id === "clipboard" && root.results[root.current]) {
                                    Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist delete", "sh", root.results[root.current].line]);
                                    root.clipItems = root.clipItems.filter(l => l !== root.results[root.current].line);
                                    root.refresh();
                                    e.accepted = true;
                                }
                            }
                        }
                        Label {
                            visible: root.results.length > 0
                            text: root.results.length
                            color: Theme.surfaceVariantText
                            font.pixelSize: Theme.fontSizeSmall
                            Layout.rightMargin: Theme.spacingS
                        }
                    }
                }

                // mode chips
                Flow {
                    Layout.fillWidth: true
                    spacing: Theme.spacingXS
                    Repeater {
                        model: root.modes
                        Pill {
                            required property var modelData
                            readonly property bool active: root.mode.id === modelData.id
                            implicitHeight: 28
                            padding: Theme.spacingS + 2
                            spacing: Theme.spacingXS
                            color: active ? Theme.secondaryContainer : "transparent"
                            border.width: active ? 0 : 1
                            border.color: Theme.outlineVariant
                            onClicked: root.setMode(modelData.id)
                            Icon { name: modelData.glyph; size: 15; color: active ? Theme.secondaryContainerText : Theme.surfaceVariantText; filled: active }
                            Label {
                                text: modelData.label + (modelData.prefix ? "  " + modelData.prefix : "")
                                font.pixelSize: Theme.fontSizeSmall
                                color: active ? Theme.secondaryContainerText : Theme.surfaceVariantText
                            }
                        }
                    }
                }

                // results
                ListView {
                    id: list
                    Layout.fillWidth: true
                    implicitHeight: Math.min(contentHeight, 54 * 8)
                    visible: count > 0
                    clip: true
                    model: root.results
                    currentIndex: root.current
                    boundsBehavior: Flickable.StopAtBounds
                    highlightMoveDuration: 160 * Theme.motion
                    highlightResizeDuration: 0
                    highlight: Rectangle { radius: Theme.radiusL; color: Theme.secondaryContainer }
                    delegate: ResultItem {
                        selected: index === root.current
                        onHovered: root.current = index
                        onActivated: root.activate(root.results[index], false)
                    }
                }

                // empty state
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 120
                    visible: root.results.length === 0
                    Column {
                        anchors.centerIn: parent
                        spacing: Theme.spacingS
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; name: root.mode.glyph; size: 40; color: Theme.outline }
                        Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: Theme.surfaceVariantText
                        text: root.mode.id === "clipboard" ? "Clipboard history is empty"
                            : root.mode.id === "windows" ? "No open windows"
                            : root.term ? "No matches" : "Start typing"
                    }
                    }
                }

                // footer
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: Theme.spacingS
                    Layout.rightMargin: Theme.spacingS
                    Label {
                        Layout.fillWidth: true
                        text: "↑↓ select   ⏎ open   Tab mode   Esc close" + (root.mode.id === "clipboard" ? "   Del remove" : "")
                        color: Theme.surfaceVariantText
                        opacity: 0.7
                        font.pixelSize: Theme.fontSizeXSmall + 1
                    }
                    Label {
                        text: root.mode.label
                        color: Theme.primary
                        font.pixelSize: Theme.fontSizeXSmall + 1
                        font.weight: Font.DemiBold
                    }
                }
            }
        }

    }
    }
}
