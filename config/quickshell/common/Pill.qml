// Rounded bar chip with an M3 hover/press state layer (after dux-shell's BasePill).
// Children are laid out in a vertically centred row.
import QtQuick
import QtQuick.Layouts
import qs.common

Rectangle {
    id: root

    default property alias content: row.data
    property alias spacing: row.spacing
    property real padding: Theme.spacingM
    property bool interactive: true
    readonly property alias hovered: mouse.containsMouse
    readonly property alias pressed: mouse.pressed

    signal clicked(var mouse)
    signal scrolled(int delta)

    implicitHeight: Theme.pillHeight
    implicitWidth: row.implicitWidth + padding * 2
    radius: height / 2
    color: Theme.tile(Theme.surfaceContainerHigh)   // glass chip; blur shows through over the wallpaper

    Behavior on implicitWidth { Anim {} }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Theme.surfaceText
        opacity: !root.interactive ? 0 : root.pressed ? Theme.stateLayerPressed : root.hovered ? Theme.stateLayerHover : 0
        Behavior on opacity { EffectAnim {} }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacingS
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: m => root.clicked(m)
        onWheel: w => root.scrolled(w.angleDelta.y)
    }
}
