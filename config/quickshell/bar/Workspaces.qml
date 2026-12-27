// Expressive workspace indicator (after dux-shell's WorkspaceSwitcher): the focused
// workspace stretches into a labelled pill, occupied ones are filled dots, empty ones dim.
import QtQuick
import Quickshell.Hyprland
import qs.common

Rectangle {
    id: root

    property int minimumShown: 5
    readonly property var normal: Hyprland.workspaces.values.filter(w => w.id > 0)
    readonly property int count: Math.max(minimumShown, ...normal.map(w => w.id))

    function workspace(id) {
        return normal.find(w => w.id === id) ?? null;
    }
    function goTo(id) {   // not "focus": that name is Item's focus property
        const ws = workspace(id);
        if (ws)
            ws.activate();
        else
            Hyprland.dispatch(Hyprland.usingLua ? `hl.dsp.focus({ workspace = ${id} })` : `workspace ${id}`);
    }

    implicitHeight: Theme.pillHeight
    implicitWidth: row.implicitWidth + Theme.spacingS * 2
    radius: height / 2
    color: Theme.tile(Theme.surfaceContainerHigh)
    Behavior on implicitWidth { Anim {} }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacingXS

        Repeater {
            model: root.count

            Item {
                id: slot
                required property int index
                readonly property int wsId: index + 1
                readonly property var ws: root.workspace(wsId)
                readonly property bool active: Hyprland.focusedWorkspace?.id === wsId
                readonly property bool occupied: (ws?.toplevels.values.length ?? 0) > 0
                readonly property bool urgent: ws?.urgent ?? false

                implicitWidth: active ? 34 : 18
                implicitHeight: Theme.pillHeight
                Behavior on implicitWidth { Anim {} }

                Rectangle {
                    anchors.centerIn: parent
                    width: slot.active ? parent.width : slot.occupied ? 10 : 8
                    height: slot.active ? 20 : width
                    radius: height / 2
                    color: slot.urgent ? Theme.error
                         : slot.active ? Theme.primary
                         : slot.occupied ? Theme.secondary
                         : Theme.withAlpha(Theme.surfaceText, hover.containsMouse ? 0.5 : 0.25)
                    Behavior on width { Anim {} }
                    Behavior on height { Anim {} }
                    Behavior on color { ColorAnim {} }

                    Label {
                        anchors.centerIn: parent
                        text: slot.wsId
                        color: Theme.primaryText
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.Bold
                        opacity: slot.active ? 1 : 0
                        Behavior on opacity { EffectAnim {} }
                    }
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.goTo(slot.wsId)
                }
            }
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => {
            const cur = Hyprland.focusedWorkspace?.id ?? 1;
            const next = e.angleDelta.y < 0 ? cur + 1 : cur - 1;
            if (next >= 1 && next <= root.count)
                root.goTo(next);
        }
    }
}
