pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import QtQml
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

/**
 * All apps in pages over the blurred wallpaper. Pages follow the fingers on a touchpad, a drag, the wheel, the dots and the arrow keys.
 */
Scope {
    id: root

    Connections {
        target: GlobalStates
        function onScreenLockedChanged() { if (GlobalStates.screenLocked) GlobalStates.launchpadOpen = false; }
        function onOverviewOpenChanged() { if (GlobalStates.overviewOpen) GlobalStates.launchpadOpen = false; }
        function onLaunchpadOpenChanged() {
            if (!GlobalStates.launchpadOpen) return;
            window.screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
            GlobalStates.overviewOpen = false;
            window.reset();
        }
    }
    IpcHandler {
        target: "launchpad"
        function toggle(): void { GlobalStates.launchpadOpen = !GlobalStates.launchpadOpen; }
        function open(): void { GlobalStates.launchpadOpen = true; }
        function close(): void { GlobalStates.launchpadOpen = false; }
    }
    GlobalShortcut {
        name: "launchpadToggle"
        description: "Toggles the grid of all apps"
        onPressed: GlobalStates.launchpadOpen = !GlobalStates.launchpadOpen
    }

    // These copies keep the icons in memory while the grid builds itself again for another size or a search
    Instantiator {
        model: AppSearch.iconFiles ? AppSearch.sorted : []
        LaunchpadIcon {
            required property var modelData
            entry: modelData
        }
    }

    PanelWindow {
        id: window
        visible: GlobalStates.launchpadOpen
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "quickshell:launchpad"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        color: ColorUtils.applyAlpha(Appearance.colors.colLayer0Base, Appearance.glass.session.transparency > 0 ? 0.45 : 1)
        anchors { top: true; bottom: true; left: true; right: true }

        readonly property int columns: Math.max(3, Math.min(7, Math.floor(width * 0.84 / 150)))
        readonly property int rows: Math.max(2, Math.min(5, Math.floor(pager.height / 140)))
        readonly property int perPage: columns * rows
        readonly property int pageCount: Math.max(1, Math.ceil(apps.length / perPage))
        readonly property var apps: search.text.trim() ? Array.from(AppSearch.fuzzyQuery(search.text.trim())) : AppSearch.sorted
        property int selected: -1 // With the keyboard
        property int page: 0

        function reset(): void {
            search.clear();
            selected = -1;
            settle.enabled = false;
            page = 0;
            pager.position = 0;
            settle.enabled = true;
            content.appear = 0;
            appearing.restart();
            search.forceActiveFocus();
        }
        function goTo(index: int): void {
            page = Math.max(0, Math.min(pageCount - 1, index));
            pager.position = page;
        }
        function select(index: int): void {
            if (apps.length === 0) return;
            selected = Math.max(0, Math.min(apps.length - 1, index));
            goTo(Math.floor(selected / perPage));
        }
        function launch(entry: var): void {
            if (!entry) return;
            GlobalStates.launchpadOpen = false;
            LauncherSearch.launch(entry);
        }
        onAppsChanged: {
            selected = search.text.trim() && apps.length > 0 ? 0 : -1;
            goTo(search.text.trim() ? 0 : page);
        }
        onPerPageChanged: goTo(page)

        Item {
            id: content
            anchors.fill: parent
            property real appear: 1
            scale: 1.06 - 0.06 * appear
            opacity: appear
            NumberAnimation on appear {
                id: appearing
                running: false
                from: 0
                to: 1
                duration: Appearance.reduceMotion ? 0 : Appearance.duration(260)
                easing.type: Easing.OutCubic
            }

            MouseArea { // Empty space closes, a drag or two fingers turn the page
                id: surface
                anchors.fill: parent
                property real startX: 0
                property real startPosition: 0
                property bool dragged: false
                onPressed: mouse => {
                    startX = mouse.x;
                    startPosition = pager.position;
                    dragged = false;
                }
                onPositionChanged: mouse => {
                    if (!dragged && Math.abs(mouse.x - startX) < 8) return;
                    dragged = true;
                    pager.follow(startPosition - (mouse.x - startX) / pager.width);
                }
                onReleased: if (dragged) pager.release()
                onCanceled: if (dragged) pager.release()
                onClicked: if (!dragged) GlobalStates.launchpadOpen = false
                onWheel: event => pager.scroll(event)
            }

            ToolbarTextField {
                id: search
                search: true
                focusRing: false
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.round(parent.height * 0.06)
                width: 260
                height: 34
                topPadding: 0
                bottomPadding: 0
                verticalAlignment: TextInput.AlignVCenter
                placeholderText: Translation.tr("Search")
                Accessible.name: Translation.tr("App search")
                onAccepted: window.launch(window.apps[Math.max(0, window.selected)])
                Keys.onPressed: event => {
                    const at = window.selected;
                    const steps = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -window.columns, [Qt.Key_Down]: window.columns };
                    if (event.key === Qt.Key_Escape) {
                        if (text) clear();
                        else GlobalStates.launchpadOpen = false;
                    } else if (event.key in steps && !(event.modifiers & (Qt.ShiftModifier | Qt.ControlModifier))) {
                        if (at < 0) window.select(window.page * window.perPage);
                        else if (at + steps[event.key] >= 0) window.select(at + steps[event.key]);
                    } else if (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown) {
                        window.selected = -1;
                        window.goTo(window.page + (event.key === Qt.Key_PageDown ? 1 : -1));
                    } else {
                        return;
                    }
                    event.accepted = true;
                }
            }

            Item {
                id: pager
                anchors {
                    top: search.bottom
                    bottom: dots.top
                    left: parent.left
                    right: parent.right
                    topMargin: 28
                    bottomMargin: 16
                }
                property real position: 0 // In pages
                property real speed: 0
                property real lastTime: 0
                property bool following: false
                Behavior on position {
                    id: settle
                    enabled: !pager.following
                    NumberAnimation {
                        duration: Appearance.reduceMotion ? 0 : Appearance.duration(380)
                        easing.type: Easing.OutQuint
                    }
                }

                function follow(to: real): void {
                    following = true;
                    const last = window.pageCount - 1, now = Date.now(), before = position;
                    position = to < 0 ? to * 0.35 : to > last ? last + (to - last) * 0.35 : to; // Resists past the ends
                    speed = (position - before) / Math.max(1, now - lastTime) * 1000;
                    lastTime = now;
                }
                function release(): void { // A sixth of the way or a flick turns the page, a flick back cancels it
                    const moved = position - window.page, flick = Date.now() - lastTime < 100 && Math.abs(speed) > 0.8 ? Math.sign(speed) : 0;
                    const turn = flick !== 0 ? (flick === Math.sign(moved) ? flick : 0) : Math.abs(moved) > 0.16 ? Math.sign(moved) : 0;
                    const goal = window.page + turn;
                    following = false;
                    window.selected = -1;
                    window.goTo(goal);
                }

                property real scrolled: 0
                property real wheelTime: 0
                function scroll(event: var): void {
                    // Qt calls every device a touchpad and sends no phases. But a notch of a wheel is 8 units of angle per pixel, fingers make 4
                    const pixels = event.pixelDelta.x || event.pixelDelta.y, angle = event.angleDelta;
                    const turn = Math.abs(angle.x) > Math.abs(angle.y) ? angle.x : angle.y;
                    if (turn === 0) return;
                    if (Math.abs(turn) >= 60 && (pixels ? Math.abs(turn) > Math.abs(pixels) * 6 : !following && turn % 120 === 0)) {
                        const now = Date.now();
                        if (now - wheelTime < 160) return; // One notch, one page
                        wheelTime = now;
                        window.selected = -1;
                        window.goTo(window.page + (turn < 0 ? 1 : -1));
                        return;
                    }
                    if (!following) scrolled = position;
                    scrolled = Math.max(-0.6, Math.min(window.pageCount - 0.4, scrolled - turn / 4 / width * 1.6));
                    follow(scrolled);
                    lifted.restart();
                }
                Timer { // The fingers left the touchpad
                    id: lifted
                    interval: 120
                    onTriggered: {
                        pager.lastTime = Date.now();
                        pager.release();
                    }
                }

                Repeater {
                    model: window.pageCount
                    Item {
                        id: sheet
                        required property int index
                        readonly property real cellWidth: Math.floor(pager.width * 0.84 / window.columns)
                        readonly property real cellHeight: Math.floor(pager.height / window.rows)
                        x: Math.round((index - pager.position) * pager.width)
                        width: pager.width
                        height: pager.height
                        visible: Math.abs(index - pager.position) < 1

                        Grid {
                            x: Math.round((parent.width - sheet.cellWidth * window.columns) / 2)
                            columns: window.columns
                            Repeater {
                                model: ScriptModel {
                                    values: window.apps.slice(sheet.index * window.perPage, (sheet.index + 1) * window.perPage)
                                }
                                LaunchpadApp {
                                    required property int index
                                    width: sheet.cellWidth
                                    height: sheet.cellHeight
                                    selected: !!sheet && window.selected === sheet.index * window.perPage + index
                                    onActivated: window.launch(modelData)
                                    onScrolled: event => pager.scroll(event)
                                    onDragMoved: distance => pager.follow(window.page - distance / pager.width)
                                    onDragEnded: pager.release()
                                }
                            }
                        }
                    }
                }
                StyledText {
                    anchors.centerIn: parent
                    visible: window.apps.length === 0
                    text: Translation.tr("No apps found")
                    font.pixelSize: Appearance.font.pixelSize.larger
                    color: Appearance.colors.colSubtext
                }
            }

            Row {
                id: dots
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.round(parent.height * 0.93)
                opacity: window.pageCount > 1 ? 1 : 0
                Repeater {
                    model: window.pageCount
                    MouseArea {
                        id: dot
                        required property int index
                        width: 24
                        height: 28
                        Accessible.role: Accessible.Button
                        Accessible.name: Translation.tr("Page %1").arg(index + 1)
                        Accessible.onPressAction: window.goTo(index)
                        onClicked: window.goTo(index)
                        Rectangle {
                            anchors.centerIn: parent
                            width: 8
                            height: 8
                            radius: 4
                            color: Appearance.colors.colOnLayer0
                            opacity: 0.3 + 0.6 * Math.max(0, 1 - Math.abs((dot?.index ?? 0) - pager.position))
                        }
                    }
                }
            }
        }
    }
}
