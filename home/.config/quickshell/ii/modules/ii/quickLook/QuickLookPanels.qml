pragma ComponentBehavior: Bound
import qs
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

/** The windows of QuickLook.qml: the small picture in the corner and the quick look. Neither exists while there is nothing to show. */
Scope {
    id: root
    function screenOf(name: string): ShellScreen {
        return Quickshell.screens.find(s => s.name === (name || Hyprland.focusedMonitor?.name)) ?? Quickshell.screens[0] ?? null;
    }

    Component.onCompleted: QuickLook.sweep()

    Loader {
        id: corner
        active: QuickLook.snip !== null && !GlobalStates.regionSelectorOpen || QuickLook.carrying
        sourceComponent: SnipThumbnail { screen: root.screenOf(QuickLook.snip?.screen ?? "") }
    }
    Loader {
        id: look
        active: QuickLook.shown !== null
        sourceComponent: QuickLookWindow { screen: root.screenOf(QuickLook.shown?.screen ?? "") }
    }

    // As in shell.qml for other panels: what is left of a picture is swept once nothing is on the screen
    readonly property bool present: corner.active || look.active
    onPresentChanged: present ? tidy.stop() : tidy.restart()
    Timer { id: tidy; interval: 3000; onTriggered: gc() }

    IpcHandler {
        target: "quickLook"
        function open(path: string): string { return QuickLook.open(path, null) ? "ok" : "a full path is needed"; }
        function last(): void { root.last(); }
        function close(): void { QuickLook.close(); }
    }
    function last(): void { (corner.item as SnipThumbnail)?.openLook(); }
    GlobalShortcut {
        name: "quickLookLast"
        description: "Opens the picture of the last snip while it is in the corner"
        onPressed: root.last()
    }
}
