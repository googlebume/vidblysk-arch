import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit
import QtQuick
import Quickshell.Io
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

Scope { // Scope
    id: root
    property bool detach: false
    property bool pin: false
    property Component contentComponent: SidebarLeftContent {}
    property Item sidebarContent

    function toggleDetach() {
        root.detach = !root.detach;
    }

    Process { // Dodge cursor away, pin, move cursor back
        id: pinWithFunnyHyprlandWorkaroundProc
        property var hook: null
        property int cursorX;
        property int cursorY;
        function doIt() {
            command = ["hyprctl", "cursorpos"]
            hook = (output) => {
                cursorX = parseInt(output.split(",")[0]);
                cursorY = parseInt(output.split(",")[1]);
                doIt2();
            }
            running = true;
        }
        function doIt2(output) {
            command = ["bash", "-c", "hyprctl dispatch 'hl.dsp.cursor.move({x=9999,y=9999})'"];
            hook = () => {
                doIt3();
            }
            running = true;
        }
        function doIt3(output) {
            root.pin = !root.pin;
            command = ["bash", "-c", `sleep 0.01; hyprctl dispatch 'hl.dsp.cursor.move({x=${cursorX},y=${cursorY}})'`];
            hook = null
            running = true;
        }
        stdout: StdioCollector {
            onStreamFinished: {
                pinWithFunnyHyprlandWorkaroundProc.hook?.(text);
            }
        }
    }

    function togglePin() {
        if (!root.pin) pinWithFunnyHyprlandWorkaroundProc.doIt()
        else root.pin = !root.pin;
    }

    function build(): void { // Nothing is held before the first opening
        if (root.sidebarContent) return;
        root.sidebarContent = contentComponent.createObject(null, {
            "scopeRoot": root,
        });
        (root.detach ? detachedSidebarLoader : sidebarLoader).item.contentParent.children = [root.sidebarContent];
    }
    Component.onCompleted: if (GlobalStates.sidebarLeftOpen) build()
    Component.onDestruction: sidebarContent?.destroy()
    Connections {
        target: GlobalStates
        function onSidebarLeftOpenChanged() {
            if (!GlobalStates.sidebarLeftOpen) return;
            root.build();
            root.sidebarContent.focusActiveItem();
        }
    }

    Binding { // A window, or a sidebar that pushes windows aside, shouldn't come and go with the pointer
        target: GlobalStates.sidebarLeftPeek
        property: "enabled"
        value: !root.detach && !root.pin
    }

    onDetachChanged: {
        GlobalStates.sidebarLeftPeek.pin();
        root.build();
        if (root.detach) {
            GlobalFocusGrab.update(sidebarLoader.item, false, false) // Remove sidebar from the focus grab system
            sidebarContent.parent = null; // Detach content from sidebar
            sidebarLoader.active = false; // Unload sidebar
            detachedSidebarLoader.active = true; // Load detached window
            detachedSidebarLoader.item.contentParent.children = [sidebarContent];
        } else {
            sidebarContent.parent = null; // Detach content from window
            detachedSidebarLoader.active = false; // Unload detached window
            sidebarLoader.active = true; // Load sidebar
            sidebarLoader.item.contentParent.children = [sidebarContent];
        }
    }

    Loader {
        id: sidebarLoader
        active: true
        
        sourceComponent: PanelWindow { // Window
            id: panelWindow
            readonly property bool open: GlobalStates.sidebarLeftOpen
            visible: open || flow.held // Until it has flowed back into the button
            
            property bool extend: false
            property real sidebarWidth: panelWindow.extend ? Appearance.sizes.sidebarWidthExtended : Appearance.sizes.sidebarWidth
            property var contentParent: sidebarLeftBackground

            function hide() {
                GlobalStates.sidebarLeftOpen = false
            }

            exclusionMode: ExclusionMode.Normal
            exclusiveZone: root.pin && !flow.leaving ? sidebarWidth : 0
            implicitWidth: Appearance.sizes.sidebarWidthExtended + Appearance.sizes.elevationMargin
            WlrLayershell.namespace: "quickshell:sidebarLeft"
            // Hyprland 0.49: OnDemand is Exclusive, Exclusive just breaks click-outside-to-close
            WlrLayershell.keyboardFocus: peeking || flow.leaving ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand
            color: "transparent"

            anchors {
                top: true
                left: true
                bottom: true
            }

            mask: Region {
                item: flow.leaving ? null : panelWindow.peeking ? peekArea : place
            }

            readonly property bool peeking: GlobalStates.sidebarLeftPeek.active
            function updateGrab() {
                GlobalFocusGrab.update(panelWindow, GlobalStates.sidebarLeftOpen && !root.pin, peeking); // A pinned one stays when a click goes elsewhere
            }
            onVisibleChanged: updateGrab()
            onOpenChanged: if (visible) updateGrab()
            onPeekingChanged: updateGrab()
            readonly property bool pinned: root.pin
            onPinnedChanged: updateGrab()
            Connections {
                target: GlobalFocusGrab
                function onDismissed() {
                    if (!root.pin) panelWindow.hide();
                }
            }

            PanelFlow {
                id: flow
                target: sidebarLeftBackground
                kind: "sidebar"
                shown: panelWindow.open
                color: Appearance.glass.leftSidebar.color
                edge: Config.options.bar.vertical ? "left" : Config.options.bar.bottom ? "bottom" : "top"
                at: Config.options.bar.vertical ? -1 : GlobalStates.sidebarLeftCenter
            }
            Item { // For the mask, which would see the background as small as it is on its way
                id: place
                anchors.fill: sidebarLeftBackground
            }
            GlassRim { // Not inside the background, whose children get replaced
                anchors.fill: sidebarLeftBackground
                anchors.margins: sidebarLeftBackground.border.width
                radius: sidebarLeftBackground.radius - sidebarLeftBackground.border.width
                opacity: Math.min(1, Theme.glassRim) * flow.contentOpacity
                transform: flow.contentTransform
            }

            // Content
            StyledRectangularShadow {
                target: sidebarLeftBackground
                radius: sidebarLeftBackground.radius
                visible: !flow.on
            }
            Rectangle {
                id: sidebarLeftBackground
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.topMargin: Appearance.sizes.hyprlandGapsOut
                anchors.leftMargin: Appearance.sizes.hyprlandGapsOut
                width: panelWindow.sidebarWidth - Appearance.sizes.hyprlandGapsOut - Appearance.sizes.elevationMargin
                height: parent.height - Appearance.sizes.hyprlandGapsOut * 2
                color: flow.on ? "transparent" : Appearance.glass.leftSidebar.color
                layer.enabled: flow.moving
                layer.smooth: true
                opacity: flow.contentOpacity
                transform: flow.contentTransform
                border.width: flow.on ? 0 : 1
                border.color: Appearance.colors.colLayer0Border
                radius: Appearance.rounding.screenRounding - Appearance.sizes.hyprlandGapsOut + 1

                Behavior on width { SSpring { response: 0.4; epsilon: 0.5 } }

                HoverHandler {
                    parent: sidebarLeftBackground.parent ?? sidebarLeftBackground // Also the gap at the screen edge
                    enabled: panelWindow.visible && !flow.leaving // Forgets the pointer when the sidebar hides under it
                    onHoveredChanged: GlobalStates.sidebarLeftPeek.inPanel = hovered
                }

                Keys.onPressed: (event) => {
                    if (event.key === Qt.Key_Escape) {
                        panelWindow.hide();
                    }
                    if (event.modifiers === Qt.ControlModifier) {
                        if (event.key === Qt.Key_O) {
                            panelWindow.extend = !panelWindow.extend;
                        } else if (event.key === Qt.Key_D) {
                            root.toggleDetach();
                        } else if (event.key === Qt.Key_P) {
                            root.togglePin();
                        }
                        event.accepted = true;
                    }
                }
            }

            MouseArea { // Any click inside pins the sidebar and still reaches what is under it
                id: peekArea
                anchors {
                    top: parent.top
                    bottom: parent.bottom
                    left: parent.left
                    right: sidebarLeftBackground.right
                }
                enabled: panelWindow.peeking
                acceptedButtons: Qt.AllButtons
                cursorShape: undefined // Of what is below
                onPressed: event => {
                    event.accepted = false;
                    GlobalStates.sidebarLeftPeek.pin();
                }
            }
        }
    }

    Loader {
        id: detachedSidebarLoader
        active: false

        sourceComponent: FloatingWindow {
            id: detachedSidebarRoot
            property var contentParent: detachedSidebarBackground
            color: "transparent"

            visible: GlobalStates.sidebarLeftOpen
            onVisibleChanged: {
                if (!visible && root.detach) GlobalStates.sidebarLeftOpen = false; // Not while it goes back to the panel
            }
            
            Rectangle {
                id: detachedSidebarBackground
                anchors.fill: parent
                color: Appearance.glass.leftSidebar.color

                Keys.onPressed: (event) => {
                    if (event.modifiers === Qt.ControlModifier) {
                        if (event.key === Qt.Key_D) {
                            root.toggleDetach();
                        }
                        event.accepted = true;
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "sidebarLeft"

        function toggle(): void {
            GlobalStates.sidebarLeftPeek.click()
        }

        function close(): void {
            GlobalStates.sidebarLeftOpen = false
        }

        function open(): void {
            GlobalStates.sidebarLeftPeek.show()
        }
    }

    GlobalShortcut {
        name: "sidebarLeftToggle"
        description: "Toggles left sidebar on press"

        onPressed: {
            GlobalStates.sidebarLeftPeek.click();
        }
    }

    GlobalShortcut {
        name: "sidebarLeftOpen"
        description: "Opens left sidebar on press"

        onPressed: {
            GlobalStates.sidebarLeftPeek.show();
        }
    }

    GlobalShortcut {
        name: "sidebarLeftClose"
        description: "Closes left sidebar on press"

        onPressed: {
            GlobalStates.sidebarLeftOpen = false;
        }
    }

    GlobalShortcut {
        name: "sidebarLeftToggleDetach"
        description: "Detach left sidebar into a window/Attach it back"

        onPressed: {
            root.detach = !root.detach;
        }
    }

}
