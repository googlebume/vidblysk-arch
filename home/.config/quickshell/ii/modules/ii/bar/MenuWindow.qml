pragma ComponentBehavior: Bound
import QtQml
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.services
import qs.kit

/**
 * SMenu for a panel that has no room for it: the menu opens in a window of its own over the whole screen, at the place of the button.
 * The window exists only while the menu is seen. Without a menu nothing covers the screen and nothing is kept in memory.
 *
 *   MenuWindow { id: menu; items: [ … ]; onChosen: item => … }    // items as in SMenu
 *   menu.press(control)         // For `pressed` of an SControl. From the keyboard the first item is highlighted
 *   menu.open(item, how)        // Under the item, above it without room below. how: "below", or "over" for a pop-up button
 *   menu.openAt(item, x, y)     // At a point of the item. `upward`: above the point, as the menus of the Dock
 *   menu.close(); menu.isOpen; menu.path   // path: highlighted row of every open level
 *
 * One thing of SMenu is missing: press, drag, release. The compositor ends a press when it goes over to another window, so the menu
 * stays open and the choice takes a click.
 *
 * An item may have `image`, the url of a picture, instead of `icon`. `items` may change while the menu is open.
 * The item has to be in a PanelWindow: its place on the screen is known from the anchors and margins. A panel that other
 * panels push aside sets `origin`, the place of its window on the screen.
 */
Scope {
    id: root
    property var items: []
    property string label: Translation.tr("Menu")
    property bool upward: false
    property real minimumWidth: 0
    property string dismissBehavior: "automatic"
    property var origin: null // Qt.point
    readonly property bool isOpen: request !== null && !leaving
    readonly property var path: loader.item?.menu.hot ?? []
    signal chosen(var item)
    signal opened
    signal closed

    property var request: null // { window, screen, rect, how, radius, byKey }
    property bool leaving: false

    function originOf(window: var): point {
        if (origin) return origin;
        const a = window.anchors, m = window.margins, s = window.screen;
        if (!a || !s) return Qt.point(0, 0);
        const along = (near, far, before, after, size, whole) => near ? before : far ? whole - size - after : (whole - size) / 2;
        return Qt.point(along(a.left, a.right, m.left, m.right, window.width, s.width), along(a.top, a.bottom, m.top, m.bottom, window.height, s.height));
    }
    function toScreen(item: Item, x: real, y: real): point {
        const at = item.mapToItem(null, x, y), o = originOf(item.QsWindow.window);
        return Qt.point(at.x + o.x, at.y + o.y);
    }
    function open(item: Item, how: string): void {
        const body = item.plate ?? item, at = toScreen(body, 0, 0);
        start(item, Qt.rect(at.x, at.y, body.width, body.height), how === "over" ? "over" : "below", Math.min(body.radius ?? 8, body.height / 2));
    }
    function openAt(item: Item, x: real, y: real): void {
        const at = toScreen(item, x, y);
        start(item, Qt.rect(at.x, at.y, 0, 0), "point", 8);
    }
    function press(control: Item, how: string): void {
        open(control, how);
        if (request && control.keyDown === true) request.byKey = true;
    }
    function start(item: Item, rect: rect, how: string, radius: real): void {
        const window = item.QsWindow.window, screen = window?.screen;
        if (!screen || GlobalStates.screenLocked) return; // Under the lock it would only take the keyboard
        leaving = false;
        request = { window, screen, rect, how, radius, byKey: false };
        loader.item?.begin();
        opened();
    }
    function close(): void {
        if (loader.item?.menu.isOpen) loader.item.menu.close();
        else finish();
    }
    function finish(): void {
        if (request === null) return;
        const told = leaving;
        request = null;
        leaving = false;
        if (!told) closed();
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
            readonly property alias menu: menu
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

            // The panel it belongs to stays open: a grab of its own would close it. The window of the button is a part of it,
            // or the release over it would count as a click outside
            property var guest: null
            function part(): void {
                GlobalFocusGrab.removeDismissable(window);
                if (guest) GlobalFocusGrab.removeDismissable(guest);
                guest = null;
            }
            function join(): void {
                const host = root.request?.window;
                if (host && !GlobalFocusGrab.persistent.includes(host) && !GlobalFocusGrab.dismissable.includes(host)) {
                    guest = host;
                    GlobalFocusGrab.addDismissable(host);
                }
                GlobalFocusGrab.addDismissable(window);
            }
            Component.onCompleted: join()
            Component.onDestruction: part()
            Connections {
                target: root
                function onLeavingChanged() { if (root.leaving) window.part(); else window.join(); }
            }
            Connections {
                target: GlobalFocusGrab
                function onDismissed() { root.close(); }
            }

            readonly property bool laidOut: screen !== null && Math.abs(width - screen.width) < 2 && Math.abs(height - screen.height) < 2
            onLaidOutChanged: if (laidOut && !begun) begin()
            function begin(): void { // Only when the size is known, or the menu would grow from a wrong place
                if (!laidOut || !root.request) return;
                begun = true;
                const r = root.request;
                spot.x = r.rect.x; spot.y = r.rect.y; spot.width = r.rect.width; spot.height = r.rect.height; spot.radius = r.radius;
                if (r.how === "point") menu.openAt(spot, 0, 0);
                else if (r.how === "over") menu.open(spot, r.how);
                else { // Out of the edge of the button: a drop as big as the button would lie over its icon, which is in another window
                    spot.y += spot.height;
                    spot.height = 0;
                    menu.open(spot, r.how);
                    if (menu.panelAt(0).placedUp) {
                        spot.y = r.rect.y;
                        menu.open(spot, r.how);
                    }
                }
                if (r.byKey) menu.go(1);
            }

            Rectangle { id: spot; color: "transparent" }
            SMenu {
                id: menu
                items: root.items.map(window.blankIcon)
                label: root.label
                upward: root.upward
                minimumWidth: root.minimumWidth
                dismissBehavior: root.dismissBehavior
                backdrop: null // What is behind is in another window
                onChosen: item => root.chosen(item)
                onClosed: {
                    root.leaving = true;
                    root.closed();
                }
            }
            readonly property bool seen: menu.isOpen || menu.surface.visible
            onSeenChanged: if (!seen && begun) Qt.callLater(root.finish)

            // SMenu draws only symbols. A blank one keeps the place for the picture
            function blankIcon(item: var): var {
                if (typeof item !== "object") return item;
                const copy = Object.assign({}, item);
                if (item.image) copy.icon = " ";
                if (item.items) copy.items = item.items.map(blankIcon);
                return copy;
            }
            Instantiator { // Not a Repeater: it puts its items in order, and these go to other parents
                model: 6
                Item {
                    id: pictures
                    required property int index
                    readonly property Item panel: { menu.isOpen; return menu.panelAt(index); } // They are made after this
                    parent: panel?.selection.parent ?? null
                    Repeater {
                        model: pictures.panel?.drawn ? pictures.panel.cells.filter(c => c.item.image) : []
                        IconImage {
                            required property var modelData
                            x: modelData.x + pictures.panel.inset + modelData.stateW
                            y: modelData.y + (pictures.panel.lineHeight - height) / 2
                            implicitSize: pictures.panel.iconSize
                            source: modelData.item.image
                            asynchronous: false // Qt crashes when two threads read the icon theme
                            mipmap: true
                            opacity: modelData.selectable ? 1 : Theme.disabledOpacity
                        }
                    }
                }
            }
        }
    }
}
