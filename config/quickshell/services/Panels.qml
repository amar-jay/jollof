// Tiny bus so any widget can open a panel by name without importing it
// ("launcher", "controlcenter", "settings", "overview", "powermenu", "calendar", ...).
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    signal requested(string name)
    property string openPanel: ""      // the single exclusive popout currently shown
    function toggle(name) { requested(name); }
}
