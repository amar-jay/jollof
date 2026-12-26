// Material notification card: slides in from the right, auto-expires, supports actions.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.common

Item {
    id: root
    required property Notification modelData
    readonly property Notification n: modelData
    readonly property bool critical: n.urgency === NotificationUrgency.Critical
    // image-path/image-data hints arrive as file paths, URLs or "image://icon/<name>";
    // theme icon names are resolved with a check so a missing icon falls back to a glyph
    // instead of Qt's checkerboard.
    readonly property bool isPhoto: n.image !== "" && !n.image.startsWith("image://icon/")
    readonly property string icon: {
        const img = n.image;
        if (img.startsWith("image://icon/")) return Quickshell.iconPath(img.slice(13), true);
        if (img !== "") return img;
        const app = n.appIcon;
        if (app === "") return "";
        if (app.startsWith("/") || app.includes("://")) return app;
        return Quickshell.iconPath(app, true);
    }
    property bool shown: false

    width: parent?.width ?? 360
    implicitHeight: card.implicitHeight
    Component.onCompleted: shown = true

    Timer {
        // seconds from the sender; -1/0 means "server default" (6s), critical never expires
        running: !root.critical && !hover.containsMouse
        interval: root.n.expireTimeout > 0 ? root.n.expireTimeout * 1000 : 6000
        onTriggered: root.n.expire()
    }

    Rectangle {
        id: card
        width: parent.width
        implicitHeight: layout.implicitHeight + Theme.spacingL * 2
        radius: Theme.radiusXL
        color: Theme.surfaceContainer
        border.width: 1
        border.color: root.critical ? Theme.error : Theme.outlineVariant
        opacity: root.shown ? 1 : 0
        transform: Translate { x: root.shown ? 0 : card.width / 2; Behavior on x { Anim {} } }
        Behavior on opacity { EffectAnim {} }

        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                const def = root.n.actions.find(a => a.identifier === "default");
                if (def) def.invoke(); else root.n.dismiss();
            }
        }

        RowLayout {
            id: layout
            anchors { fill: parent; margins: Theme.spacingL }
            spacing: Theme.spacingM

            Rectangle {
                Layout.alignment: Qt.AlignTop
                implicitWidth: 40; implicitHeight: 40
                radius: Theme.radiusM
                color: Theme.primaryContainer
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
                    color: Theme.primary
                    size: 22
                    filled: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingXXS

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        Layout.fillWidth: true
                        text: root.n.appName || "Notification"
                        color: Theme.surfaceVariantText
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    Icon {
                        name: "close"
                        size: 16
                        color: closeArea.containsMouse ? Theme.surfaceText : Theme.surfaceVariantText
                        MouseArea {
                            id: closeArea
                            anchors.fill: parent
                            anchors.margins: -4
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.n.dismiss()
                        }
                    }
                }
                Label {
                    Layout.fillWidth: true
                    text: root.n.summary
                    font.pixelSize: Theme.fontSizeLarge - 1
                    font.weight: Font.DemiBold
                }
                Label {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: root.n.body
                    textFormat: Text.StyledText
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    color: Theme.surfaceVariantText
                }
                Flow {
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.spacingS
                    visible: actionsRepeater.count > 0
                    spacing: Theme.spacingS
                    Repeater {
                        id: actionsRepeater
                        model: root.n.actions.filter(a => a.identifier !== "default")
                        Pill {
                            required property var modelData
                            implicitHeight: 30
                            color: Theme.secondary
                            onClicked: modelData.invoke()
                            Label {
                                text: modelData.text
                                color: Theme.primaryText
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }
            }
        }
    }
}
