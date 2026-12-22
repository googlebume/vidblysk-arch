pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import Quickshell
import Quickshell.Wayland

/**
 * Dock in the manner of macOS: a glass panel with bare icons that stand on a common line. Under the pointer they grow
 * up out of the panel, push their neighbours aside and widen the panel.
 *
 * The magnification is a function of one coordinate. The scale around the pointer is 1 + extra * cos², `warp` is its
 * integral, and the point under the pointer stays where it is. So the tile under the pointer is the same one with and
 * without the magnification, and everything outside of this file can work with the coordinates at rest.
 */
Scope {
    id: root
    readonly property bool pinned: Config.options.dock.pinnedOnStartup

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: dock
            required property var modelData
            screen: modelData
            visible: !GlobalStates.screenLocked
            color: "transparent"
            WlrLayershell.namespace: "quickshell:dock"

            readonly property bool reveal: root.pinned || (Config.options.dock.hoverToReveal && pointer.containsMouse) || preview.show || !ToplevelManager.activeToplevel?.activated

            // Sizes
            readonly property real gap: Appearance.sizes.hyprlandGapsOut // Below the panel
            readonly property real panelHeight: Config.options.dock.height
            readonly property real iconSize: 2 * Math.round(panelHeight * 0.385)
            readonly property real baseline: Math.round((panelHeight - iconSize) * 0.57) // Below the icons, has the dot
            readonly property real tileWidth: iconSize + 6
            readonly property real separatorWidth: 15
            readonly property real padding: Math.max(4, panelHeight - iconSize - baseline - 1)
            readonly property bool magnifies: Appearance.appleOptions.dockMagnification && !Appearance.reduceMotion
            readonly property real maxExtra: magnifies ? 1.05 : 0
            readonly property real reach: tileWidth * 2.75
            readonly property real peak: gap + baseline + iconSize * (1 + maxExtra) // Top of the biggest icon above the edge of the screen

            anchors.bottom: true
            exclusiveZone: root.pinned ? panelHeight + gap : 0
            implicitWidth: 2 * Math.ceil((restWidth + maxExtra * reach) / 2 + 60)
            implicitHeight: peak + 44 // A name above it

            // Tiles at rest
            readonly property var apps: TaskbarApps.apps
            readonly property bool lonelySeparator: apps[apps.length - 1]?.appId === "SEPARATOR" // It would double the one before "Apps"
            readonly property var starts: {
                let x = padding;
                const result = [];
                for (let i = 0; i < apps.length; i++) {
                    result.push(x);
                    x += apps[i].appId !== "SEPARATOR" ? tileWidth : lonelySeparator ? 0 : separatorWidth;
                }
                result.push(x, x + separatorWidth, x + separatorWidth + tileWidth + padding);
                return result;
            }
            readonly property real restWidth: starts[starts.length - 1]
            property real panelWidth: restWidth
            Behavior on panelWidth { Settle {} }
            readonly property real restLeft: Math.round((width - panelWidth) / 2)

            // Magnification
            property real pointerX: 0
            property real strength: pointer.containsMouse || preview.show ? 1 : 0
            Behavior on strength {
                NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
            }
            readonly property real extra: maxExtra * strength
            function warp(x: real): real {
                const t = Math.max(-reach, Math.min(reach, x - pointerX));
                return restLeft + x + extra * (t / 2 + reach / (2 * Math.PI) * Math.sin(Math.PI * t / reach));
            }

            property Item hovered: null
            property Item pressed: null
            function findHovered(): void {
                hovered = pointer.containsMouse ? pointer.tileAt(pointerX) : null;
            }
            onStartsChanged: Qt.callLater(findHovered)

            mask: Region { item: pointer }

            MouseArea {
                id: pointer
                x: dock.restLeft
                width: dock.panelWidth
                anchors.bottom: parent.bottom
                height: !dock.reveal ? (Config.options.dock.hoverToReveal ? Config.options.dock.hoverRegionHeight : 0)
                    : containsMouse ? Math.max(dock.peak, dock.gap + dock.panelHeight) : dock.gap + dock.panelHeight
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

                function tileAt(x: real): Item {
                    if (x >= appsTile.start && x < appsTile.start + appsTile.restWidth) return appsTile;
                    for (let i = 0; i < tiles.count; i++) {
                        const tile = tiles.itemAt(i);
                        if (tile && !tile.separator && x >= tile.start && x < tile.start + tile.restWidth) return tile;
                    }
                    return null;
                }
                function track(): void {
                    dock.pointerX = mouseX;
                    dock.findHovered();
                }
                FrameAnimation { // Once per frame, however often the mouse reports
                    running: pointer.containsMouse && dock.pointerX !== pointer.mouseX
                    onTriggered: pointer.track()
                }
                onEntered: track()
                onContainsMouseChanged: dock.findHovered()
                onPressed: {
                    track();
                    dock.pressed = dock.hovered;
                }
                onCanceled: dock.pressed = null
                onReleased: mouse => {
                    const tile = dock.pressed;
                    dock.pressed = null;
                    if (tile && tile === dock.hovered) tile.activate(mouse.button);
                }
            }

            Item {
                id: slide
                width: parent.width
                height: parent.height
                y: dock.reveal ? 0 : dock.panelHeight + dock.gap + Appearance.sizes.elevationMargin
                visible: y < dock.panelHeight + dock.gap + Appearance.sizes.elevationMargin
                Behavior on y { Settle {} }

                StyledRectangularShadow { target: panel }
                Rectangle {
                    id: panel
                    x: dock.warp(0)
                    width: dock.warp(dock.panelWidth) - x
                    y: parent.height - dock.gap - height
                    height: dock.panelHeight
                    radius: Math.min(Appearance.rounding.verylarge, height / 2)
                    color: Appearance.colors.colLayer0
                    border.width: 1
                    border.color: Appearance.colors.colLayer0Border
                    GlassRim {}
                }

                Repeater {
                    id: tiles
                    model: ScriptModel {
                        objectProp: "appId"
                        values: dock.apps
                    }
                    DockTile {
                        id: appTile
                        required property var modelData
                        required property int index
                        readonly property var toplevels: modelData.toplevels
                        readonly property var desktopEntry: {
                            DesktopEntries.applications.values; // Look it up again when the apps change
                            return DesktopEntries.heuristicLookup(modelData.appId);
                        }
                        property int lastFocused: -1

                        host: dock
                        start: dock.starts[index] ?? 0
                        separator: modelData.appId === "SEPARATOR"
                        restWidth: !separator ? dock.tileWidth : dock.lonelySeparator ? 0 : dock.separatorWidth
                        label: desktopEntry?.name ?? modelData.appId
                        icon: separator ? "" : Quickshell.iconPath(AppSearch.guessIcon(modelData.appId), "image-missing")
                        running: toplevels.length > 0
                        onActivate: button => {
                            if (button === Qt.RightButton) {
                                TaskbarApps.togglePin(modelData.appId);
                            } else if (button === Qt.MiddleButton || !running) {
                                Launch.entry(desktopEntry);
                                if (!running) bounce();
                            } else {
                                lastFocused = (lastFocused + 1) % toplevels.length;
                                toplevels[lastFocused].activate();
                            }
                        }
                    }
                }
                DockTile {
                    host: dock
                    start: dock.starts[dock.starts.length - 3]
                    restWidth: dock.separatorWidth
                    separator: true
                }
                DockTile {
                    id: appsTile
                    host: dock
                    start: dock.starts[dock.starts.length - 2]
                    restWidth: dock.tileWidth
                    label: Translation.tr("Apps")
                    onActivate: GlobalStates.overviewOpen = !GlobalStates.overviewOpen
                    drawing: DockAppsIcon {}
                }

                Rectangle { // Name of the app under the pointer
                    id: name
                    property Item tile: null
                    readonly property bool shown: !!dock.hovered && !dock.pressed && !dock.hovered.bouncing && !preview.show
                    readonly property Item current: dock.hovered
                    onCurrentChanged: if (current) tile = current
                    x: tile ? Math.round(Math.max(4, Math.min(parent.width - width - 4, tile.x + (tile.width - width) / 2))) : 0
                    y: tile ? Math.round(tile.iconTop - height - 9) : 0
                    width: Math.ceil(nameText.implicitWidth) + 22
                    height: 27
                    radius: height / 2
                    color: Appearance.colors.colTooltip
                    border.width: 1
                    border.color: Appearance.colors.colLayer0Border
                    opacity: shown ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity {
                        NumberAnimation { duration: 90 }
                    }
                    GlassRim {}
                    StyledText {
                        id: nameText
                        anchors.centerIn: parent
                        text: name.tile?.label ?? ""
                        font.pixelSize: Appearance.font.pixelSize.smallie
                        color: Appearance.colors.colOnTooltip
                    }
                }
            }

            DockPreview {
                id: preview
                window: dock
                tile: dock.hovered?.running ? dock.hovered : null
                bottomY: dock.height - dock.peak
                centerX: tileCenter
                property real tileCenter: 0
                onTileChanged: if (tile) tileCenter = dock.restLeft + tile.start + tile.restWidth / 2
            }

            component Settle: NumberAnimation {
                duration: Appearance.reduceMotion ? 80 : 260
                easing.type: Easing.OutCubic
            }
        }
    }
}
