import QtQuick
import QtQuick.Templates as T

/**
 * The popup of Menu, Picker(.menu), .contextMenu and the menu bar. It is only made when it opens and is gone when it has closed.
 *
 *   SMenu { id: menu; items: [ … ]; onChosen: item => … }
 *   SControl { id: button; onPressed: menu.press(button) }        // press, drag, release, or click
 *   menu.open(item)                                               // under the item, or above if there is no room
 *   menu.open(item, "over")                                       // the checked item lands on `item`, for a pop-up button
 *   menu.openAt(item, x, y)                                       // at the pointer
 *   menu.close();  menu.isOpen
 *
 * `items` is an array of plain objects. A new array may be set while the menu is open.
 *   "-"                                       a divider
 *   { text, icon, action, value }             action(item) runs on choice, then chosen(item)
 *   { … image: url }                         a picture instead of the icon
 *   { … subtitle, badge }                     second line; a pill at the right
 *   { … shortcut: "Ctrl+Shift+S" }            Qt notation, shown the Mac way: Ctrl is ⌘, Alt is ⌥, Meta is ⌃
 *   { … checked: true | false | "mixed" }     leave it out when the item has no state
 *   { … enabled: false, hidden: true, role: "destructive", keepsOpen: true }
 *   { … alternate: { text, action, … } }      replaces these fields while Option (Alt) is held
 *   { text, icon, items: [ … ] }              a submenu
 *   { section: "Header", items: [ … ] }       a group between dividers, the header may be ""
 *   { palette: [ {icon | color, text, checked, action} ], labels: true }   a row of icons
 */
