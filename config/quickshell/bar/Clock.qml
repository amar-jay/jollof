// Date + time chip; click toggles seconds.
import QtQuick
import Quickshell
import qs.common
import qs.services

Pill {
    id: root
    property bool showSeconds: Settings.data.bar.showSeconds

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
        text: Qt.formatDateTime(clock.date, (Settings.data.bar.use24h ? "HH:mm" : "h:mm") + (root.showSeconds ? ":ss" : "") + (Settings.data.bar.use24h ? "" : " AP"))
        font.weight: Font.Bold
        font.features: ({ "tnum": 1 })
    }
}
