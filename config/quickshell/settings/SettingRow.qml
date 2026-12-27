// A settings row: title + optional description on the left, a control on the right.
import QtQuick
import QtQuick.Layouts
import qs.common

Rectangle {
    id: row
    property string title
    property string description: ""
    property string icon: ""
    default property alias control: slot.data
    Layout.fillWidth: true
    implicitHeight: Math.max(64, inner.implicitHeight + Theme.spacingM * 2)
    radius: Theme.radiusL
    color: Theme.tile(Theme.surfaceContainerLow)

    RowLayout {
        id: inner
        anchors { fill: parent; leftMargin: Theme.spacingL; rightMargin: Theme.spacingL }
        spacing: Theme.spacingM
        Icon { visible: row.icon !== ""; name: row.icon; color: Theme.primary; size: 22 }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Label { Layout.fillWidth: true; text: row.title; font.pixelSize: Theme.fontSizeMedium + 1 }
            Label { Layout.fillWidth: true; visible: text !== ""; text: row.description; color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall; wrapMode: Text.Wrap; elide: Text.ElideNone }
        }
        RowLayout { id: slot; spacing: Theme.spacingS }
    }
}