Item {
    id: root
    property var items: []
    property string label: Theme.tr("Меню") // Accessible name
    property color tint: Theme.accent
    property string menuOrder: "automatic" // automatic and fixed: as written; priority: the first item is nearest to the source
    property string dismissBehavior: "automatic" // .menuActionDismissBehavior: automatic, enabled, disabled
    property real minimumWidth: 0
    property real sourceInset: 12 // Where the text begins in the button. With "over" the text of the item covers it
    property real gap: 5 // Between the source and the menu
    property Component preview: null // .contextMenu(menuItems:preview:)
    property Item backdrop: Theme.backdrop
    property bool opaque: false // Theme.glassFill does not count. For a program that shows it over its own content: the compositor blurs only what is behind the window
    property var outside: null // function(point in the window): bool, told when the pointer is over no menu. true: the menu stays when the button is released there. For a menu bar
    signal chosen(var item)
    signal opened
    signal closed
    signal previewClicked
    signal edgeReached(int direction) // Left or right was pressed and there is no submenu to go to

    // The whole state: the highlighted cell of every open level, -1 for none. A level under it is the submenu of that cell
    property var hot: []
    readonly property bool isOpen: hot.length > 0
    property bool option: false
    property int flashed: -1 // The chosen cell of the deepest level, while the menu is going away
    property point pointer // In the window, for the light in the highlighted row
    property bool pressing: false
    property bool byPointer: false // The light stays with the pointer, not with the keys
    property bool instant: false // No growing: the menu bar moves to the next menu
    property string mode: "below" // below, over, point
    property bool upward: false // openAt: above the point and centered on it, as the menus of the Dock
    property rect source
    property real seedRadius: 8 // The drop begins with the shape and the color of the button
    property color seedTint: "transparent"
    property color seedFill: "transparent"
    property Item seedItem: null // The button. While it is a part of the drop its plate is hidden and its label lies on the drop
    property Item seedPlate: null
    readonly property alias waiting: opener.running // For the submenu of the row under the pointer
    readonly property bool made: holder.active // The panels are there: from the opening until the last of the glass is gone
    readonly property var body: holder.item
    readonly property Item surface: body?.contentItem ?? root // Where the menu gets the pointer. While there is none: this item, which is never visible
    readonly property rect previewFrame: body?.lifted.frame ?? Qt.rect(0, 0, 0, 0)
    readonly property bool previewing: preview !== null && (body?.lifted.item ?? null) !== null
    property Item lastFocus: null
    property bool lastRing: false
    property point before // The last place of the pointer
    visible: false

    function panelAt(level: int): Item { return body?.panels.itemAt(level) ?? null; } // null while it is closed
    function rectOf(item: Item): rect { return item.mapToItem(null, 0, 0, item.width, item.height); }

    function open(item: Item, how: string): void {
        const plate = item.plate ?? null, solid = plate && (plate.color?.a ?? 0) > 0.9;
        seedRadius = Math.min(plate?.radius ?? item.radius ?? 8, item.height / 2);
        seedTint = solid ? plate.color : "transparent";
        seedPlate = plate; seedItem = plate ? item : null;
        seedFill = plate && !plate.glass && plate.color ? plate.color : "transparent";
        start(rectOf(plate ?? item), how === "over" ? "over" : "below");
    }
    function openAt(item: Item, x: real, y: real): void { const p = item.mapToItem(null, x, y); seedRadius = 8; seedTint = "transparent"; seedItem = seedPlate = null; start(Qt.rect(p.x, p.y, 0, 0), "point"); }
    /** For the `pressed` signal of an SControl: the same press can go on into the menu and choose there */
    function press(control: Item, how: string): void {
        const byKey = control.keyDown === true;
        open(control, how);
        if (byKey) { if (hot[0] < 0) go(1); return; }
        hold.from = control.mapToItem(null, control.pressPoint.x, control.pressPoint.y);
        hold.since = Date.now();
        hold.moved = false;
        hold.driver = control;
    }
    function start(rect: rect, how: string): void {
        holder.active = true;
        if (!isOpen) {
            lastFocus = surface.Window.window?.activeFocusItem ?? root.Window.window?.activeFocusItem ?? null;
            lastRing = lastFocus?.byKeyboard === true;
        }
        ending.stop(); opener.stop(); patience.stop();
        flashed = -1; pressing = false; option = false; typed.text = "";
        source = rect; mode = how;
        body.mouse.last = null;
        body.enabled = true;
        body.open();
        surface.forceActiveFocus(Qt.PopupFocusReason);
        const wasOpen = isOpen;
        hot = [-1];
        const first = panelAt(0);
        first.scroll = 0;
        if (how === "over") {
            const i = first.cells.findIndex(c => c.item.checked === true);
            if (i >= 0) hot = [i];
            first.scroll = first.frame.scroll;
        }
        if (!wasOpen) opened();
    }
    /** The menu bar: other items at another place, without animation */
    function moveTo(item: Item, select: bool): void {
        instant = true;
        open(item, "below");
        if (select) go(1);
        instant = false;
    }
    function close(): void {
        if (!isOpen) return;
        opener.stop(); patience.stop();
        hold.driver = null;
        pressing = false;
        const back = lastFocus, ring = lastRing;
        hot = [];
        body.enabled = false; // It fades and must not catch clicks
        if (back) {
            back.forceActiveFocus(Qt.PopupFocusReason);
            if ("byKeyboard" in back) back.byKeyboard = ring;
        }
        ending.restart();
        closed();
    }

    // Highlight and submenus
    function select(level: int, index: int): void {
        opener.stop(); patience.stop();
        if (hot[level] === index && hot.length === level + 1) return;
        hot = hot.slice(0, level).concat(index);
    }
    function openSubmenu(level: int, first: bool): bool {
        const cell = panelAt(level)?.cells[hot[level]];
        if (!cell?.submenu) return false;
        opener.stop();
        if (hot.length === level + 1) { hot = hot.concat(-1); panelAt(level + 1).scroll = 0; }
        if (first && hot[level + 1] < 0) go(1);
        return true;
    }
    function choose(level: int): void {
        const cell = panelAt(level).cells[hot[level]];
        if (!cell || !cell.selectable || openSubmenu(level, false)) return;
        const item = resolved(cell.item);
        if (item.keepsOpen ?? dismissBehavior === "disabled") return perform(item);
        flashed = level * 1000 + hot[level];
        close(); // At once: the glass pulls back while the action already runs
        perform(item);
    }
    function resolved(item: var): var { return option && item.alternate ? Object.assign({}, item, item.alternate) : item; }
    function perform(item: var): void {
        if (item.action) item.action(item);
        chosen(item);
    }

    // The highlighted row answers to the finger like any other control
    property Item touched: null
    function touch(p: point): void {
        const at = hit(p), row = at && at.index >= 0 ? at.panel.selection : null;
        if (!row) return;
        touched = row;
        const q = row.mapFromItem(null, p.x, p.y);
        SLiquid.press(row, q.x, q.y);
    }
    function drag(p: point): void {
        if (!touched) return;
        const q = touched.mapFromItem(null, p.x, p.y);
        SLiquid.move(touched, q.x, q.y);
    }
    function letGo(): void { if (touched) SLiquid.release(touched); touched = null; }

    // Pointer. Points are in the window
    function hit(p: point): var {
        for (let level = hot.length - 1; level >= 0; level--) {
            const panel = panelAt(level);
            if (panel.covers(p)) return { level, panel, index: panel.cellAt(p) };
        }
        return null;
    }
    function follow(p: point): void {
        if (!isOpen) return;
        pointer = p;
        byPointer = true;
        const at = hit(p), was = Qt.point(before.x, before.y); // A copy: points are live references
        for (let i = 0; i < hot.length; i++) panelAt(i).pushScroll(at?.level === i ? p : null);
        if (!at) {
            before = p;
            if (outside) outside(p);
            if (hot[hot.length - 1] >= 0) select(hot.length - 1, -1);
            return;
        }
        if (at.index === hot[at.level]) {
            before = p;
            patience.stop();
            if (hot.length > at.level + 1) { if (hot.length > at.level + 2 || hot[at.level + 1] >= 0) select(at.level + 1, -1); }
            else if (at.index >= 0 && at.panel.cells[at.index].submenu && !opener.running) opener.restart();
            return;
        }
        // On the way to an open submenu the pointer may cross other items
        if (hot.length > at.level + 1) {
            if (patience.running && Math.hypot(p.x - was.x, p.y - was.y) < 3) return;
            before = p;
            if (towards(was, p, panelAt(at.level + 1).frame)) { patience.point = p; patience.restart(); return; }
        }
        before = p;
        settle(at);
    }
    function settle(at: var): void {
        select(at.level, at.index);
        if (at.index >= 0 && at.panel.cells[at.index].submenu) opener.restart();
    }
    function towards(from: point, p: point, frame: var): bool { // p lies between the lines from `from` to the near corners
        const right = frame.x + frame.w / 2 > from.x, edge = right ? frame.x : frame.x + frame.w;
        const run = right ? p.x - from.x : from.x - p.x, whole = Math.abs(edge - from.x);
        if (run <= 0 || whole < 1) return false;
        const share = run / whole, slip = 2;
        return p.y >= from.y + (frame.y - 12 - from.y) * share - slip && p.y <= from.y + (frame.y + frame.h + 12 - from.y) * share + slip;
    }
    function release(p: point): void {
        if (!isOpen) return;
        const at = hit(p);
        if (!at) return previewing && body.lifted.covers(p) || outside && outside(p) ? undefined : close();
        if (at.index < 0) return;
        if (hot[at.level] !== at.index) select(at.level, at.index);
        choose(at.level);
    }

    // Keyboard
    function go(step: int): void { // To the next line, or the first one from nothing
        const level = hot.length - 1, panel = panelAt(level), now = panel.cells[hot[level]];
        let i = now ? hot[level] : step > 0 ? -1 : panel.cells.length;
        for (i += step; i >= 0 && i < panel.cells.length; i += step)
            if (panel.cells[i].selectable && (!now || panel.cells[i].y !== now.y)) return pick(level, now && step < 0 ? firstOfLine(panel, i, now) : i);
    }
    function firstOfLine(panel: Item, i: int, now: var): int { // Up into a row of icons: the one above, not the last one
        const line = panel.cells[i].y, middle = now.x + Math.min(now.w, 60) / 2;
        const same = panel.cells.map((c, k) => k).filter(k => panel.cells[k].y === line && panel.cells[k].selectable);
        return same.reduce((a, b) => Math.abs(panel.cells[b].x + panel.cells[b].w / 2 - middle) < Math.abs(panel.cells[a].x + panel.cells[a].w / 2 - middle) ? b : a);
    }
    function pick(level: int, index: int): void { select(level, index); panelAt(level).reveal(index); }
    function end(step: int): void { select(hot.length - 1, -1); go(step); }
    function sideways(step: int): void {
        const level = hot.length - 1, cells = panelAt(level).cells, now = cells[hot[level]];
        if (now?.kind === "palette") {
            for (let i = hot[level] + step; cells[i]?.y === now.y; i += step) if (cells[i].selectable) return pick(level, i);
            return;
        }
        const back = level > 0 && panelAt(level).frame.left ? 1 : -1; // A submenu may open to the left
        if (level > 0 && step === back) return select(level - 1, hot[level - 1]);
        if (step === -back && openSubmenu(level, true)) return;
        edgeReached(step);
    }
    function type(text: string): void {
        typed.text += text.toLowerCase();
        typed.restart();
        const level = hot.length - 1, i = panelAt(level).cells.findIndex(c => c.selectable && String(c.item.text ?? "").toLowerCase().startsWith(typed.text));
        if (i >= 0) pick(level, i);
    }
    function key(event: var): void {
        event.accepted = true;
        byPointer = false;
        if (event.key === Qt.Key_Alt) { option = true; return; }
        const far = event.modifiers & (Qt.ControlModifier | Qt.AltModifier);
        switch (event.key) {
        case Qt.Key_Down: return far ? end(-1) : go(1);
        case Qt.Key_Up: return far ? end(1) : go(-1);
        case Qt.Key_Home: case Qt.Key_PageUp: return end(1);
        case Qt.Key_End: case Qt.Key_PageDown: return end(-1);
        case Qt.Key_Right: return sideways(1);
        case Qt.Key_Left: return sideways(-1);
        case Qt.Key_Escape: return close();
        case Qt.Key_Space: if (typed.text !== "") return type(" "); // falls through
        case Qt.Key_Return: case Qt.Key_Enter: {
            if (event.isAutoRepeat) return; // The key that opened the menu is still held
            const level = hot.length - 1;
            if (hot[level] < 0) return level > 0 ? go(1) : close();
            if (!openSubmenu(level, true)) choose(level);
            return;
        }
        }
        if (event.text !== "" && event.text >= " " && !(event.modifiers & Qt.ControlModifier)) type(event.text);
    }

    Timer { id: opener; interval: 110; onTriggered: root.openSubmenu(root.hot.length - 1, false) }
    Timer { id: patience; interval: 260; property point point; onTriggered: { const at = root.hit(point); if (at) root.settle(at); } }
    Timer { id: typed; interval: 1000; property string text; onTriggered: text = "" }
    Timer { id: ending; interval: 40; repeat: true; onTriggered: if (!root.body.drop.moving && !root.body.fading && root.body.drop.taken === 0) { stop(); root.body.close(); Qt.callLater(root.unmake); } }
    function unmake(): void { if (!isOpen && !ending.running) holder.active = false; }
    Connections { // The press began on a button and is still held
        id: hold
        property Item driver: null
        property point from
        property real since
        property bool moved
        target: driver
        ignoreUnknownSignals: true
        function onPressPointChanged() {
            const p = hold.driver.mapToItem(null, hold.driver.pressPoint.x, hold.driver.pressPoint.y);
            if (!hold.moved && Math.hypot(p.x - hold.from.x, p.y - hold.from.y) < 5) return;
            hold.moved = true;
            root.follow(p);
        }
        function onReleased() {
            const control = hold.driver;
            if (!control) return; // Closed during the press
            const p = control.mapToItem(null, control.pressPoint.x, control.pressPoint.y);
            hold.driver = null;
            if (!hold.moved && Date.now() - hold.since < 400) return; // A click: the menu stays
            if (root.hit(p) === null && control.inReach) return;
            root.release(p);
        }
    }

    Loader {
        id: holder
        active: false
        sourceComponent: T.Popup {
            id: popup
            parent: T.Overlay.overlay
            readonly property alias panels: panels
            readonly property alias lifted: lifted
            readonly property alias drop: drop
            readonly property alias mouse: mouse
            readonly property bool fading: panels.count > 0 && Array.from({ length: panels.count }, (x, i) => panels.itemAt(i)).some(p => p?.visible) || lifted.opacity > 0 && lifted.active
            readonly property size bounds: Qt.size(parent?.width ?? 0, parent?.height ?? 0)
            width: root.isOpen ? bounds.width : 0 // While it fades, clicks go past it
            height: root.isOpen ? bounds.height : 0
            padding: 0
            margins: -1
            focus: true
            closePolicy: T.Popup.NoAutoClose
            contentItem: Item {
                id: surface
                focus: true
                Accessible.role: Accessible.PopupMenu
                Accessible.name: root.label
                Keys.onPressed: event => root.key(event)
                Keys.onReleased: event => { if (event.key === Qt.Key_Alt) root.option = false; event.accepted = true; }
                Rectangle {
                    width: popup.bounds.width; height: popup.bounds.height
                    color: Theme.scrim
                    visible: opacity > 0
                    opacity: root.previewing && root.isOpen ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.duration(170) } }
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    property bool inside: false
                    cursorShape: { const at = containsMouse && root.isOpen ? root.hit(Qt.point(mouseX, mouseY)) : null; return !at ? Qt.ArrowCursor : at.index >= 0 ? Qt.PointingHandCursor : at.panel.refusesAt(Qt.point(mouseX, mouseY)) ? Qt.ForbiddenCursor : Qt.ArrowCursor; }
                    onPressed: event => {
                        const p = Qt.point(event.x, event.y);
                        last = p;
                        inside = root.hit(p) !== null;
                        root.pressing = inside;
                        if (inside) { root.follow(p); root.touch(p); }
                        else if (root.previewing && lifted.covers(p)) { root.close(); root.previewClicked(); }
                        else root.close();
                    }
                    id: mouse
                    property var last: null // Qt sends hover for a still pointer when a popup opens or items change. It must not undo the keyboard
                    onPositionChanged: event => {
                        const first = last === null;
                        if (!first && event.x === last.x && event.y === last.y) return;
                        last = Qt.point(event.x, event.y);
                        if (first) return;
                        root.option = (event.modifiers & Qt.AltModifier) !== 0; root.follow(last);
                    }
                    onCanceled: root.pressing = false
                    onReleased: event => { root.pressing = false; root.letGo(); if (inside) root.release(Qt.point(event.x, event.y)); inside = false; }
                    onExited: if (!pressed) root.follow(Qt.point(-1, -1))
                    onWheel: event => { root.hit(Qt.point(event.x, event.y))?.panel.wheel(event.pixelDelta.y || event.angleDelta.y / 3); root.follow(Qt.point(event.x, event.y)); }
                }
                Loader { // The preview lifts out of its place
                    id: lifted
                    property real lift: root.isOpen && status === Loader.Ready ? 1 : 0
                    readonly property real t: Theme.reduceMotion ? 1 : lift
                    readonly property rect frame: {
                        const w = item?.implicitWidth ?? 0, h = item?.implicitHeight ?? 0, below = (panels.itemAt(0)?.contentH ?? 0) + 14;
                        const inside = (v, low, high) => Math.max(low, Math.min(high, v));
                        return Qt.rect(inside(root.source.x + root.source.width / 2 - w / 2, 12, popup.bounds.width - w - 12), inside(root.source.y + root.source.height / 2 - h / 2, 12, popup.bounds.height - h - below - 12), w, h);
                    }
                    function covers(p: point): bool { return p.x >= frame.x && p.y >= frame.y && p.x < frame.x + frame.width && p.y < frame.y + frame.height; }
                    active: root.preview !== null && popup.visible
                    sourceComponent: root.preview
                    width: frame.width; height: frame.height
                    x: root.source.x + root.source.width / 2 + (frame.x + frame.width / 2 - root.source.x - root.source.width / 2) * t - width / 2
                    y: root.source.y + root.source.height / 2 + (frame.y + frame.height / 2 - root.source.y - root.source.height / 2) * t - height / 2
                    scale: width > 0 ? 1 + (Math.min(1, root.source.width / width) - 1) * (1 - t) : 1
                    opacity: root.isOpen ? 1 : 0
                    Behavior on lift { SSpring { response: 0.38; dampingFraction: 0.78; epsilon: 0.001 } }
                    Behavior on opacity { NumberAnimation { duration: Theme.duration(150) } }
                }
                SMenuGlass { id: drop; menu: root; panels: panels; bounds: popup.bounds }
                Binding { target: root.seedPlate; when: drop.taken > 0 && root.seedPlate !== null; property: "opacity"; value: 1 - drop.taken }
                SMenuDrop { // Has let go of the menu and turns into the plate again
                    readonly property rect at: root.source
                    visible: (drop.near || drop.taken > 0) && (root.mode === "below" || root.mode === "over" && !root.isOpen) && root.seedPlate !== null
                    backdrop: root.backdrop; opaque: root.opaque; body: drop.body; presence: drop.holding ? 0.004 : Math.max(0.004, drop.taken) // Kept warm: its picture comes two frames late
                    area: at
                    drops: visible ? [{ x: at.x, y: at.y, w: at.width, h: at.height, r: Math.min(root.seedRadius, at.height / 2), tint: root.seedTint.a > 0 ? root.seedTint : root.seedFill }] : []
                }
                ShaderEffectSource { // The label of the button, over the drop
                    readonly property bool ripe: drop.holding || drop.taken > 0 // From the first frame in which the drop lies over the button
                    visible: root.seedItem !== null && (ripe || root.isOpen && drop.flows && !drop.ready) // Kept warm too, or the button would be without its label for the first frames
                    sourceItem: visible ? root.seedItem : null
                    hideSource: visible && ripe
                    width: root.seedItem?.width ?? 0; height: root.seedItem?.height ?? 0
                    readonly property point at: visible ? root.seedItem.mapToItem(null, 0, 0) : Qt.point(0, 0)
                    x: at.x; y: at.y + drop.sag * 0.4
                    opacity: !ripe ? 0.004 : root.mode === "over" && root.isOpen ? Math.max(0, 1 - (panels.itemAt(0)?.legible ?? 0) * 1.5) : 1 // Gives way to the same words in the menu
                }
                Repeater {
                    id: panels
                    onItemAdded: (index, item) => { if (index === 0) drop.first = item; }
                    model: 6 // Levels. Submenus deeper than one level are already too much
                    SMenuPanel { required property int index; level: index; menu: root; above: index > 0 ? panels.itemAt(index - 1) : null; bounds: popup.bounds; glass: drop }
                }
            }
        }
    }
}
