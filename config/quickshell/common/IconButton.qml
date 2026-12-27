// Round icon button with an M3 state layer; `tonal` gives it a filled container.
import QtQuick
import qs.common

Rectangle {
    id: root
    property string icon
    property bool tonal: false
    property bool active: false
    property real size: 36
    property color iconColor: active ? Theme.primaryText : tonal ? Theme.secondaryContainerText : Theme.surfaceText
    signal clicked

    implicitWidth: size
    implicitHeight: size
    radius: size / 2
    color: active ? Theme.primary : tonal ? Theme.secondaryContainer : "transparent"
    Behavior on color { ColorAnim {} }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: root.iconColor
        opacity: mouse.pressed ? Theme.stateLayerPressed : mouse.containsMouse ? Theme.stateLayerHover : 0
        Behavior on opacity { EffectAnim {} }
    }
    Icon {
        anchors.centerIn: parent
        name: root.icon
        color: root.iconColor
        size: root.size * 0.55
        filled: root.active
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
