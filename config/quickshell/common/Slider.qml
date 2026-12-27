// M3 expressive slider: thick rounded track, filled active part, pill handle with a gap.
import QtQuick
import qs.common

Item {
    id: root
    property real value: 0          // 0..to
    property real to: 1
    property color accent: Theme.primary
    property bool live: true        // emit moved() while dragging
    signal moved(real value)

    implicitHeight: 28
    implicitWidth: 200
    readonly property real frac: Math.max(0, Math.min(1, value / to))
    property real dragFrac: frac
    readonly property real shownFrac: mouse.pressed ? dragFrac : frac
    readonly property real handleX: shownFrac * (width - handle.width)

    Rectangle {      // inactive track (right of handle)
        x: root.handleX + handle.width + 3
        width: Math.max(0, root.width - x)
        height: 14
        anchors.verticalCenter: parent.verticalCenter
        radius: 7
        color: Theme.withAlpha(root.accent, 0.22)
    }
    Rectangle {      // active track (left of handle)
        width: Math.max(0, root.handleX - 3)
        height: 14
        anchors.verticalCenter: parent.verticalCenter
        radius: 7
        color: root.accent
        Behavior on width { enabled: !mouse.pressed; NumberAnimation { duration: 120 } }
    }
    Rectangle {
        id: handle
        x: root.handleX
        width: 5
        height: root.height
        radius: 2.5
        color: root.accent
        Behavior on x { enabled: !mouse.pressed; NumberAnimation { duration: 120 } }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -4
        cursorShape: Qt.PointingHandCursor
        function update(x) {
            root.dragFrac = Math.max(0, Math.min(1, (x - 4) / (root.width - handle.width)));
            if (root.live) root.moved(root.dragFrac * root.to);
        }
        onPressed: e => update(e.x)
        onPositionChanged: e => { if (pressed) update(e.x); }
        onReleased: root.moved(root.dragFrac * root.to)
        onWheel: w => root.moved(Math.max(0, Math.min(root.to, root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05) * root.to)))
    }
}
