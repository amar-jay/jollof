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

    RowLayout {
        anchors { left: parent.left; leftMargin: Theme.spacingXS; verticalCenter: parent.verticalCenter }
        spacing: Theme.spacingXS
        Pill {
            padding: Theme.spacingS + 2
            color: Theme.primaryContainer
            onClicked: Panels.toggle("launcher")
            Icon { name: "apps"; color: Theme.primaryContainerText; filled: true }
        }
        Workspaces { minimumShown: Settings.data.bar.workspaces }
        FocusedApp {}
    }

    RowLayout {
        anchors.centerIn: parent
        spacing: Theme.spacingXS
        Clock {}
        Media {}
        RecordingChip {}
    }

    RowLayout {
        anchors { right: parent.right; rightMargin: Theme.spacingXS; verticalCenter: parent.verticalCenter }
        spacing: Theme.spacingXS
        SysStats {}
        Tray {}
        Volume {}
        Battery {}
        StatusCluster {}
        Pill {
            padding: Theme.spacingS + 2
            onClicked: Session.powerMenuRequested()
            Icon { name: "power_settings_new"; color: Theme.error }
        }
    }
}
