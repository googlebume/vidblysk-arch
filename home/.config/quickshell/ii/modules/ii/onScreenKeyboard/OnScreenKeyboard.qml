import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.overlay
import qs.kit
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

Scope { // Scope
    id: root
    property bool pinned: Config.options?.osk.pinnedOnStartup ?? false
    property bool lingers: false // The window is needed until the panel is gone

    component OskControlButton: OverlayButton {
        Layout.alignment: Qt.AlignHCenter
        size: 40
        radius: Theme.concentric(Appearance.rounding.large, 10) // Same as the keys
        focusable: false
    }

    Loader {
        id: oskLoader
        active: GlobalStates.oskOpen || root.lingers
        Connections {
            target: GlobalStates
            function onOskOpenChanged() { if (!GlobalStates.oskOpen) Ydotool.releaseAllKeys(); }
        }
        
        sourceComponent: PanelWindow { // Window
            id: oskRoot
            visible: oskLoader.active && !GlobalStates.screenLocked
            readonly property bool leaving: flow.leaving

            anchors {
                bottom: true
                left: true
                right: true
            }

            function hide() {
                GlobalStates.oskOpen = false
            }
            exclusiveZone: root.pinned && !leaving ? implicitHeight - Appearance.sizes.hyprlandGapsOut : 0
            implicitWidth: oskBackground.width + Appearance.sizes.elevationMargin * 2
            implicitHeight: oskBackground.height + Appearance.sizes.elevationMargin * 2
            WlrLayershell.namespace: "quickshell:osk"
            WlrLayershell.layer: WlrLayer.Overlay
            // Hyprland 0.49: Focus is always exclusive and setting this breaks mouse focus grab
            // WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"

            mask: leaving ? nowhere : shape
            Region { id: nowhere }
            Region { // Not `item`: that would count the transform of the drop
                id: shape
                x: oskBackground.x; y: oskBackground.y
                width: oskBackground.width; height: oskBackground.height
            }

            // Make it usable with other panels
            Component.onCompleted: {
                GlobalFocusGrab.addPersistent(oskRoot);
            }
            Component.onDestruction: {
                GlobalFocusGrab.removePersistent(oskRoot);
                root.lingers = false;
            }
            onLeavingChanged: {
                if (leaving) GlobalFocusGrab.removePersistent(oskRoot);
                else if (GlobalStates.oskOpen) GlobalFocusGrab.addPersistent(oskRoot);
            }

            // Background
            StyledRectangularShadow {
                target: oskBackground
                visible: !flow.on
            }
            PanelFlow {
                id: flow
                target: oskBackground
                kind: "keyboard"
                shown: GlobalStates.oskOpen
                color: Appearance.glass.osk.color
                edge: "bottom"
                gap: Appearance.sizes.elevationMargin
                depth: Appearance.sizes.elevationMargin / 2 // The window ends there, a larger shadow would be cut
                onHeldChanged: root.lingers = held
            }
            Rectangle {
                id: oskBackground
                anchors.centerIn: parent
                color: flow.on ? "transparent" : Appearance.glass.osk.color
                layer.enabled: flow.moving
                layer.smooth: true
                opacity: flow.contentOpacity
                transform: flow.contentTransform
                radius: Appearance.rounding.large
                border.width: flow.on ? 0 : 1
                border.color: Appearance.colors.colLayer0Border
                property real padding: 10

                GlassRim {}

                implicitWidth: oskRowLayout.implicitWidth + padding * 2
                implicitHeight: oskRowLayout.implicitHeight + padding * 2

                Keys.onPressed: (event) => { // Esc to close
                    if (event.key === Qt.Key_Escape) {
                        oskRoot.hide()
                    }
                }

                RowLayout {
                    id: oskRowLayout
                    anchors.centerIn: parent
                    spacing: 5
                    ColumnLayout {
                        spacing: 5
                        OskControlButton {
                            icon: "keep"
                            label: Translation.tr("Pin")
                            checkable: true
                            toggled: root.pinned
                            onClicked: root.pinned = !root.pinned
                        }
                        OskControlButton {
                            visible: HyprlandXkb.layoutCodes.length > 1
                            icon: "language"
                            label: Translation.tr("Next keyboard layout")
                            onClicked: Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"])
                        }
                        OskControlButton {
                            icon: "keyboard_hide"
                            label: Translation.tr("Hide keyboard")
                            onClicked: oskRoot.hide()
                        }
                    }
                    Rectangle {
                        Layout.topMargin: 20
                        Layout.bottomMargin: 20
                        Layout.fillHeight: true
                        implicitWidth: 1
                        color: Theme.separator
                    }
                    OskContent {
                        id: oskContent
                        Layout.fillWidth: true
                        keyRadius: Theme.concentric(oskBackground.radius, oskBackground.padding)
                    }
                }
            }

        }
    }

    IpcHandler {
        target: "osk"

        function toggle(): void {
            GlobalStates.oskOpen = !GlobalStates.oskOpen;
        }

        function close(): void {
            GlobalStates.oskOpen = false
        }

        function open(): void {
            GlobalStates.oskOpen = true
        }
    }

    GlobalShortcut {
        name: "oskToggle"
        description: "Toggles on screen keyboard on press"

        onPressed: {
            GlobalStates.oskOpen = !GlobalStates.oskOpen;
        }
    }

    GlobalShortcut {
        name: "oskOpen"
        description: "Opens on screen keyboard on press"

        onPressed: {
            GlobalStates.oskOpen = true
        }
    }

    GlobalShortcut {
        name: "oskClose"
        description: "Closes on screen keyboard on press"

        onPressed: {
            GlobalStates.oskOpen = false
        }
    }

}
