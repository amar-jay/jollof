// M3 segmented button. options: [{ value, label, icon? }]
import QtQuick
import QtQuick.Layouts
import qs.common

Rectangle {
    id: root
    property var options: []
    property var current
    signal selected(var value)
    implicitHeight: 40
    implicitWidth: row.implicitWidth
    radius: 20
    color: "transparent"
    border.width: 1
    border.color: Theme.outline
    clip: true

    RowLayout {
        id: row
        anchors.fill: parent
        spacing: 0
        Repeater {
            model: root.options
            Rectangle {
                required property var modelData
                required property int index
                readonly property bool on: root.current === modelData.value
                Layout.fillHeight: true
                implicitWidth: seg.implicitWidth + Theme.spacingL * 2
                color: on ? Theme.secondaryContainer : "transparent"
                Behavior on color { ColorAnim {} }
                Rectangle { visible: index > 0; width: 1; height: parent.height; color: Theme.outline }
                RowLayout {
                    id: seg
                    anchors.centerIn: parent
                    spacing: Theme.spacingXS
                    Icon { visible: on || !!modelData.icon; name: on ? "check" : (modelData.icon ?? ""); size: 16; color: on ? Theme.secondaryContainerText : Theme.surfaceText }
                    Label { text: modelData.label; font.weight: Font.Medium; color: on ? Theme.secondaryContainerText : Theme.surfaceText }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.selected(modelData.value) }
            }
        }
    }
}
