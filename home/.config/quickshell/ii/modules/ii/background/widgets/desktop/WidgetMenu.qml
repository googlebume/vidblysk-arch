pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.kit
import QtQuick
import Quickshell
import Quickshell.Wayland

/**
 * The menu of a button in a desktop widget: a popover beside the button with what WidgetMenuContent has for its kind.
 * In a window of its own over the whole screen, as Bar.MenuWindow: the wallpaper lies below all windows and gets no keys.
 * The window and the content exist only while it is seen. A press anywhere, Escape or another panel closes it.
 */
Scope {
    id: root
    readonly property bool isOpen: request !== null && !leaving
    property var request: null // { window, screen, rect, kind }
    property bool leaving: false
    property var after: null // What to do when it is off the screen

    function open(spot: WidgetMenuSpot): void {
        const window = spot.QsWindow.window, screen = window?.screen;
        if (!screen || GlobalStates.screenLocked) return;
        const at = spot.mapToItem(null, 0, 0, spot.width, spot.height); // This window covers the whole screen, too
        finish();
        request = { window, screen, rect: at, kind: spot.kind };
    }
    function close(then: var): void {
        after = then ?? null;
        if (loader.item?.begun) loader.item.popover.dismiss();
        else finish();
    }
    function finish(): void {
        const then = after;
        request = null;
        leaving = false;
        after = null;
        then?.();
    }
    Connections {
        target: GlobalStates
        enabled: root.request !== null
        function onScreenLockedChanged() { root.finish(); }
    }

    Loader {
        id: loader
        active: root.request !== null
        sourceComponent: PanelWindow {
            id: window
            readonly property alias popover: popover
            property bool begun: false
            screen: root.request?.screen ?? null
            anchors { left: true; right: true; top: true; bottom: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:menu"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: root.leaving ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
            mask: root.leaving ? nowhere : null // While it fades, clicks go to what is below
            Region { id: nowhere }

            // The wallpaper counts as a part of it, or the release over the button would be a click outside
            readonly property var parts: [window, root.request?.window]
            property var joined: []
            function part(): void {
                joined.forEach(w => GlobalFocusGrab.removeDismissable(w));
                joined = [];
            }
            Component.onCompleted: {
                joined = parts.filter(w => w && !GlobalFocusGrab.persistent.includes(w) && !GlobalFocusGrab.dismissable.includes(w));
                joined.forEach(w => GlobalFocusGrab.addDismissable(w));
            }
            Component.onDestruction: part()
            Connections {
                target: GlobalFocusGrab
                function onDismissed() { root.close(); }
            }

            readonly property bool laidOut: screen !== null && Math.abs(width - screen.width) < 2 && Math.abs(height - screen.height) < 2
            onLaidOutChanged: if (laidOut && !begun) { // Or it would grow from a wrong place
                begun = true;
                popover.present();
            }

            Item { // Where the button is
                id: button
                x: root.request?.rect.x ?? 0
                y: root.request?.rect.y ?? 0
                width: root.request?.rect.width ?? 0
                height: root.request?.rect.height ?? 0
            }
            SPopover {
                id: popover
                source: button
                label: content.item?.title ?? ""
                onDismissed: {
                    root.leaving = true;
                    window.part();
                }
                onClosed: if (window.begun) Qt.callLater(root.finish)
                Keys.onPressed: event => { // A slider and a text field take their arrows first
                    if (event.key !== Qt.Key_Down && event.key !== Qt.Key_Up) return;
                    event.accepted = true;
                    const down = event.key === Qt.Key_Down, from = popover.Window.activeFocusItem;
                    from?.nextItemInFocusChain(down)?.forceActiveFocus(down ? Qt.TabFocusReason : Qt.BacktabFocusReason);
                }
                Loader {
                    id: content
                    width: Math.round(330 * Math.min(1.5, Theme.textScale))
                    height: item?.implicitHeight ?? 0
                    Component.onCompleted: setSource(Qt.resolvedUrl("WidgetMenuContent.qml"), { kind: root.request.kind })
                    Connections {
                        target: content.item
                        function onLeave(then: var) { root.close(then); }
                    }
                }
            }
        }
    }
}
