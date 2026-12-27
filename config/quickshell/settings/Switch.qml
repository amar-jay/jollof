// M3 switch: track with a thumb that grows when on and shows a check.
import QtQuick
import qs.common

Rectangle {
    id: root
    property bool checked: false
    signal toggled(bool checked)
    implicitWidth: 52
    implicitHeight: 32
    radius: 16
    color: checked ? Theme.primary : Theme.surfaceContainerHighest
    border.width: checked ? 0 : 2
    border.color: Theme.outline
    Behavior on color { ColorAnim {} }

    Rectangle {
        width: root.checked ? 24 : 16
        height: width
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? parent.width - width - 4 : 8
        color: root.checked ? Theme.primaryText : Theme.outline
        Behavior on x { Anim {} }
        Behavior on width { Anim {} }
        Icon { anchors.centerIn: parent; visible: root.checked; name: "check"; size: 16; color: Theme.primary }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggled(!root.checked) }
}
