// What each monitor shows while locked: blurred wallpaper, clock, user, password field,
// media controls and power buttons.
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import qs.common
import qs.services

Item {
    id: surface
    required property var lockRoot
    property bool shown: false
    Component.onCompleted: shown = true
    readonly property bool visibleContent: shown && !lockRoot.unlocking
    readonly property MprisPlayer player: Mpris.players.values.find(p => p.isPlaying) ?? null

    // backdrop
    Image {
        id: wall
        anchors.fill: parent
        source: Paths.url(Wallpaper.current)
        fillMode: Image.PreserveAspectCrop
        visible: false
        asynchronous: true
    }
    MultiEffect {
        anchors.fill: parent
        source: wall
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        brightness: -0.15
        saturation: 0.1
        scale: surface.visibleContent ? 1.0 : 1.08
        opacity: surface.visibleContent ? 1 : 0
        Behavior on scale { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 400 } }
    }
    Rectangle {
        anchors.fill: parent
        color: Theme.withAlpha(Theme.surface, 0.35)
        opacity: surface.visibleContent ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 400 } }
    }

    SystemClock { id: clock; precision: SystemClock.Seconds }

    Item {
        anchors.fill: parent
        opacity: surface.visibleContent ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 350 } }

        // clock
        ColumnLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.14
            spacing: -10
            Label {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(clock.date, Settings.data.bar.use24h ? "HH:mm" : "h:mm")
                font.pixelSize: 132
                font.weight: Font.Light
                font.features: ({ "tnum": 1 })
                color: Theme.primaryContainerText
            }
            Label {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
                font.pixelSize: 24
                font.weight: Font.Medium
                color: Theme.primaryContainerText
                opacity: 0.9
            }
        }

        // user + password
        ColumnLayout {
            id: auth
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: parent.height * 0.12
            spacing: Theme.spacingM

            ClippingRectangle {     // clips the photo to the circle
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 84; implicitHeight: 84; radius: 42
                color: Theme.primaryContainer
                border.color: Theme.primary
                border.width: 2
                clip: true
                Label {
                    anchors.centerIn: parent
                    visible: avatar.status !== Image.Ready
                    text: Paths.user.charAt(0).toUpperCase()
                    font.pixelSize: 36; font.weight: Font.Bold
                    color: Theme.primaryContainerText
                }
                Image { id: avatar; anchors.fill: parent; source: Paths.avatarUrl; fillMode: Image.PreserveAspectCrop; visible: status === Image.Ready }
            }
            Label {
                Layout.alignment: Qt.AlignHCenter
                text: Paths.user
                font.pixelSize: Theme.fontSizeXLarge
                font.weight: Font.DemiBold
                color: Theme.surfaceText
            }

            Rectangle {
                id: field
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 320
                implicitHeight: 52
                radius: 26
                color: Theme.withAlpha(Theme.surfaceContainerHighest, 0.85)
                border.width: 2
                border.color: lockRoot.failed ? Theme.error : input.activeFocus ? Theme.primary : "transparent"
                Behavior on border.color { ColorAnim {} }

                // shake on failure
                transform: Translate { id: shakeT }
                SequentialAnimation {
                    id: shake
                    loops: 1
                    NumberAnimation { target: shakeT; property: "x"; to: -14; duration: 50 }
                    NumberAnimation { target: shakeT; property: "x"; to: 12; duration: 70 }
                    NumberAnimation { target: shakeT; property: "x"; to: -8; duration: 60 }
                    NumberAnimation { target: shakeT; property: "x"; to: 5; duration: 50 }
                    NumberAnimation { target: shakeT; property: "x"; to: 0; duration: 40 }
                }
                Connections {
                    target: surface.lockRoot
                    function onFailCountChanged() { if (surface.lockRoot.failCount > 0) shake.restart(); }
                }

                RowLayout {
                    anchors { fill: parent; leftMargin: Theme.spacingL; rightMargin: Theme.spacingXS }
                    spacing: Theme.spacingS
                    Icon { name: "lock"; color: Theme.primary; filled: true }
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        TextInput {
                            id: input
                            anchors.fill: parent
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: TextInput.Password
                            passwordCharacter: "●"
                            color: Theme.surfaceText
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeLarge
                            font.letterSpacing: 2
                            focus: true
                            enabled: !surface.lockRoot.busy
                            text: surface.lockRoot.password
                            onTextChanged: if (text !== surface.lockRoot.password) surface.lockRoot.password = text
                            onAccepted: surface.lockRoot.submit()
                            Keys.onEscapePressed: surface.lockRoot.password = ""
                            Component.onCompleted: forceActiveFocus()
                        }
                        Label {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            visible: input.text === ""
                            text: "Password"
                            color: Theme.surfaceVariantText
                            opacity: 0.7
                        }
                    }
                    IconButton {
                        icon: surface.lockRoot.busy ? "hourglass_top" : "arrow_forward"
                        active: true
                        size: 40
                        onClicked: surface.lockRoot.submit()
                    }
                }
            }
            Label {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredHeight: 18
                text: surface.lockRoot.message
                color: surface.lockRoot.failed ? Theme.error : Theme.surfaceVariantText
                font.weight: Font.Medium
            }
        }

        // media (bottom centre)
        Rectangle {
            visible: !!surface.player
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 48
            implicitWidth: mediaRow.implicitWidth + Theme.spacingL * 2
            implicitHeight: 60
            radius: 30
            color: Theme.withAlpha(Theme.surfaceContainer, 0.8)
            RowLayout {
                id: mediaRow
                anchors.centerIn: parent
                spacing: Theme.spacingM
                ClippingRectangle {
                    implicitWidth: 40; implicitHeight: 40; radius: 20
                    color: Theme.primaryContainer
                    Image { anchors.fill: parent; source: surface.player?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop }
                }
                ColumnLayout {
                    spacing: 0
                    Label { text: surface.player?.trackTitle ?? ""; font.weight: Font.DemiBold; Layout.maximumWidth: 260 }
                    Label { text: surface.player?.trackArtist ?? ""; color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall; Layout.maximumWidth: 260 }
                }
                IconButton { icon: "skip_previous"; size: 34; onClicked: surface.player?.previous() }
                IconButton { icon: surface.player?.isPlaying ? "pause" : "play_arrow"; active: true; size: 40; onClicked: surface.player?.togglePlaying() }
                IconButton { icon: "skip_next"; size: 34; onClicked: surface.player?.next() }
            }
        }

        // battery + power (bottom right)
        RowLayout {
            anchors { right: parent.right; bottom: parent.bottom; margins: 32 }
            spacing: Theme.spacingS
            RowLayout {
                visible: UPower.displayDevice?.isLaptopBattery ?? false
                spacing: Theme.spacingXS
                Icon {
                    name: UPower.displayDevice?.state === UPowerDeviceState.Charging ? "battery_charging_full" : "battery_full"
                    color: Theme.surfaceText; filled: true; rotation: 90
                }
                Label { text: Math.round((UPower.displayDevice?.percentage ?? 0) * 100) + "%"; color: Theme.surfaceText }
                Item { implicitWidth: Theme.spacingM }
            }
            IconButton { icon: "bedtime"; tonal: true; size: 44; onClicked: Quickshell.execDetached(["systemctl", "suspend"]) }
            IconButton { icon: "restart_alt"; tonal: true; size: 44; onClicked: Session.reboot() }
            IconButton { icon: "power_settings_new"; tonal: true; size: 44; onClicked: Session.poweroff() }
        }
    }
}
