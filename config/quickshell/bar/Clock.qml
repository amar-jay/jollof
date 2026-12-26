// Date + time chip; click toggles seconds.
import QtQuick
import Quickshell
import qs.common

Pill {
    id: root
    property bool showSeconds: false

    onClicked: showSeconds = !showSeconds

    SystemClock {
        id: clock
        precision: root.showSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    Label {
        text: Qt.formatDateTime(clock.date, "ddd d MMM")
        color: Theme.surfaceVariantText
    }
    Label {
        text: Qt.formatDateTime(clock.date, root.showSeconds ? "HH:mm:ss" : "HH:mm")
        font.weight: Font.Bold
        font.features: ({ "tnum": 1 })
    }
}
