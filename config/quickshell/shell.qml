//@ pragma IconTheme Papirus-Dark
// jollof shell: floating bar, magnifying dock, notifications and a volume OSD.
// Widgets are adapted from dux-shell (DankMaterialShell) and crawraps/widgets-collection;
// see THIRD_PARTY.md for attribution and licences.
import QtQuick
import Quickshell
import qs.bar
import qs.dock
import qs.launcher
import qs.controlcenter
import qs.calendar
import qs.lock
import qs.powermenu
import qs.overview
import qs.settings
import qs.services
import qs.notifications
import qs.osd
import qs.wallpaper

ShellRoot {
    Variants {
        model: Quickshell.screens
        Background {}
    }
    Variants {
        model: Quickshell.screens
        Bar {}
    }
    Variants {
        model: Quickshell.screens
        Dock {}
    }
    Notifications {}
    Launcher {}
    ControlCenter {}
    CalendarPanel {}
    Lock {}
    PowerMenu {}

    // instantiate background services that have no UI of their own
    Component.onCompleted: [NightLight.enabled, PowerProfile.available, Brightness.available, Weather.enabled, Recorder.recording, Compositor.blurStyle]
    Osd {}
    Overview {}
    SettingsApp {}
}
