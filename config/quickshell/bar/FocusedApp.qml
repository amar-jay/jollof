// App icon + title of the focused window (after dux-shell's FocusedApp).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.common

Pill {
    id: root

    // Quickshell only learns the active window from events, so right after startup fall back
    // to the client Hyprland reports as most recently focused (focusHistoryID 0).
    readonly property var candidate: Hyprland.activeToplevel
        ?? Hyprland.toplevels.values.find(t => t.lastIpcObject?.focusHistoryID === 0) ?? null
    // hide on an empty workspace instead of showing the last window from elsewhere
    readonly property var toplevel: candidate && candidate.workspace?.id === Hyprland.focusedWorkspace?.id ? candidate : null
    readonly property string appClass: toplevel?.lastIpcObject?.class ?? ""
    readonly property var entry: appClass ? DesktopEntries.heuristicLookup(appClass) : null
    readonly property string iconSource: entry?.icon ? Quickshell.iconPath(entry.icon, true) : ""
    property real maxTitleWidth: 280

    visible: !!toplevel && (toplevel.title ?? "") !== ""
    interactive: false

    IconImage {
        visible: root.iconSource !== ""
        source: root.iconSource
        implicitSize: Theme.iconSize
    }
    Icon {
        visible: root.iconSource === ""
        name: "select_window"
        color: Theme.primary
    }
    Label {
        text: root.toplevel?.title ?? ""
        Layout.maximumWidth: root.maxTitleWidth
    }
}
