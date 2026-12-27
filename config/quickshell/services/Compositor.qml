// Compositor-side appearance chosen in Settings (currently the blur style). Changes apply
// instantly through `hyprctl eval`, and are saved to ~/.local/state/jollof/hypr-settings.lua,
// which hypr/jollof/look.lua reads, so they survive Hyprland reloads (e.g. on theme changes).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root

    // Settings value -> Hyprland blur variant ("off" disables blur).
    readonly property var styles: [
        { id: "off",     label: "Off",      variant: "kawase",  note: "No blur; lightest on the GPU" },
        { id: "kawase",  label: "Standard", variant: "kawase",  note: "Dual-Kawase blur with grain" },
        { id: "frost",   label: "Frost",    variant: "frost",   note: "Frosted-glass texture" },
        { id: "acrylic", label: "Acrylic",  variant: "acrylic", note: "Curved lens edges, tinted" },
        { id: "prism",   label: "Prism",    variant: "prism",   note: "Faceted glass, rainbow edges" },
        { id: "aurora",  label: "Aurora",   variant: "aurora",  note: "Animated curtains (more GPU)" },
        { id: "haze",    label: "Haze",     variant: "haze",    note: "Pearlescent sheen" }
    ]
    readonly property string blurStyle: Settings.data.blurStyle
    readonly property real blurStrength: Settings.data.blurStrength

    // Blur strength 0..1 -> Kawase radius and passes. Lighter blur keeps soft shapes behind the
    // glass, which is what makes the frosted styles read as frosted; heavier blur flattens it.
    function blurGeometry(strength) {
        const s = Math.max(0, Math.min(1, strength));
        return { size: Math.round(3 + 6 * s), passes: s < 0.15 ? 1 : s < 0.6 ? 2 : 3 };
    }
    function strengthLabel(strength) { return strength < 0.34 ? "Light" : strength < 0.67 ? "Medium" : "Strong"; }

    function apply() {
        if (!Settings.ready || !Hyprland.usingLua) return;
        // read the settings themselves: bindings derived from them may lag inside change handlers
        const s = styles.find(x => x.id === Settings.data.blurStyle) ?? styles[1];
        const g = blurGeometry(Settings.data.blurStrength ?? 0.5);
        const blur = `{ enabled = ${s.id !== "off"}, variant = "${s.variant}", size = ${g.size}, passes = ${g.passes} }`;
        state.setText("-- Written by the jollof shell (Settings -> Appearance); read by hypr/jollof/look.lua.\n"
                      + `return { blur = ${blur} }\n`);
        Quickshell.execDetached(["hyprctl", "eval", `hl.config({ decoration = { blur = ${blur} } })`]);
    }

    // coalesce slider drags into a few hyprctl calls
    Timer { id: debounce; interval: 60; onTriggered: root.apply() }
    onBlurStyleChanged: debounce.restart()
    onBlurStrengthChanged: debounce.restart()
    Component.onCompleted: debounce.restart()   // Settings may already be loaded by now
    Connections {
        target: Settings
        function onReadyChanged() { debounce.restart(); }
    }

    FileView {
        id: state
        path: Paths.state + "/jollof/hypr-settings.lua"
        printErrors: false
        atomicWrites: true
    }
}
