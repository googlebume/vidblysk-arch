pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.modules.common

/**
 * Minimize and zoom of the active window. A minimized window waits in a hidden workspace, see hypr/custom/windows.lua.
 * The main shell does it with an animation (modules/ii/minimize), so the settings window asks it as well.
 */
Singleton {
    id: root

    // Windows that draw the three buttons themselves. The same list is in qtstyle/appleglass.cpp
    readonly property var ownControls: /^(org\.quickshell|org\.freedesktop\.impl\.portal\.desktop\.kde|org\.kde\..+|systemsettings|kcm_.*|pavucontrol-qt|qt6ct)$/

    function hasOwnControls(appId: string): bool {
        return Config.options.windows.showTitlebar && ownControls.test(appId);
    }
    function minimize(): void {
        Hyprland.dispatch(`hl.dsp.global("quickshell:windowMinimize")`);
    }

    // Goes to a window, a minimized one first comes out of the dock
    signal openRequested(string address)
    function open(address: string): void {
        if (HyprlandData.windowByAddress[address]?.workspace.name === "special:minimized") openRequested(address);
        else Hyprland.dispatch(`hl.dsp.focus({ window = "address:${address}" })`);
    }
    function openToplevel(toplevel: var): void {
        if (toplevel.HyprlandToplevel) open(`0x${toplevel.HyprlandToplevel.address}`);
        else toplevel.activate();
    }

    // Docks by the name of their screen
    property var docks: ({})
    function dockSpot(screen: var, appId: string): rect {
        return docks[screen.name]?.spot(appId) ?? Qt.rect(screen.width / 2 - 24, screen.height, 48, 48);
    }

    function zoom(): void {
        Hyprland.dispatch(`hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })`);
    }
}
