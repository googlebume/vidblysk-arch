import qs
import qs.services
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    property bool lingers: false // The window is needed until the panel is gone

    Loader {
        id: wallpaperSelectorLoader
        active: GlobalStates.wallpaperSelectorOpen || root.lingers

        sourceComponent: PanelWindow {
            id: panelWindow
            readonly property HyprlandMonitor monitor: Hyprland.monitorFor(panelWindow.screen)
            property bool monitorIsFocused: (Hyprland.focusedMonitor?.id == monitor?.id)

            readonly property bool leaving: content.flow.leaving

            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:wallpaperSelector"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: leaving ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand
            color: "transparent"

            anchors.top: true
            readonly property real place: Config?.options.bar.vertical ? Appearance.sizes.hyprlandGapsOut : Appearance.sizes.barHeight + Appearance.sizes.hyprlandGapsOut
            // Without a menu bar at the top the drop comes from the edge of the screen, so the window begins there
            readonly property real above: content.flow.on && (Config.options.bar.vertical || Config.options.bar.bottom) ? place : 0
            margins.top: place - above

            mask: leaving ? nowhere : shape
            Region { id: nowhere }
            Region { id: shape; item: content }

            implicitHeight: Appearance.sizes.wallpaperSelectorHeight + above
            implicitWidth: Appearance.sizes.wallpaperSelectorWidth

            Component.onCompleted: {
                GlobalFocusGrab.addDismissable(panelWindow);
            }
            Component.onDestruction: {
                GlobalFocusGrab.removeDismissable(panelWindow);
                root.lingers = false;
            }
            onLeavingChanged: {
                if (leaving) GlobalFocusGrab.removeDismissable(panelWindow);
                else if (GlobalStates.wallpaperSelectorOpen) GlobalFocusGrab.addDismissable(panelWindow);
            }
            Connections {
                target: GlobalFocusGrab
                function onDismissed() {
                    GlobalStates.wallpaperSelectorOpen = false;
                }
            }

            WallpaperSelectorContent {
                id: content
                anchors { fill: parent; topMargin: panelWindow.above }
                flow.gap: Appearance.sizes.elevationMargin + panelWindow.above
                flow.onHeldChanged: root.lingers = flow.held
                monitorIsFocused: panelWindow.monitorIsFocused
                windowAt: Qt.point(((panelWindow.screen?.width ?? 0) - panelWindow.width) / 2, panelWindow.place)
            }
        }
    }

    function toggleWallpaperSelector() {
        if (Config.options.wallpaperSelector.useSystemFileDialog) {
            Wallpapers.openFallbackPicker(Appearance.m3colors.darkmode);
            return;
        }
        GlobalStates.wallpaperSelectorOpen = !GlobalStates.wallpaperSelectorOpen
    }

    IpcHandler {
        target: "wallpaperSelector"

        function toggle(): void {
            root.toggleWallpaperSelector();
        }

        function random(): void {
            Wallpapers.randomFromCurrentFolder();
        }
    }

    GlobalShortcut {
        name: "wallpaperSelectorToggle"
        description: "Toggle wallpaper selector"
        onPressed: {
            root.toggleWallpaperSelector();
        }
    }

    GlobalShortcut {
        name: "wallpaperSelectorRandom"
        description: "Select random wallpaper in current folder"
        onPressed: {
            Wallpapers.randomFromCurrentFolder();
        }
    }
}
