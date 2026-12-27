// Now-playing card: blurred album art backdrop, cover, metadata, transport controls,
// seekable progress, and a switcher when several players are active.
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.common

Rectangle {
    id: root
    readonly property var players: Mpris.players.values
    property int pick: -1
    readonly property MprisPlayer player: pick >= 0 && pick < players.length ? players[pick]
                                         : players.find(p => p.isPlaying) ?? players[0] ?? null
    readonly property string art: player?.trackArtUrl ?? ""

    visible: !!player
    implicitHeight: 168
    radius: Theme.radiusXL
    color: Theme.tile(Theme.surfaceContainerHigh)
    clip: true

    function fmt(s) {
        if (!s || s < 0 || !isFinite(s)) return "0:00";
        s = Math.floor(s);
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    // Mpris position is only re-read when positionChanged is emitted
    Timer {
        running: root.visible && (root.player?.isPlaying ?? false)
        interval: 1000
        repeat: true
        onTriggered: root.player.positionChanged()
    }

    Image {
        id: backdrop
        anchors.fill: parent
        source: root.art
        fillMode: Image.PreserveAspectCrop
        visible: false
        asynchronous: true
    }
    MultiEffect {
        anchors.fill: parent
        source: backdrop
        visible: root.art !== ""
        blurEnabled: true
        blur: 1.0
        blurMax: 48
        saturation: 0.2
        opacity: 0.45
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.withAlpha(Theme.surfaceContainerHigh, 0.35) }
            GradientStop { position: 1; color: Theme.withAlpha(Theme.surfaceContainerHigh, 0.85) }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacingL
        spacing: Theme.spacingL

        ClippingRectangle {
            implicitWidth: 112
            implicitHeight: 112
            radius: Theme.radiusL
            color: Theme.primaryContainer
            Image {
                anchors.fill: parent
                source: root.art
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: status === Image.Ready
            }
            Icon {
                anchors.centerIn: parent
                visible: root.art === ""
                name: "music_note"
                size: 48
                color: Theme.primaryContainerText
                filled: true
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.spacingXXS

            RowLayout {
                Layout.fillWidth: true
                Label {
                    Layout.fillWidth: true
                    text: root.player?.identity ?? ""
                    color: Theme.primary
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                }
                IconButton {
                    visible: root.players.length > 1
                    icon: "swap_horiz"
                    size: 26
                    onClicked: root.pick = (root.players.indexOf(root.player) + 1) % root.players.length
                }
            }
            Label {
                Layout.fillWidth: true
                text: root.player?.trackTitle || "Unknown title"
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.DemiBold
            }
            Label {
                Layout.fillWidth: true
                text: [root.player?.trackArtist, root.player?.trackAlbum].filter(s => s).join(" — ")
                color: Theme.surfaceVariantText
            }
            Item { Layout.fillHeight: true }

            Slider {
                Layout.fillWidth: true
                implicitHeight: 18
                visible: (root.player?.lengthSupported ?? false) && root.player.length > 0
                value: root.player?.position ?? 0
                to: Math.max(1, root.player?.length ?? 1)
                live: false
                onMoved: v => { if (root.player?.canSeek) root.player.position = v; }
            }
            RowLayout {
                Layout.fillWidth: true
                Label {
                    text: root.fmt(root.player?.position) + " / " + root.fmt(root.player?.length)
                    color: Theme.surfaceVariantText
                    font.pixelSize: Theme.fontSizeSmall
                    font.features: ({ "tnum": 1 })
                    Layout.fillWidth: true
                }
                IconButton { icon: "skip_previous"; size: 32; onClicked: root.player?.previous() }
                IconButton {
                    icon: root.player?.isPlaying ? "pause" : "play_arrow"
                    size: 40
                    active: true
                    onClicked: root.player?.togglePlaying()
                }
                IconButton { icon: "skip_next"; size: 32; onClicked: root.player?.next() }
            }
        }
    }
}
