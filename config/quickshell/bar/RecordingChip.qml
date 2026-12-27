// Pulsing red indicator with elapsed time while recording; click to stop.
import QtQuick
import qs.common
import qs.services

Pill {
    visible: Recorder.recording
    color: Theme.errorContainer
    onClicked: Recorder.stop()
    Rectangle {
        implicitWidth: 10; implicitHeight: 10; radius: 5
        color: Theme.error
        SequentialAnimation on opacity {
            running: Recorder.recording
            loops: Animation.Infinite
            NumberAnimation { to: 0.25; duration: 700; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
        }
    }
    Label { text: Recorder.fmt(Recorder.elapsed); color: Theme.errorContainerText; font.features: ({ "tnum": 1 }); font.weight: Font.DemiBold }
    Icon { name: "stop_circle"; color: Theme.errorContainerText; filled: true }
}
