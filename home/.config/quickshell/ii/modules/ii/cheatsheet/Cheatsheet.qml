pragma ComponentBehavior: Bound
import "periodic_table.js" as PTable
import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import Quickshell.Io
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

Scope { // Scope
    id: root
    property bool open: false
    property bool lingers: false // The window is needed until the panel is gone
    property var tabButtonList: [
        {
            "icon": "keyboard",
            "name": Translation.tr("Keyboard shortcuts")
        },
        {
            "icon": "experiment",
            "name": Translation.tr("Elements")
        },
    ]

    Loader {
        id: cheatsheetLoader
        active: root.open || root.lingers

        sourceComponent: PanelWindow { // Window
            id: cheatsheetRoot
            visible: cheatsheetLoader.active
            readonly property bool leaving: flow.leaving

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            function hide() {
                root.open = false;
            }
            exclusiveZone: 0
            WlrLayershell.namespace: "quickshell:cheatsheet"
            // From the start it makes the window take its sweet time to open. Without it Esc and other keys do not come
            property bool settled: false
            WlrLayershell.keyboardFocus: settled && !leaving ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
            Timer { running: true; interval: 60; onTriggered: cheatsheetRoot.settled = true }
            color: "transparent"

            mask: leaving ? nowhere : shape
            Region { id: nowhere }
            Region { // Not `item`: that would count the transform of the drop
                id: shape
                x: cheatsheetBackground.x; y: cheatsheetBackground.y
                width: cheatsheetBackground.width; height: cheatsheetBackground.height
            }

            Component.onCompleted: {
                GlobalFocusGrab.addDismissable(cheatsheetRoot);
            }
            Component.onDestruction: {
                GlobalFocusGrab.removeDismissable(cheatsheetRoot);
                root.lingers = false;
            }
            onLeavingChanged: {
                if (leaving) GlobalFocusGrab.removeDismissable(cheatsheetRoot);
                else if (root.open) GlobalFocusGrab.addDismissable(cheatsheetRoot);
            }
            Connections {
                target: GlobalFocusGrab
                function onDismissed() {
                    cheatsheetRoot.hide();
                }
            }

            // Background
            StyledRectangularShadow {
                target: cheatsheetBackground
                visible: !flow.on
            }
            PanelFlow {
                id: flow
                target: cheatsheetBackground
                kind: "sheet"
                shown: root.open
                color: Appearance.glass.cheatsheet.color
                edge: "middle"
                depth: Appearance.sizes.elevationMargin / 2 // As StyledRectangularShadow
                onHeldChanged: root.lingers = held
            }
            Rectangle {
                id: cheatsheetBackground
                readonly property real padding: 20
                readonly property real gap: 15
                // The sizes of the table are known before it is built, so the window does not jump when it comes
                readonly property int columns: PTable.elements[0].length
                readonly property int rows: PTable.elements.length + PTable.series.length
                readonly property real tileSide: Math.min(70, (cheatsheetRoot.screen.width * 0.94 - padding * 2) / columns - 6, (cheatsheetRoot.screen.height * 0.86 - padding * 2 - tabBar.height - gap - 32) / rows - 6)

                anchors.centerIn: parent
                focus: true
                color: flow.on ? "transparent" : Appearance.glass.cheatsheet.color
                layer.enabled: flow.moving
                layer.smooth: true
                opacity: flow.contentOpacity
                transform: flow.contentTransform
                border.width: flow.on ? 0 : 1
                border.color: Appearance.colors.colLayer0Border
                radius: Appearance.rounding.verylarge
                implicitWidth: Math.max(keybindsPage.implicitWidth, columns * (tileSide + 6) - 6) + padding * 2
                implicitHeight: Math.max(keybindsPage.implicitHeight, rows * (tileSide + 6) - 12 + 32) + tabBar.height + gap + padding * 2

                GlassRim {}

                function show(tab: int): void { swipeView.currentIndex = (tab + root.tabButtonList.length) % root.tabButtonList.length; }
                Keys.onPressed: event => { // Esc to close
                    const ctrl = event.modifiers & Qt.ControlModifier, at = swipeView.currentIndex;
                    if (event.key === Qt.Key_Escape) cheatsheetRoot.hide();
                    else if (ctrl && event.key === Qt.Key_PageDown) show(Math.min(at + 1, root.tabButtonList.length - 1));
                    else if (ctrl && event.key === Qt.Key_PageUp) show(Math.max(at - 1, 0));
                    else if (ctrl && event.key === Qt.Key_Tab) show(at + 1);
                    else if (ctrl && event.key === Qt.Key_Backtab) show(at - 1);
                    else if (at === 0 && event.key === Qt.Key_Left) keybindsPage.scroll(-240);
                    else if (at === 0 && event.key === Qt.Key_Right) keybindsPage.scroll(240);
                    else return;
                    event.accepted = true;
                }

                WindowControls {
                    closeOnly: true
                    anchors { top: parent.top; left: parent.left; margins: 12 }
                    onCloseRequested: cheatsheetRoot.hide()
                }
                STabBar {
                    id: tabBar
                    anchors { top: parent.top; topMargin: cheatsheetBackground.padding; horizontalCenter: parent.horizontalCenter }
                    controlSize: "large"
                    label: Translation.tr("Tabs")
                    tabs: root.tabButtonList.map((tab, i) => ({ title: tab.name, icon: tab.icon, value: i }))
                    selection: swipeView.currentIndex
                    onPicked: value => cheatsheetBackground.show(value)
                }
                SwipeView { // Content pages
                    id: swipeView
                    anchors { fill: parent; margins: cheatsheetBackground.padding; topMargin: cheatsheetBackground.padding + tabBar.height + cheatsheetBackground.gap }
                    spacing: 10
                    currentIndex: Persistent.states.cheatsheet.tabIndex
                    onCurrentIndexChanged: Persistent.states.cheatsheet.tabIndex = currentIndex
                    clip: true

                    CheatsheetKeybinds { id: keybindsPage }
                    Loader { // 126 tiles, only for those who look at them
                        property bool wanted: false
                        readonly property bool near: SwipeView.isCurrentItem || swipeView.contentItem.moving
                        onNearChanged: if (near) wanted = true
                        Component.onCompleted: if (near) wanted = true
                        active: wanted
                        sourceComponent: CheatsheetPeriodicTable { side: cheatsheetBackground.tileSide }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "cheatsheet"

        function toggle(): void {
            root.open = !root.open;
        }

        function close(): void {
            root.open = false;
        }

        function open(): void {
            root.open = true;
        }
    }

    GlobalShortcut {
        name: "cheatsheetToggle"
        description: "Toggles cheatsheet on press"

        onPressed: {
            root.open = !root.open;
        }
    }

    GlobalShortcut {
        name: "cheatsheetOpen"
        description: "Opens cheatsheet on press"

        onPressed: {
            root.open = true;
        }
    }

    GlobalShortcut {
        name: "cheatsheetClose"
        description: "Closes cheatsheet on press"

        onPressed: {
            root.open = false;
        }
    }
}
