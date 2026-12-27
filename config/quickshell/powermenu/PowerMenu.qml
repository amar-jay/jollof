// Session menu: lock, suspend, log out, restart, shut down. Arrow keys / Tab move,
// Enter activates; restart and shut down ask for a second press.
// IPC: qs ipc call session menu
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.services

Scope {
    id: menu
    property int current: 0
    property string confirm: ""
    readonly property var items: [
        { id: "lock", label: "Lock", glyph: "lock" },
        { id: "suspend", label: "Suspend", glyph: "bedtime" },
        { id: "logout", label: "Log out", glyph: "logout" },
        { id: "reboot", label: "Restart", glyph: "restart_alt", confirm: true },
        { id: "poweroff", label: "Shut down", glyph: "power_settings_new", confirm: true }
    ]

    function run(i) {
        const it = items[i];
        if (it.confirm && confirm !== it.id) { confirm = it.id; current = i; return; }
        host.open = false;
        switch (it.id) {
        case "lock": Session.lock(); break;
        case "suspend": Session.suspend(); break;
        case "logout": Session.logout(); break;
        case "reboot": Session.reboot(); break;
        case "poweroff": Session.poweroff(); break;
        }
    }

    PanelHost {
        id: host
        namespace: "jollof-powermenu"
        scrimOpacity: 0.55
        onOpenChanged: if (open) { menu.current = 0; menu.confirm = ""; }
        content: Component {
            Item {
                focus: true
                Keys.onPressed: e => {
                    if (e.key === Qt.Key_Left || e.key === Qt.Key_H || e.key === Qt.Key_Backtab) { menu.current = (menu.current + menu.items.length - 1) % menu.items.length; menu.confirm = ""; e.accepted = true; }
                    else if (e.key === Qt.Key_Right || e.key === Qt.Key_L || e.key === Qt.Key_Tab) { menu.current = (menu.current + 1) % menu.items.length; menu.confirm = ""; e.accepted = true; }
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { menu.run(menu.current); e.accepted = true; }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Theme.spacingXL
                    opacity: host.shown ? 1 : 0
                    scale: host.shown ? 1 : 0.9
                    Behavior on opacity { EffectAnim {} }
                    Behavior on scale { Anim { duration: Theme.durPanel } }

                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Up " + SysInfo.duration(SysInfo.uptime) + "  ·  " + Paths.user
                        color: Theme.surfaceText
                        font.pixelSize: Theme.fontSizeLarge
                    }
                    RowLayout {
                        spacing: Theme.spacingL
                        Repeater {
                            model: menu.items
                            Rectangle {
                                id: tile
                                required property var modelData
                                required property int index
                                readonly property bool selected: menu.current === index
                                readonly property bool confirming: menu.confirm === modelData.id
                                implicitWidth: 128
                                implicitHeight: 140
                                radius: selected ? Theme.radiusXXL * 1.4 : Theme.radiusXXL
                                color: confirming ? Theme.error : selected ? Theme.primary : Theme.tile(Theme.surfaceContainerHigh)
                                Behavior on radius { Anim {} }
                                Behavior on color { ColorAnim {} }
                                scale: tileMouse.pressed ? 0.95 : 1
                                Behavior on scale { Anim {} }

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: Theme.spacingM
                                    Icon {
                                        Layout.alignment: Qt.AlignHCenter
                                        name: tile.modelData.glyph
                                        size: 44
                                        filled: tile.selected
                                        color: tile.confirming ? Theme.errorText : tile.selected ? Theme.primaryText : Theme.surfaceText
                                    }
                                    Label {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: tile.confirming ? "Press again" : tile.modelData.label
                                        font.weight: Font.DemiBold
                                        color: tile.confirming ? Theme.errorText : tile.selected ? Theme.primaryText : Theme.surfaceText
                                    }
                                }
                                MouseArea {
                                    id: tileMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: { menu.current = tile.index; if (menu.confirm !== tile.modelData.id) menu.confirm = ""; }
                                    onClicked: menu.run(tile.index)
                                }
                            }
                        }
                    }
                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: "←  →  select     ⏎  confirm     Esc  cancel"
                        color: Theme.surfaceText
                        opacity: 0.6
                        font.pixelSize: Theme.fontSizeSmall
                    }
                }
            }
        }
    }

    Connections {
        target: Session
        function onPowerMenuRequested() { host.toggle(); }
    }
    Connections {
        target: Panels
        function onRequested(name) { if (name === "powermenu") host.toggle(); }
    }
}
