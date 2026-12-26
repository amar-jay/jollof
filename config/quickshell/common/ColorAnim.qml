import QtQuick
import qs.common

ColorAnimation {
    duration: Theme.durEffects
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Theme.curveEffects
}
