pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.bar as Bar
import qs.kit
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

            readonly property bool reveal: root.pinned || (Config.options.dock.hoverToReveal && pointer.containsMouse) || preview.show || menu.isOpen || dragged || changing.running || !ToplevelManager.activeToplevel?.activated

            // Its look, see Appearance.glass.dock
            readonly property var look: Appearance.glass.dock
            readonly property bool attached: look.style === "edge"
            readonly property bool bare: look.style === "none"
            Timer { // A hidden Dock comes out to show what the settings do to it
                id: changing
                interval: 1600
            }
            Connections {
                target: Config.options.dock
                function onStyleChanged(): void { changing.restart(); }
                function onBlurChanged(): void { changing.restart(); }
            }
            Connections {
                target: Config.options.appearance.apple.surfaces
                function onDockChanged(): void { changing.restart(); }
            }

            // Sizes
            readonly property real gap: attached ? 0 : Appearance.sizes.hyprlandGapsOut // Below the panel
            readonly property real size: Config.options.dock.height
            readonly property real panelHeight: size + 6
            readonly property real iconSize: 2 * Math.round(size * 0.385)
            readonly property real baseline: Math.round((panelHeight - iconSize) * 0.57) // Below the icons, has the dot
            readonly property real tileWidth: iconSize + 6
            readonly property real separatorWidth: 15
            readonly property real padding: Math.max(10, panelHeight - iconSize - baseline + 3) // At the ends, where the panel is round
            readonly property bool magnifies: Appearance.appleOptions.dockMagnification && !Appearance.reduceMotion
            readonly property real maxExtra: magnifies ? 1.05 : 0
            readonly property real reach: tileWidth * 2.75
            readonly property real peak: gap + baseline + iconSize * (1 + maxExtra) // Top of the biggest icon above the edge of the screen

            anchors.bottom: true
            exclusiveZone: root.pinned ? panelHeight + gap : 0
            readonly property real neededWidth: 2 * Math.ceil((restWidth + maxExtra * reach) / 2 + 60)
            readonly property real neededHeight: peak + 44 // A name above it
            // A new window size makes the shell wait for the compositor, so while the size slider moves the window stays as big as it can get
            readonly property real biggestTile: 2 * Math.round(100 * 0.385) + 6 // 100 is the end of the slider
            implicitWidth: !resizing.running ? neededWidth : Math.max(neededWidth, 2 * Math.ceil(((apps.length + 2 + maxExtra * 2.75) * biggestTile) / 2 + 60))
            implicitHeight: !resizing.running ? neededHeight : Math.max(neededHeight, Math.ceil(gap + 26 + biggestTile * (1 + maxExtra) + 44))
            onPanelHeightChanged: resizing.restart()
            Timer {
                id: resizing
                interval: 400
            }

            // Tiles at rest
            readonly property var apps: TaskbarApps.apps
            readonly property bool lonelySeparator: apps[apps.length - 1]?.appId === "SEPARATOR" // It would double the one before "Apps"
            readonly property var order: { // While a pinned icon is dragged, the others make way for it
                const result = apps.map((app, i) => i), from = dragged ? result.findIndex(i => apps[i].appId === dragged.modelData.appId) : -1;
                if (from >= 0) result.splice(dropAt, 0, ...result.splice(from, 1));
                return result;
            }
            readonly property var starts: {
                let x = padding;
                const result = [];
                for (const i of order) {
                    result[i] = x;
                    x += apps[i].appId !== "SEPARATOR" ? tileWidth : lonelySeparator ? 0 : separatorWidth;
                }
                result.push(x, x + separatorWidth, x + separatorWidth + tileWidth + padding);
                return result;
            }
            readonly property real restWidth: starts[starts.length - 1]
            property real panelWidth: restWidth
            Behavior on panelWidth { SSpring { response: 0.36; dampingFraction: 0.8 } }
            readonly property real restLeft: Math.round((width - panelWidth) / 2)

            // The icon of an app on the screen, without the magnification
            function spot(appId: string): var {
                const i = apps.findIndex(a => a.appId === appId.toLowerCase());
                if (i < 0) return undefined;
                return Qt.rect((screen.width - width) / 2 + restLeft + starts[i] + (tileWidth - iconSize) / 2,
                    reveal ? screen.height - gap - baseline - iconSize : screen.height, iconSize, iconSize);
            }
            Component.onCompleted: WindowActions.docks[screen.name] = dock
            Component.onDestruction: if (WindowActions.docks[modelData?.name] === dock) delete WindowActions.docks[modelData.name]

            // Magnification
            property real pointerX: 0
            readonly property bool wanted: pointer.containsMouse || preview.show || menu.isOpen || dragged !== null
            property real strength: wanted ? 1 : 0
            Behavior on strength { SSpring { response: dock.wanted ? 0.24 : 0.36; dampingFraction: dock.wanted ? 0.8 : 0.9; epsilon: 0.001 } }
            readonly property real extra: maxExtra * strength
            function warp(x: real): real {
                const t = Math.max(-reach, Math.min(reach, x - pointerX));
                return restLeft + x + extra * (t / 2 + reach / (2 * Math.PI) * Math.sin(Math.PI * t / reach));
            }

            property Item hovered: null
            property Item pressed: null
            function findHovered(): void {
                if (dragged) return;
                hovered = pointer.containsMouse ? pointer.tileAt(pointerX) : null;
            }
            onStartsChanged: Qt.callLater(findHovered)

            // A pinned icon goes to another place among the pinned ones
            property Item dragged: null
            property int dropAt: 0
            readonly property int pinnedCount: Math.max(0, apps.findIndex(a => a.appId === "SEPARATOR"))
            function drag(tile: Item): void {
                dropAt = apps.findIndex(a => a.appId === tile.modelData.appId);
                preview.dismiss();
                pressed = null;
                dragged = tile;
            }
            function drop(): void {
                const tile = dragged;
                if (!tile) return;
                const ids = order.slice(0, pinnedCount).map(i => apps[i].appId);
                const saved = Config.options.dock.pinnedApps;
                const list = ids.map(id => saved.find(s => s.toLowerCase() === id)).filter(id => id !== undefined);
                dragged = null;
                if (list.join("\n") !== [...saved].join("\n")) Config.options.dock.pinnedApps = list;
                tile.squash();
                findHovered();
            }
            onAppsChanged: if (dragged && !apps.some(a => a.pinned && a.appId === dragged?.modelData?.appId)) dragged = null // Unpinned meanwhile

            function setPinned(appId: string, pinned: bool): void { // The saved names may have capital letters, `appId` has none
                const others = Config.options.dock.pinnedApps.filter(id => id.toLowerCase() !== appId);
                Config.options.dock.pinnedApps = pinned ? others.concat([appId]) : others;
            }
            function menuFor(tile: Item): var {
                const appId = tile.modelData.appId, entry = tile.desktopEntry, windows = [...tile.toplevels];
                const list = [], open = windows.map(w => ({ text: w.title || tile.label, checked: w.activated, action: () => WindowActions.openToplevel(w) }));
                if (open.length) list.push({ section: Translation.tr("Windows"), items: open });
                if (entry) {
                    list.push({ text: windows.length ? Translation.tr("New window") : Translation.tr("Open"), icon: windows.length ? "add_to_photos" : "open_in_new",
                        action: () => { Launch.entry(entry); if (!windows.length) tile.bounce(); } });
                    for (const action of entry.actions ?? []) list.push({ text: action.name, action: () => Launch.entry(action) });
                    list.push("-");
                }
                list.push({ text: Translation.tr("Keep in Dock"), checked: tile.modelData.pinned, action: () => dock.setPinned(appId, !tile.modelData.pinned) });
                if (windows.length) list.push("-", { text: windows.length > 1 ? Translation.tr("Close all windows") : Translation.tr("Close"), icon: "close", intent: "destructive", action: () => windows.forEach(w => w.close()) });
                return list;
            }
            function openMenu(tile: Item): void {
                preview.dismiss();
                menu.items = menuFor(tile);
                menu.label = tile.label;
                menu.openAt(tile, tile.width / 2, tile.iconTop - 8);
            }
            Bar.MenuWindow { id: menu; upward: true }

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
                cursorShape: dock.dragged ? Qt.ClosedHandCursor : dock.hovered ? Qt.PointingHandCursor : Qt.ArrowCursor

                function tileAt(x: real): Item {
                    if (x >= appsTile.start && x < appsTile.start + appsTile.restWidth) return appsTile;
                    for (let i = 0; i < tiles.count; i++) {
                        const tile = tiles.itemAt(i);
                        if (tile && !tile.separator && x >= tile.start && x < tile.start + tile.restWidth) return tile;
                    }
                    return null;
                }
                property real pressX: 0
                function track(): void {
                    dock.pointerX = mouseX;
                    const held = dock.pressed;
                    if (held && pressedButtons & Qt.LeftButton && held.modelData?.pinned && Math.abs(mouseX - pressX) > 8) {
                        held.grip = pressX - held.start;
                        dock.drag(held);
                    }
                    if (dock.dragged) dock.dropAt = Math.max(0, Math.min(dock.pinnedCount - 1,
                        Math.round((mouseX - dock.dragged.grip - dock.padding) / dock.tileWidth)));
                    dock.findHovered();
                }
                FrameAnimation { // Once per frame, however often the mouse reports
                    running: (pointer.containsMouse || pointer.pressed) && dock.pointerX !== pointer.mouseX
                    onTriggered: pointer.track()
                }
                onEntered: track()
                onContainsMouseChanged: dock.findHovered()
                onPressed: {
                    track();
                    pressX = mouseX;
                    dock.pressed = dock.hovered;
                }
                onCanceled: { dock.pressed = null; dock.drop(); }
                onReleased: mouse => {
                    if (dock.dragged) return dock.drop();
                    const tile = dock.pressed;
                    dock.pressed = null;
                    if (!tile || tile !== dock.hovered) return;
                    if (mouse.button === Qt.LeftButton) preview.dismiss();
                    tile.activate(mouse.button);
                }
            }

            Item {
                id: slide
                width: parent.width
                height: parent.height
                y: dock.reveal ? 0 : dock.panelHeight + dock.gap + Appearance.sizes.elevationMargin
                visible: y < dock.panelHeight + dock.gap + Appearance.sizes.elevationMargin
                Behavior on y { SSpring { response: 0.36 } }

                StyledRectangularShadow { target: panel; visible: panel.visible }
                Rectangle {
                    id: panel
                    x: dock.warp(0)
                    width: dock.warp(dock.panelWidth) - x
                    y: parent.height - dock.gap - dock.panelHeight
                    height: dock.panelHeight + (dock.attached ? radius : 0) // Then its lower corners are behind the edge of the screen
                    radius: Math.min(Appearance.rounding.verylarge, dock.panelHeight / 2)
                    visible: !dock.bare
                    color: dock.look.color
                    border.width: 1
                    border.color: Appearance.colors.colLayer0Border
                    GlassRim {}
                }

                Item {
                    id: row
                    anchors.fill: parent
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
                                AppSearch.list; // Look it up again when the apps change
                                return DesktopEntries.heuristicLookup(modelData.appId);
                            }
                            property int lastFocused: -1

                            host: dock
                            start: held ? dock.pointerX - grip : dock.starts[index] ?? 0
                            held: dock.dragged === appTile
                            property real grip: 0 // Where it was taken
                            separator: modelData.appId === "SEPARATOR"
                            restWidth: !separator ? dock.tileWidth : dock.lonelySeparator ? 0 : dock.separatorWidth
                            label: desktopEntry?.name ?? modelData.appId
                            icon: {
                                AppSearch.list; // Guess again when the apps are known
                                return separator ? "" : Quickshell.iconPath(AppSearch.guessIcon(modelData.appId), "image-missing");
                            }
                            running: toplevels.length > 0
                            onActivate: button => {
                                if (button === Qt.RightButton) {
                                    dock.openMenu(appTile);
                                } else if (button === Qt.MiddleButton || !running) {
                                    Launch.entry(desktopEntry);
                                    if (!running) bounce();
                                } else {
                                    lastFocused = (lastFocused + 1) % toplevels.length;
                                    WindowActions.openToplevel(toplevels[lastFocused]);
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
                        onActivate: {
                            if (!GlobalStates.launchpadOpen) GlobalStates.launchpadCenter = (dock.screen.width - dock.width) / 2 + dock.restLeft + start + restWidth / 2;
                            GlobalStates.launchpadOpen = !GlobalStates.launchpadOpen;
                        }
                        drawing: DockAppsIcon {}
                    }
                }
                Loader { // Without a panel the icons need an edge of their own on any wallpaper and any window
                    anchors.fill: parent
                    active: dock.bare
                    sourceComponent: DockEdge { content: row }
                }

                Rectangle { // Name of the app under the pointer
                    id: name
                    property Item tile: null
                    readonly property bool shown: !!dock.hovered && !dock.pressed && !dock.dragged && !dock.hovered.bouncing && !preview.show && !menu.isOpen
                    readonly property Item current: dock.hovered
                    onCurrentChanged: if (current) tile = current
                    x: tile ? Math.round(Math.max(4, Math.min(parent.width - width - 4, tile.x + (tile.width - width) / 2))) : 0
                    y: tile ? Math.round(tile.iconTop - height - 9) : 0
                    width: Math.ceil(nameText.implicitWidth) + 22
                    height: nameText.implicitHeight + 11
                    radius: height / 2
                    color: Appearance.colors.colTooltip
                    border.width: 1
                    border.color: Theme.increaseContrast ? Theme.label2 : Appearance.colors.colLayer0Border
                    opacity: shown ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity {
                        NumberAnimation { duration: Theme.duration(90) }
                    }
                    GlassRim {}
                    SText {
                        id: nameText
                        anchors.centerIn: parent
                        text: name.tile?.label ?? ""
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

        }
    }
}
