import qs
import qs.services
import qs.modules.common
import QtQuick
import Quickshell.Io
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    property int sidebarWidth: Appearance.sizes.sidebarWidth
    property bool lingers: false // The content is needed until the panel is gone

    PanelWindow {
        id: panelWindow
        readonly property bool open: GlobalStates.sidebarRightOpen
        readonly property bool leaving: sidebarContentLoader.item?.flow.leaving ?? false // Flows back into the button
        visible: open || (sidebarContentLoader.item?.flow.held ?? false) // Not `leaving`: it is false for a moment when `open` turns

        function hide() {
            GlobalStates.sidebarRightOpen = false;
        }

        exclusiveZone: 0
        implicitWidth: sidebarWidth
        WlrLayershell.namespace: "quickshell:sidebarRight"
        WlrLayershell.keyboardFocus: GlobalStates.sidebarRightOpen && !peeking ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        color: "transparent"

        anchors {
            top: true
            right: true
            bottom: true
        }

        readonly property bool peeking: GlobalStates.sidebarRightPeek.active
        function updateGrab() {
            GlobalFocusGrab.update(panelWindow, GlobalStates.sidebarRightOpen, peeking);
        }
        onVisibleChanged: updateGrab()
        onOpenChanged: if (visible) updateGrab()
        mask: leaving ? nowhere : null
        Region { id: nowhere }
        onPeekingChanged: updateGrab()
        Connections {
            target: GlobalFocusGrab
            function onDismissed() {
                panelWindow.hide();
            }
        }

        Loader {
            id: sidebarContentLoader
            active: GlobalStates.sidebarRightOpen || root.lingers || Config?.options.sidebar.keepRightSidebarLoaded
            anchors {
                fill: parent
                margins: Appearance.sizes.hyprlandGapsOut
                leftMargin: Appearance.sizes.elevationMargin
            }
            width: sidebarWidth - Appearance.sizes.hyprlandGapsOut - Appearance.sizes.elevationMargin
            height: parent.height - Appearance.sizes.hyprlandGapsOut * 2

            focus: GlobalStates.sidebarRightOpen
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    panelWindow.hide();
                }
            }

            sourceComponent: SidebarRightContent {
                flow.onHeldChanged: root.lingers = flow.held
                Component.onDestruction: root.lingers = false
            }

            HoverHandler {
                parent: sidebarContentLoader.parent ?? sidebarContentLoader // Also the gap at the screen edge
                enabled: panelWindow.visible // Forgets the pointer when the sidebar hides under it
                onHoveredChanged: GlobalStates.sidebarRightPeek.inPanel = hovered
            }
        }

        MouseArea { // Any click inside pins the sidebar and still reaches what is under it
            anchors.fill: parent
            enabled: panelWindow.peeking
            acceptedButtons: Qt.AllButtons
            cursorShape: undefined // Of what is below
            onPressed: event => {
                event.accepted = false;
                GlobalStates.sidebarRightPeek.pin();
            }
        }
    }

    IpcHandler {
        target: "sidebarRight"

        function toggle(): void {
            GlobalStates.sidebarRightPeek.click();
        }

        function close(): void {
            GlobalStates.sidebarRightOpen = false;
        }

        function open(): void {
            GlobalStates.sidebarRightPeek.show();
        }
    }

    GlobalShortcut {
        name: "sidebarRightToggle"
        description: "Toggles right sidebar on press"

        onPressed: {
            GlobalStates.sidebarRightPeek.click();
        }
    }
    GlobalShortcut {
        name: "sidebarRightOpen"
        description: "Opens right sidebar on press"

        onPressed: {
            GlobalStates.sidebarRightPeek.show();
        }
    }
    GlobalShortcut {
        name: "sidebarRightClose"
        description: "Closes right sidebar on press"

        onPressed: {
            GlobalStates.sidebarRightOpen = false;
        }
    }
}
