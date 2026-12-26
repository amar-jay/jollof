// MPRIS now-playing chip (after dux-shell's Media widget): play/pause button, animated
// level bars while playing, "title • artist". Click: play/pause, right-click: next,
// scroll: next/previous.
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.common

Pill {
    id: root

    readonly property var players: Mpris.players.values
    readonly property MprisPlayer player: players.find(p => p.isPlaying) ?? players[0] ?? null
    readonly property bool playing: player?.isPlaying ?? false
    property real maxTextWidth: 260

    visible: !!player && (player.trackTitle ?? "") !== ""
    padding: Theme.spacingXS
    spacing: Theme.spacingS

    onClicked: m => {
        if (!player) return;
        if (m.button === Qt.RightButton && player.canGoNext) player.next();
        else if (player.canTogglePlaying) player.togglePlaying();
    }
    onScrolled: d => {
        if (!player) return;
        if (d < 0 && player.canGoNext) player.next();
        else if (d > 0 && player.canGoPrevious) player.previous();
    }

    Rectangle {
        implicitWidth: Theme.pillHeight - Theme.spacingS
        implicitHeight: implicitWidth
        radius: width / 2
        color: Theme.primary
        Icon {
            anchors.centerIn: parent
            name: root.playing ? "pause" : "play_arrow"
            filled: true
            color: Theme.primaryText
        }
    }

    // Three bouncing bars: a light stand-in for dux-shell's cava visualiser.
    Row {
        spacing: 2
        Layout.preferredHeight: 14
        Repeater {
            model: 3
            Rectangle {
                required property int index
                width: 3
                radius: 1.5
                anchors.bottom: parent.bottom
                color: Theme.primary
                height: 4
                SequentialAnimation on height {
                    running: root.playing
                    loops: Animation.Infinite
                    alwaysRunToEnd: true
                    NumberAnimation { to: 14; duration: 320 + index * 90; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 4; duration: 320 + index * 90; easing.type: Easing.InOutSine }
                }
            }
        }
    }

    Label {
        Layout.maximumWidth: root.maxTextWidth
        Layout.rightMargin: Theme.spacingS
        text: [root.player?.trackTitle, root.player?.trackArtist].filter(s => s).join("  •  ")
    }
}
