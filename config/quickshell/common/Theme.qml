// Design tokens. Colours come from ~/.local/state/jollof/colors.json, which
// `jollof theme apply` generates from the wallpaper with matugen, so the whole shell
// cross-fades to a new Material You palette whenever the wallpaper changes. The static
// fallback is dux-shell's dark "Purple" stock theme (MIT, see THIRD_PARTY.md); spacing,
// type scale and M3 expressive motion curves are adapted from dux-shell too.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Singleton {
    id: root

    // ---------------------------------------------------------------- colours
    readonly property var fallback: ({
        mode: "dark",
        primary: "#D0BCFF", on_primary: "#381E72", primary_container: "#4F378B", on_primary_container: "#EADDFF",
        inverse_primary: "#6750A4",
        secondary: "#CCC2DC", on_secondary: "#332D41", secondary_container: "#4A4458", on_secondary_container: "#E8DEF8",
        tertiary: "#EFB8C8", on_tertiary: "#492532", tertiary_container: "#633B48", on_tertiary_container: "#FFD8E4",
        error: "#F2B8B5", on_error: "#601410", error_container: "#8C1D18", on_error_container: "#F9DEDC",
        surface: "#141218", on_surface: "#E6E0E9", surface_variant: "#49454E", on_surface_variant: "#CAC4CF",
        surface_dim: "#141218", surface_bright: "#3B383E",
        surface_container_lowest: "#0F0D13", surface_container_low: "#1D1B20", surface_container: "#211F26",
        surface_container_high: "#2B2930", surface_container_highest: "#36343B",
        outline: "#948F99", outline_variant: "#49454F", shadow: "#000000", scrim: "#000000",
        inverse_surface: "#E6E0E9", inverse_on_surface: "#322F35",
        red: "#FFB4AB", green: "#A8D5A2", yellow: "#E9C46A", blue: "#A5C8FF", magenta: "#F0B3E8", cyan: "#8FD3D6"
    })
    property var scheme: fallback

    function reload() { colorsFile.reload(); }

    FileView {
        id: colorsFile
        path: Paths.colorsFile
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try { root.scheme = Object.assign({}, root.fallback, JSON.parse(text())); }
            catch (e) { console.warn("Theme: bad colors.json:", e); }
        }
    }

    function c(name) { return scheme[name] ?? fallback[name]; }
    readonly property bool isDark: (scheme.mode ?? "dark") !== "light"

    property color primary: c("primary")
    property color primaryText: c("on_primary")
    property color primaryContainer: c("primary_container")
    property color primaryContainerText: c("on_primary_container")
    property color inversePrimary: c("inverse_primary")
    property color secondary: c("secondary")
    property color secondaryText: c("on_secondary")
    property color secondaryContainer: c("secondary_container")
    property color secondaryContainerText: c("on_secondary_container")
    property color tertiary: c("tertiary")
    property color tertiaryText: c("on_tertiary")
    property color tertiaryContainer: c("tertiary_container")
    property color tertiaryContainerText: c("on_tertiary_container")
    property color error: c("error")
    property color errorText: c("on_error")
    property color errorContainer: c("error_container")
    property color errorContainerText: c("on_error_container")
    property color surface: c("surface")
    property color surfaceText: c("on_surface")
    property color surfaceVariant: c("surface_variant")
    property color surfaceVariantText: c("on_surface_variant")
    property color surfaceBright: c("surface_bright")
    property color surfaceContainerLowest: c("surface_container_lowest")
    property color surfaceContainerLow: c("surface_container_low")
    property color surfaceContainer: c("surface_container")
    property color surfaceContainerHigh: c("surface_container_high")
    property color surfaceContainerHighest: c("surface_container_highest")
    property color outline: c("outline")
    property color outlineVariant: withAlpha(c("outline_variant"), 0.6)
    property color shadow: c("shadow")
    property color scrim: c("scrim")
    property color inverseSurface: c("inverse_surface")
    property color inverseSurfaceText: c("inverse_on_surface")
    property color red: c("red")
    property color green: c("green")
    property color yellow: c("yellow")
    property color blue: c("blue")

    // palette swaps cross-fade everywhere at once
    Behavior on primary { ColorAnimation { duration: 600 } }
    Behavior on primaryText { ColorAnimation { duration: 600 } }
    Behavior on primaryContainer { ColorAnimation { duration: 600 } }
    Behavior on primaryContainerText { ColorAnimation { duration: 600 } }
    Behavior on secondary { ColorAnimation { duration: 600 } }
    Behavior on secondaryContainer { ColorAnimation { duration: 600 } }
    Behavior on secondaryContainerText { ColorAnimation { duration: 600 } }
    Behavior on tertiary { ColorAnimation { duration: 600 } }
    Behavior on tertiaryContainer { ColorAnimation { duration: 600 } }
    Behavior on surface { ColorAnimation { duration: 600 } }
    Behavior on surfaceText { ColorAnimation { duration: 600 } }
    Behavior on surfaceVariantText { ColorAnimation { duration: 600 } }
    Behavior on surfaceContainerLow { ColorAnimation { duration: 600 } }
    Behavior on surfaceContainer { ColorAnimation { duration: 600 } }
    Behavior on surfaceContainerHigh { ColorAnimation { duration: 600 } }
    Behavior on surfaceContainerHighest { ColorAnimation { duration: 600 } }
    Behavior on outline { ColorAnimation { duration: 600 } }
    Behavior on outlineVariant { ColorAnimation { duration: 600 } }

    // state layers (M3)
    readonly property real stateLayerHover: 0.08
    readonly property real stateLayerPressed: 0.12

    // ---------------------------------------------------------------- shape / type
    readonly property real spacingXXS: 2
    readonly property real spacingXS: 4
    readonly property real spacingS: 8
    readonly property real spacingM: 12
    readonly property real spacingL: 16
    readonly property real spacingXL: 24
    readonly property real cornerScale: Settings.data.cornerScale
    readonly property real radiusS: 8 * cornerScale
    readonly property real radiusM: 12 * cornerScale
    readonly property real radiusL: 16 * cornerScale
    readonly property real radiusXL: 24 * cornerScale
    readonly property real radiusXXL: 32 * cornerScale

    readonly property string font: "Inter"
    readonly property string monoFont: "JetBrainsMono Nerd Font"
    readonly property string iconFont: "Material Symbols Rounded"
    readonly property real fontSizeXSmall: 10
    readonly property real fontSizeSmall: 12
    readonly property real fontSizeMedium: 13
    readonly property real fontSizeLarge: 16
    readonly property real fontSizeXLarge: 20
    readonly property real fontSizeHeadline: 28
    readonly property real fontSizeDisplay: 64
    readonly property real iconSize: 18

    // Translucent panels let Hyprland's layer blur (Settings -> Blur style) show through.
    // Settings -> Panel transparency sets it; 0.35 is the floor because Hyprland skips blurring
    // pixels below the layer rules' ignore_alpha (0.25) and text needs some backing.
    readonly property real panelAlpha: Math.max(0.35, Math.min(1, Settings.data.panelOpacity ?? 0.75))
    // surfaces inside a panel (tiles, fields, cards) stay a little more solid for legibility
    readonly property real tileAlpha: 1 - (1 - panelAlpha) * 0.6
    function glass(c) { return withAlpha(c, panelAlpha); }
    function tile(c) { return withAlpha(c, tileAlpha); }

    // ---------------------------------------------------------------- bar geometry
    readonly property real barHeight: 40
    readonly property real barGap: 6
    readonly property real pillHeight: barHeight - 2 * spacingXS
    readonly property bool barAtBottom: Settings.data.bar.position === "bottom"

    // ---------------------------------------------------------------- motion
    // M3 expressive curves (bezier control points + end point)
    readonly property var curveFastSpatial: [0.42, 1.67, 0.21, 0.9, 1, 1]
    readonly property var curveDefaultSpatial: [0.38, 1.21, 0.22, 1, 1, 1]
    readonly property var curveEffects: [0.34, 0.8, 0.34, 1, 1, 1]
    readonly property var curveEmphasized: [0.05, 0.7, 0.1, 1, 1, 1]
    readonly property real motion: Settings.data.animations ? 1 : 0.001
    readonly property int durFastSpatial: 350 * motion
    readonly property int durDefaultSpatial: 500 * motion
    readonly property int durEffects: 200 * motion
    readonly property int durPanel: 420 * motion

    function withAlpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }
}
