// Single-line text input in a filled pill; commits on Enter or focus loss.
import QtQuick
import qs.common

Rectangle {
    id: root
    property string text
    property string placeholder: ""
    signal committed(string text)
    signal edited(string text)        // every keystroke (live search)
    implicitWidth: 280
    implicitHeight: 40
    radius: 20
    color: Theme.surfaceContainerHighest
    border.width: input.activeFocus ? 2 : 0
    border.color: Theme.primary

    TextInput {
        id: input
        anchors { fill: parent; leftMargin: Theme.spacingL; rightMargin: Theme.spacingL }
        verticalAlignment: TextInput.AlignVCenter
        text: root.text
        color: Theme.surfaceText
        selectionColor: Theme.primary
        selectedTextColor: Theme.primaryText
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeMedium
        clip: true
        onEditingFinished: if (text !== root.text) root.committed(text)
        onTextChanged: root.edited(text)
        Text {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            visible: !input.text && !input.activeFocus
            text: root.placeholder
            color: Theme.surfaceVariantText
            font: input.font
        }
    }
}
