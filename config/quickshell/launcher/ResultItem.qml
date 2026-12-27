// One launcher row: leading icon/glyph/emoji, title + subtitle, trailing hint.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.common

Item {
    id: row
    required property var modelData
    required property int index
    property bool selected: false
    signal activated
    signal hovered

    implicitHeight: 54
    width: ListView.view ? ListView.view.width : 600

    readonly property string iconSource: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: row.hovered()
        onClicked: row.activated()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.spacingM
        anchors.rightMargin: Theme.spacingM
        spacing: Theme.spacingM

        Rectangle {
            implicitWidth: 38
            implicitHeight: 38
            radius: Theme.radiusM
            color: row.selected ? Theme.primary : Theme.surfaceContainerHighest
            Behavior on color { ColorAnim {} }

            IconImage {
                anchors.centerIn: parent
                visible: row.iconSource !== ""
                source: row.iconSource
                implicitSize: 28
            }
            Icon {
                anchors.centerIn: parent
                visible: row.iconSource === "" && !row.modelData.emoji
                name: row.modelData.glyph || "apps"
                size: 22
                filled: true
                color: row.selected ? Theme.primaryText : Theme.primary
            }
            Text {
                anchors.centerIn: parent
                visible: !!row.modelData.emoji
                text: row.modelData.emoji ?? ""
                font.pixelSize: 24
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Label {
                Layout.fillWidth: true
                text: row.modelData.title ?? ""
                font.pixelSize: Theme.fontSizeMedium + 1
                font.weight: row.selected ? Font.DemiBold : Font.Medium
                color: row.selected ? Theme.secondaryContainerText : Theme.surfaceText
                textFormat: Text.PlainText
            }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: row.modelData.subtitle ?? ""
                font.pixelSize: Theme.fontSizeSmall
                color: row.selected ? Theme.secondaryContainerText : Theme.surfaceVariantText
                opacity: 0.85
                textFormat: Text.PlainText
            }
        }

        Rectangle {
            visible: !!row.modelData.hint
            implicitHeight: 24
            implicitWidth: hint.implicitWidth + Theme.spacingM * 2
            radius: height / 2
            color: row.selected ? Theme.withAlpha(Theme.secondaryContainerText, 0.12) : Theme.surfaceContainerHighest
            Label {
                id: hint
                anchors.centerIn: parent
                text: row.modelData.hint ?? ""
                font.pixelSize: Theme.fontSizeSmall
                color: row.selected ? Theme.secondaryContainerText : Theme.surfaceVariantText
            }
        }
    }
}
