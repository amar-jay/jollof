// Design tokens adapted from DankMaterialShell / dux-shell (MIT, Avenge Media LLC):
// the dark "Purple" stock palette, spacing/font scales, and the Material 3 expressive
// motion curves. See THIRD_PARTY.md.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // --- palette (dux-shell StockThemes.js "purple", dark) ---
    readonly property color primary: "#D0BCFF"
    readonly property color primaryText: "#381E72"
    readonly property color primaryContainer: "#4F378B"
    readonly property color secondary: "#CCC2DC"
    readonly property color surface: "#141218"
    readonly property color surfaceText: "#E6E0E9"
    readonly property color surfaceVariant: "#49454E"
    readonly property color surfaceVariantText: "#CAC4CF"
    readonly property color outline: "#948F99"
    readonly property color outlineVariant: withAlpha(outline, 0.25)
    readonly property color surfaceContainerLowest: "#100E14"
    readonly property color surfaceContainerLow: "#1D1B20"
    readonly property color surfaceContainer: "#211F24"
    readonly property color surfaceContainerHigh: "#2B292F"
    readonly property color surfaceContainerHighest: "#36343A"
    readonly property color error: "#F2B8B5"
    readonly property color errorText: "#601410"

    // state layers (M3)
    readonly property real stateLayerHover: 0.08
    readonly property real stateLayerPressed: 0.12

    // --- spacing / shape / type ---
    readonly property real spacingXXS: 2
    readonly property real spacingXS: 4
    readonly property real spacingS: 8
    readonly property real spacingM: 12
    readonly property real spacingL: 16
    readonly property real spacingXL: 24
    readonly property real radiusS: 8
    readonly property real radiusM: 12
    readonly property real radiusL: 16
    readonly property real radiusXL: 24

    readonly property string font: "Inter"
    readonly property string iconFont: "Material Symbols Rounded"
    readonly property real fontSizeSmall: 12
    readonly property real fontSizeMedium: 13
    readonly property real fontSizeLarge: 16
    readonly property real iconSize: 18

    // --- bar geometry ---
    readonly property real barHeight: 40
    readonly property real barGap: 6
    readonly property real pillHeight: barHeight - 2 * spacingXS

    // --- motion: M3 expressive curves (bezier control points + end point) ---
    readonly property var curveFastSpatial: [0.42, 1.67, 0.21, 0.9, 1, 1]
    readonly property var curveDefaultSpatial: [0.38, 1.21, 0.22, 1, 1, 1]
    readonly property var curveEffects: [0.34, 0.8, 0.34, 1, 1, 1]
    readonly property int durFastSpatial: 350
    readonly property int durDefaultSpatial: 500
    readonly property int durEffects: 200

    function withAlpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }
}
