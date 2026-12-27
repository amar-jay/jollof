// Hyprland dispatch helpers that work with both the Lua (0.57+) and legacy dispatchers.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

Singleton {
    function dsp(lua, legacy) {
        Hyprland.dispatch(Hyprland.usingLua ? lua : legacy);
    }
    function focusWorkspace(id) {
        dsp(`hl.dsp.focus({ workspace = ${JSON.stringify(String(id))} })`, `workspace ${id}`);
    }
    function focusWindow(address) {
        const a = address.startsWith("0x") ? address : "0x" + address;
        dsp(`hl.dsp.focus({ window = "address:${a}" })`, `focuswindow address:${a}`);
    }
    function moveWindowToWorkspace(address, ws) {
        const a = address.startsWith("0x") ? address : "0x" + address;
        dsp(`hl.dsp.window.move({ workspace = ${JSON.stringify(String(ws))}, window = "address:${a}" })`,
            `movetoworkspacesilent ${ws},address:${a}`);
    }
    function closeWindow(address) {
        const a = address.startsWith("0x") ? address : "0x" + address;
        dsp(`hl.dsp.window.close({ window = "address:${a}" })`, `closewindow address:${a}`);
    }
    function exit() { dsp("hl.dsp.exit()", "exit"); }
    function dpms(on) { dsp(`hl.dsp.dpms({ action = "${on ? "on" : "off"}" })`, `dpms ${on ? "on" : "off"}`); }
    function exec(cmd) { Quickshell.execDetached(["sh", "-c", cmd]); }

    // Start a desktop entry. DesktopEntry.execute() ignores Terminal=true, so terminal apps
    // (btop, nvim, htop, ...) are wrapped in the configured terminal instead.
    function launch(entry) {
        if (!entry) return;
        if (!entry.runInTerminal) { entry.execute(); return; }
        Quickshell.execDetached({
            command: [Settings.data.apps.terminal, "-e"].concat(entry.command),
            workingDirectory: entry.workingDirectory || Paths.home
        });
    }
}
