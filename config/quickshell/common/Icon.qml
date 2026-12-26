// Material Symbols Rounded glyph by ligature name, e.g. Icon { name: "volume_up" }.
import QtQuick
import qs.common

Text {
    property string name
    property real size: Theme.iconSize
    property bool filled: false

    text: name
    color: Theme.surfaceText
    font.family: Theme.iconFont
    font.pixelSize: size
    font.variableAxes: ({ "FILL": filled ? 1 : 0, "wght": 500, "opsz": 24 })
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
}
