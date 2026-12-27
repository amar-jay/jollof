// Notification card for both popups (slide in, auto-expire, pause on hover) and the
// control-centre history (compact, persistent). Renders a Notifs history entry.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.common
import qs.services

Item {
    id: root
    required property var modelData
    property bool popup: true
    readonly property var entry: modelData
    readonly property bool critical: entry.urgency === NotificationUrgency.Critical
    readonly property string img: entry.liveImage || entry.image || ""
    readonly property bool isPhoto: img.startsWith("/") || img.startsWith("file:") || img.startsWith("image://qsimage")
    readonly property string icon: {
        if (img.startsWith("image://icon/")) return Quickshell.iconPath(img.slice(13), true);
        if (img !== "" && (img.startsWith("/") || img.includes("://"))) return img;
        if (img !== "") return Quickshell.iconPath(img, true);   // bare icon name (notify-send -i firefox)
        const app = entry.appIcon;
        if (!app) return "";
        if (app.startsWith("/") || app.includes("://")) return app;
        return Quickshell.iconPath(app, true);
    }
    readonly property var buttons: (entry.actions ?? []).filter(a => a.identifier !== "default")
    property bool shown: !popup
    property real now: Date.now()

    function ago(t) {
        const s = Math.max(0, (now - t) / 1000);
        if (s < 60) return "now";
        if (s < 3600) return Math.floor(s / 60) + "m";
        if (s < 86400) return Math.floor(s / 3600) + "h";
        return Math.floor(s / 86400) + "d";
    }

    width: parent?.width ?? 360
    implicitHeight: card.implicitHeight
    Component.onCompleted: if (popup) shown = true

    Timer {
        running: root.popup && !root.critical && !hover.containsMouse
        interval: Settings.data.notifications.timeout * 1000
        onTriggered: Notifs.removePopup(root.entry.key)
    }
    Timer { running: !root.popup; repeat: true; interval: 30000; onTriggered: root.now = Date.now() }

    Rectangle {
        id: card
        width: parent.width
        implicitHeight: layout.implicitHeight + (root.popup ? Theme.spacingL : Theme.spacingM) * 2
        radius: root.popup ? Theme.radiusXL : Theme.radiusL
        color: root.popup ? Theme.glass(Theme.surfaceContainer) : Theme.tile(Theme.surfaceContainerHigh)
        border.width: root.popup ? 1 : 0
        border.color: root.critical ? Theme.error : Theme.outlineVariant
        opacity: root.shown ? 1 : 0
        transform: Translate { x: root.shown ? 0 : card.width / 2; Behavior on x { Anim {} } }
        Behavior on opacity { EffectAnim {} }

        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                if ((root.entry.actions ?? []).some(a => a.identifier === "default"))
                    Notifs.invoke(root.entry.key, "default");
                else if (root.popup)
                    Notifs.removePopup(root.entry.key);
            }
        }

        RowLayout {
            id: layout
            anchors { fill: parent; margins: root.popup ? Theme.spacingL : Theme.spacingM }
            spacing: Theme.spacingM

            Rectangle {
                Layout.alignment: Qt.AlignTop
                implicitWidth: root.popup ? 42 : 36
                implicitHeight: implicitWidth
                radius: Theme.radiusM
                color: root.critical ? Theme.errorContainer : Theme.primaryContainer
                clip: true
                IconImage {
                    anchors.fill: parent
                    anchors.margins: root.isPhoto ? 0 : 6
                    visible: root.icon !== ""
                    source: root.icon
                }
                Icon {
                    anchors.centerIn: parent
                    visible: root.icon === ""
                    name: root.critical ? "priority_high" : "notifications"
                    color: root.critical ? Theme.errorContainerText : Theme.primaryContainerText
                    size: 22
                    filled: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingXXS

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingXS
                    Label {
                        text: root.entry.appName || "Notification"
                        color: Theme.surfaceVariantText
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    Label {
                        Layout.fillWidth: true
                        text: "· " + root.ago(root.entry.time)
                        color: Theme.surfaceVariantText
                        opacity: 0.7
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    IconButton {
                        icon: "close"
                        size: 24
                        iconColor: Theme.surfaceVariantText
                        onClicked: Notifs.dismiss(root.entry.key)
                    }
                }
                Label {
                    Layout.fillWidth: true
                    text: root.entry.summary
                    font.pixelSize: Theme.fontSizeLarge - (root.popup ? 1 : 2)
                    font.weight: Font.DemiBold
                    textFormat: Text.PlainText
                }
                Label {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: root.entry.body
                    textFormat: Text.StyledText
                    wrapMode: Text.Wrap
                    maximumLineCount: root.popup ? 4 : 3
                    color: Theme.surfaceVariantText
                    onLinkActivated: link => Quickshell.execDetached(["xdg-open", link])
                }
                Flow {
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.spacingS
                    visible: root.buttons.length > 0
                    spacing: Theme.spacingS
                    Repeater {
                        model: root.buttons
                        Pill {
                            required property var modelData
                            implicitHeight: 30
                            color: Theme.secondaryContainer
                            onClicked: Notifs.invoke(root.entry.key, modelData.identifier)
                            Label {
                                text: modelData.text
                                color: Theme.secondaryContainerText
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }
            }
        }
    }
}
