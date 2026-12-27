// Floating top bar: workspaces + focused app | clock + media | tray, volume, battery.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.services

PanelWindow {
    id: bar
    required property ShellScreen modelData
    screen: modelData

    anchors { top: !Theme.barAtBottom; bottom: Theme.barAtBottom; left: true; right: true }
    margins { top: Theme.barGap; bottom: Theme.barGap; left: Theme.barGap; right: Theme.barGap }
    implicitHeight: Theme.barHeight
    color: "transparent"
    WlrLayershell.namespace: "jollof-bar"

    // caffeine: the bar is always mapped, so it carries the idle inhibitor
    IdleInhibitor { window: bar; enabled: Idle.caffeine }

    // Optional full-width strip behind the widgets (Settings -> Bar -> Background). Off by
    // default: every widget is already its own glass pill, so they float over the wallpaper.
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.glass(Theme.surface)
        border.color: Theme.outlineVariant
        border.width: 1
        opacity: Settings.data.bar.background ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { EffectAnim {} }
    }

    // Layout from Settings -> Bar -> Widgets: bar.left / bar.center / bar.right list widget ids in
    // order. Every widget is created once and moved into its row (or the hidden holder), so each
    // keeps its own visibility logic (no battery, nothing playing, not recording...).
    readonly property var widgets: ({
        launcher: launcherW, workspaces: workspacesW, focusedApp: focusedW,
        clock: clockW, media: mediaW, recording: recordingW,
        sysstats: sysstatsW, tray: trayW, volume: volumeW, battery: batteryW, status: statusW, power: powerW
    })
    function arrange() {
        for (const id in widgets) widgets[id].parent = holder;
        const rows = [[leftRow, Settings.data.bar.left], [centerRow, Settings.data.bar.center], [rightRow, Settings.data.bar.right]];
        for (const [row, ids] of rows)
            for (const id of ids ?? []) if (widgets[id]) widgets[id].parent = row;   // appended in list order
    }
    Component.onCompleted: arrange()
    Connections {
        target: Settings.data.bar
        function onLeftChanged() { bar.arrange(); }
        function onCenterChanged() { bar.arrange(); }
        function onRightChanged() { bar.arrange(); }
    }

    RowLayout {
        id: leftRow
        anchors { left: parent.left; leftMargin: Theme.spacingXS; verticalCenter: parent.verticalCenter }
        spacing: Theme.spacingXS
    }
    RowLayout {
        id: centerRow
        anchors.centerIn: parent
        spacing: Theme.spacingXS
    }
    RowLayout {
        id: rightRow
        anchors { right: parent.right; rightMargin: Theme.spacingXS; verticalCenter: parent.verticalCenter }
        spacing: Theme.spacingXS
    }

    Item {
        id: holder
        visible: false
        Pill {
            id: launcherW
            padding: Theme.spacingS + 2
            color: Theme.primaryContainer
            onClicked: Panels.toggle("launcher")
            Icon { name: "apps"; color: Theme.primaryContainerText; filled: true }
        }
        Workspaces { id: workspacesW; minimumShown: Settings.data.bar.workspaces }
        FocusedApp { id: focusedW }
        Clock { id: clockW }
        Media { id: mediaW }
        RecordingChip { id: recordingW }
        SysStats { id: sysstatsW }
        Tray { id: trayW }
        Volume { id: volumeW }
        Battery { id: batteryW }
        StatusCluster { id: statusW }
        Pill {
            id: powerW
            padding: Theme.spacingS + 2
            onClicked: Session.powerMenuRequested()
            Icon { name: "power_settings_new"; color: Theme.error }
        }
    }
}
