// Spatial animation with the M3 "expressive" overshoot curve (sizes, positions).
import QtQuick
import qs.common

NumberAnimation {
    duration: Theme.durFastSpatial
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Theme.curveFastSpatial
}
