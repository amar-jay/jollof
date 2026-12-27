// Control-centre tile: icon + label + state line. Click toggles; the chevron (when
// `hasDetails`) opens a detail page.
import QtQuick
import QtQuick.Layouts
import qs.common

Rectangle {
    id: root
    property string icon
    property string label
    property string sublabel: ""
    property bool active: false
    property bool hasDetails: false
    signal toggled
    signal details
    signal secondary          // right-click when there is no detail page

    implicitHeight: 64
    radius: active ? Theme.radiusXL : Theme.radiusL
    color: active ? Theme.primary : Theme.tile(Theme.surfaceContainerHigh)
    Behavior on color { ColorAnim {} }
    Behavior on radius { Anim {} }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: root.active ? Theme.primaryText : Theme.surfaceText
        opacity: mouse.pressed ? Theme.stateLayerPressed : mouse.containsMouse ? Theme.stateLayerHover : 0
        Behavior on opacity { EffectAnim {} }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => e.button !== Qt.RightButton ? root.toggled() : root.hasDetails ? root.details() : root.secondary()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.spacingM
        anchors.rightMargin: Theme.spacingS
        spacing: Theme.spacingM

        Rectangle {
            implicitWidth: 40
            implicitHeight: 40
            radius: 20
            color: root.active ? Theme.withAlpha(Theme.primaryText, 0.14) : Theme.tile(Theme.surfaceContainerHighest)
            Icon {
                anchors.centerIn: parent
                name: root.icon
                filled: root.active
                size: 22
                color: root.active ? Theme.primaryText : Theme.surfaceText
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Label {
                Layout.fillWidth: true
                text: root.label
                font.weight: Font.DemiBold
                color: root.active ? Theme.primaryText : Theme.surfaceText
            }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.sublabel
                font.pixelSize: Theme.fontSizeSmall
                color: root.active ? Theme.primaryText : Theme.surfaceVariantText
                opacity: 0.85
            }
        }
        IconButton {
            visible: root.hasDetails
            icon: "chevron_right"
            size: 30
            iconColor: root.active ? Theme.primaryText : Theme.surfaceVariantText
            onClicked: root.details()
        }
    }
}
