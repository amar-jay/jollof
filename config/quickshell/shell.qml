// jollof shell: floating bar, magnifying dock, notifications and a volume OSD.
// Widgets are adapted from dux-shell (DankMaterialShell) and crawraps/widgets-collection;
// see THIRD_PARTY.md for attribution and licences.
import QtQuick
import Quickshell
import qs.bar
import qs.dock
import qs.launcher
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
    VolumeOsd {}
}
