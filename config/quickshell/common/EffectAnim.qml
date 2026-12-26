// Non-spatial animation (opacity, fades): no overshoot.
import QtQuick
import qs.common

NumberAnimation {
    duration: Theme.durEffects
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Theme.curveEffects
}
