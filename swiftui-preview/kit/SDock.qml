import QtQuick
import "SMenuMotion.js" as Motion

/**
 * The Dock: icons on a common line that grow under the pointer, push each other aside and widen the glass.
 *
 *   SDock { items: [{ id, name, icon, colors: [a, b], running, badge }, { id: "s1", separator: true }, …]; backdrop: scene
 *           onLaunched: id => … ; onReordered: items => … }
 *
 * The scale around the pointer is 1 + extra · cos², `warp` is its integral and the point under the pointer stays where it is, so the tile
 * under the pointer is the same with and without the magnification. An icon pulled out of the row takes a drop of the glass with it:
 * a neck, then it parts; let go, it flows back. Keyboard: arrows, Home, End, Space or Enter; Ctrl with arrows moves the tile.
 * Set `running` of the item when the app is there: the bouncing stops.
 */
FocusScope {
    id: root
    property var items: []
    property real iconSize: 48
    property bool magnification: true
    property real maxExtra: magnification && !Theme.reduceMotion ? 0.9 : 0
    property Item backdrop: null
    readonly property alias current: root.currentTile
    signal launched(string id)
    signal reordered(var items)
    property var menu: null // id => items of its menu, on a right click or the Menu key. See SMenu
    readonly property alias menuItem: popup
    signal menuRequested(string id, real x, real y)
    function openMenu(tile: Item): void { // Over the icon, as in macOS
        const list = menu && tile ? menu(tile.entry.id) : [];
        if (!list.length) return;
        popup.items = list;
        popup.openAt(tile, tile.width / 2, tile.iconTop - 8);
    }
    SMenu { id: popup; upward: true }

    readonly property real panelHeight: Math.round(iconSize * 1.38)
    readonly property real foot: Math.round((panelHeight - iconSize) * 0.57)
    readonly property real tileWidth: iconSize + 8
    readonly property real separatorWidth: 16
    readonly property real padding: Math.max(10, panelHeight - iconSize - foot + 3)
    readonly property real reach: tileWidth * 2.75
    implicitWidth: Math.ceil(restWidth + maxExtra * reach + 60)
    implicitHeight: Math.ceil(foot + iconSize * (1 + maxExtra) + 46) // With a name above the biggest icon

    // Row at rest
    property var order: [] // Indices of items
    onItemsChanged: if (order.length !== items.length) { dropTile = dragged = pressed = hovered = currentTile = null; order = items.map((x, i) => i); }
    function widthOf(i: int): real { return items[i]?.separator ? separatorWidth : tileWidth; }
    readonly property var starts: { let x = padding; const out = []; for (const i of order) { out[i] = x; x += widthOf(i); } return out; }
    readonly property real restWidth: order.reduce((w, i) => w + widthOf(i), padding * 2)
    readonly property alias laying: laying.running // A new size is taken at once, only a new order flies
    Timer { id: laying; interval: 120; running: true }
    onWidthChanged: laying.restart()
    onTileWidthChanged: laying.restart()
    property real panelWidth: restWidth
    Behavior on panelWidth { enabled: !root.laying; SSpring { response: 0.36; dampingFraction: 0.8 } }
    readonly property real restLeft: Math.round((width - panelWidth) / 2)

    // Magnification
    property real pointerX: 0
    readonly property bool wanted: (pointer.containsMouse && pointer.near || keyed) && !dragged
    property real strength: wanted ? 1 : 0
    Behavior on strength { SSpring { response: root.wanted ? 0.24 : 0.36; dampingFraction: root.wanted ? 0.8 : 0.9; epsilon: 0.001 } }
    property bool keyed: activeFocus && currentTile !== null && byKeyboard
    property bool byKeyboard: false
    readonly property real extra: maxExtra * strength
    function warp(x: real): real {
        const t = Math.max(-reach, Math.min(reach, x - pointerX));
        return restLeft + x + extra * (t / 2 + reach / (2 * Math.PI) * Math.sin(Math.PI * t / reach));
    }
    Behavior on pointerX { enabled: root.keyed; SSpring { response: 0.28 } } // The pointer is followed exactly, the keys glide

    property Item hovered: null
    property Item pressed: null
    property Item dragged: null
    property Item currentTile: null
    function tileAt(x: real): Item { for (let i = 0; i < tiles.count; i++) { const t = tiles.itemAt(i); if (t && !t.separator && x >= t.goal && x < t.goal + t.restWidth) return t; } return null; }
    function tileOf(id: string): Item { for (let i = 0; i < tiles.count; i++) if (tiles.itemAt(i)?.entry.id === id) return tiles.itemAt(i); return null; }
    function launch(tile: Item): void {
        if (!tile || tile.separator) return;
        if (!tile.entry.running) tile.bounce();
        launched(tile.entry.id);
    }
    function move(tile: Item, to: int): void {
        const from = order.indexOf(tile.index), list = order.slice();
        if (to < 0 || to >= list.length || to === from) return;
        list.splice(to, 0, list.splice(from, 1)[0]);
        order = list;
    }
    function told(): void { reordered(order.map(i => items[i])); }

    activeFocusOnTab: true
    onActiveFocusChanged: { if (activeFocus && !pointer.pressed) { byKeyboard = true; if (!currentTile) step(1, -1); } else if (!activeFocus) byKeyboard = false; }
    function step(by: int, from: int): void {
        for (let i = from + by; i >= 0 && i < order.length; i += by) if (!items[order[i]].separator) { currentTile = tiles.itemAt(order[i]); glide(); return; }
    }
    function glide(): void { if (currentTile) pointerX = currentTile.goal + currentTile.restWidth / 2; }
    Accessible.role: Accessible.ToolBar
    Accessible.name: "Dock"
    Keys.onPressed: event => {
        const at = currentTile ? order.indexOf(currentTile.index) : -1, by = event.key === Qt.Key_Left ? -1 : event.key === Qt.Key_Right ? 1 : 0;
        byKeyboard = true;
        if (by && event.modifiers & Qt.ControlModifier) { if (currentTile) { move(currentTile, at + by); told(); Qt.callLater(glide); } }
        else if (by) step(by, at);
        else if (event.key === Qt.Key_Menu || event.key === Qt.Key_F10 && event.modifiers & Qt.ShiftModifier) openMenu(currentTile);
        else if (event.key === Qt.Key_Home) step(1, -1);
        else if (event.key === Qt.Key_End) step(-1, order.length);
        else if (!event.isAutoRepeat && (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) launch(currentTile);
        else return;
        event.accepted = true;
    }

    // Glass: the panel and the drop under an icon that was pulled out
    Item {
        id: panel
        x: root.warp(0); width: root.warp(root.panelWidth) - x
        y: root.height - height; height: root.panelHeight
        readonly property real radius: Math.min(24, height / 2)
    }
    SMenuDrop {
        id: drop
        backdrop: root.backdrop
        melt: 40
        area: Qt.rect(0, root.dropping ? -190 : root.height - root.panelHeight - 4, root.width, root.dropping ? root.height + 190 : root.panelHeight + 4)
        drops: {
            const list = [{ x: panel.x, y: panel.y, w: panel.width, h: panel.height, r: panel.radius }], t = root.dropTile;
            if (t && Theme.liquidGlass) {
                const margin = 7 * Motion.clamp(Math.hypot(t.offX, t.offY) / 16, 0, 1), i = t.iconBox; // Never smaller than the icon
                list.push({ x: i.x - margin, y: panel.y + i.y - margin, w: i.width + margin * 2, h: i.height + margin * 2, r: i.width * 0.235 + margin });
            }
            return list;
        }
    }
    readonly property alias glass: drop
    property Item dropTile: null
    readonly property bool dropping: dropTile !== null && (dropTile.offX !== 0 || dropTile.offY !== 0 || dropTile.dragged)
    onDroppingChanged: if (!dropping) Qt.callLater(() => { if (!dropping) dropTile = null; })

    MouseArea {
        id: pointer
        cursorShape: near ? Qt.PointingHandCursor : Qt.ArrowCursor
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        preventStealing: true
        property point from
        property var trail: []
        property bool near: false // On the glass or on an icon that stands out of it
        function track(x: real, y: real): void {
            if (root.dragged) return;
            near = x > panel.x - 4 && x < panel.x + panel.width + 4 && y > (root.strength > 0.4 ? root.height - root.foot - root.iconSize * (1 + root.maxExtra) : panel.y);
            root.keyed = Qt.binding(() => root.activeFocus && root.currentTile !== null && root.byKeyboard && !pointer.moved);
            if (near) root.pointerX = x - root.restLeft;
            root.hovered = near ? root.tileAt(root.pointerX) : null;
        }
        property bool moved: false
        onContainsMouseChanged: { moved = containsMouse; if (containsMouse) track(mouseX, mouseY); else { near = false; root.hovered = null; if (root.keyed) root.glide(); } }
        onPressed: event => {
            track(event.x, event.y);
            root.byKeyboard = false;
            root.forceActiveFocus(Qt.MouseFocusReason);
            root.byKeyboard = false;
            if (event.button === Qt.RightButton) { if (root.hovered) { root.menuRequested(root.hovered.entry.id, event.x, event.y); root.openMenu(root.hovered); } return; }
            root.pressed = root.hovered;
            from = Qt.point(event.x, event.y);
            trail = [];
        }
        onPositionChanged: event => {
            moved = true;
            track(event.x, event.y);
            const t = root.pressed ?? root.dragged;
            if (!pressed || !t) return;
            if (!root.dragged) {
                if (Math.hypot(event.x - from.x, event.y - from.y) < 7) return;
                root.dragged = root.dropTile = t;
                root.pressed = null; root.hovered = null;
            }
            const now = Date.now();
            trail = trail.filter(m => now - m[0] < 80).concat([[now, event.x, event.y]]);
            const beside = event.y > panel.y - root.iconSize * 0.8; // Near the row the others part
            if (beside) {
                const x = event.x - root.restLeft, own = root.widthOf(t.index);
                let to = 0, at = root.padding; // The place whose middle is the nearest
                for (const i of root.order) { if (i === t.index) continue; const w = root.widthOf(i); if (x > at + (own + w) / 2) to++; at += w; }
                root.move(t, to);
            }
            t.offX = event.x - (t.x + t.width / 2);
            t.offY = event.y - from.y;
        }
        onReleased: event => {
            const t = root.dragged, p = root.pressed;
            root.pressed = null;
            if (t) {
                const a = trail[0], b = trail[trail.length - 1], time = a && b ? (b[0] - a[0]) / 1000 : 0, still = time <= 0 || Date.now() - b[0] > 60;
                root.dragged = null;
                t.offX = event.x - (t.x + t.width / 2);
                t.letGo(still ? 0 : (b[1] - a[1]) / time, still ? 0 : (b[2] - a[2]) / time);
                root.told();
            } else if (p && p === root.hovered) { root.currentTile = p; root.launch(p); }
            track(event.x, event.y);
        }
        onCanceled: { root.pressed = null; if (root.dragged) { const t = root.dragged; root.dragged = null; t.letGo(0, 0); } }
    }
    Item {
        y: panel.y; width: parent.width; height: root.panelHeight
        Repeater {
            id: tiles
            model: root.items.length
            SDockTile { required property int index; dock: root; entry: root.items[index] ?? {}; goal: root.starts[index] ?? 0 }
        }
    }
    Rectangle { // Name
        id: tag
        property Item tile: null
        readonly property Item current: root.hovered ?? (root.keyed ? root.currentTile : null)
        onCurrentChanged: if (current) tile = current
        x: tile ? Math.round(Motion.clamp(tile.x + (tile.width - width) / 2, 4, root.width - width - 4)) : 0
        y: tile ? Math.round(panel.y + tile.iconTop - height - 9) : 0
        width: Math.ceil(words.implicitWidth) + 22; height: words.implicitHeight + 11; radius: height / 2
        color: Theme.raisedBg; border.width: 1; border.color: Theme.separator
        opacity: current && !root.pressed && !root.dragged && !current.bouncing ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.duration(90) } }
        SText { id: words; anchors.centerIn: parent; text: tag.tile?.entry.name ?? ""; font.weight: 500 }
        SGlassRim { strength: 0.3 }
    }
}
