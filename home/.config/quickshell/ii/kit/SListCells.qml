import QtQuick

/**
 * Shows only the cells that are in view, whatever the count. Used by SList and SCollectionGrid.
 * `show(entries, animate)`: entries are [{ key, y, h, x?, w? }] sorted by y. The key is the identity: when an entry gets a new
 * place its cell springs there, a new one opens in place, a removed one collapses. Cells are reused, never destroyed.
 * `delegate` is created once in every cell and gets `cell`: read cell.entry.
 */
Item {
    id: root
    property Component delegate
    property real viewTop: 0 // The visible part
    property real viewSpan: 0
    property real overscan: 60
    property var floorOf: null // entry => the highest y a collapsing cell may go to
    property string growth: "height" // height: opens and collapses like a row; scale: like a tile
    readonly property alias count: store.count
    QtObject {
        id: store
        property var entries: []
        property var byKey: ({})
        property var cells: ({})
        property var spare: []
        property int count: 0
    }
    function entryOf(key: string): var { return store.byKey[key]; }
    function entryAt(index: int): var { return store.entries[index]; }
    function cellOf(key: string): Item { return store.cells[key] ?? null; }
    /** Index of the first entry that ends below y */
    function firstBelow(y: real): int {
        let a = 0, b = store.entries.length;
        while (a < b) {
            const mid = (a + b) >> 1;
            if (store.entries[mid].y + store.entries[mid].h > y) b = mid; else a = mid + 1;
        }
        return a;
    }
    function show(entries: var, animate: bool): void {
        const before = { entries: store.entries, byKey: store.byKey };
        const byKey = {};
        for (let i = 0; i < entries.length; i++) { entries[i].i = i; byKey[entries[i].key] = entries[i]; }
        store.entries = entries;
        store.byKey = byKey;
        store.count = entries.length;
        refresh(animate ? before : null);
        if (animate) settle.restart();
    }
    // Where the nearest neighbour above, that is in both layouts, ends now
    function mouth(list: var, entry: var, other: var): real {
        const floor = floorOf ? floorOf(entry) : 0;
        for (let i = entry.i - 1; i >= 0; i--) if (other[list[i].key]) {
            const near = store.byKey[list[i].key];
            return Math.max(floor, near.y + near.h);
        }
        return floor;
    }
    function refresh(before: var): void {
        let order = 0; // New ones open one after another
        const low = viewTop - overscan, high = viewTop + viewSpan + overscan, wanted = {};
        if (viewSpan > 0) for (let i = firstBelow(low); i < store.entries.length && store.entries[i].y < high; i++) wanted[store.entries[i].key] = store.entries[i];
        for (const key of Object.keys(store.cells)) {
            const cell = store.cells[key], now = store.byKey[key];
            if (wanted[key]) { if (cell.entry !== now) cell.place(now, before !== null); }
            else if (now && (before || (settle.running && cell.glide))) { if (cell.entry !== now) cell.place(now, true); } // Glides out of view
            else {
                delete store.cells[key];
                if (!now && before) cell.leave(growth === "height" ? mouth(before.entries, cell.entry, store.byKey) : cell.entry.y);
                else recycle(cell);
            }
        }
        for (const key in wanted) {
            if (store.cells[key]) continue;
            const entry = wanted[key], cell = store.spare.pop() ?? maker.createObject(root);
            store.cells[key] = cell;
            const old = before?.byKey[key];
            cell.place(entry, false);
            if (old) { // Comes from outside of the view, but not from too far
                cell.y = Math.max(low - entry.h - viewSpan / 2, Math.min(high + viewSpan / 2, old.y));
                if (old.x !== undefined) cell.x = old.x;
                cell.place(entry, true);
            } else if (before) cell.enter(growth === "height" ? mouth(store.entries, entry, before.byKey) : entry.y, Math.min(order++, 7));
        }
    }
    function recycle(cell: Item): void { cell.reset(); store.spare.push(cell); }
    onViewTopChanged: refresh(null)
    onViewSpanChanged: refresh(null)
    Timer { id: settle; interval: 700 * Theme.slow; onTriggered: root.refresh(null) }

    Component {
        id: maker
        Item {
            id: cell
            property var entry: null
            property bool glide: false
            property bool leaving: false
            property real grown: 1 // 0: closed
            width: entry?.w ?? root.width
            height: (entry?.h ?? 0) * (root.growth === "height" ? grown : 1)
            scale: root.growth === "height" ? 1 : 0.7 + 0.3 * grown
            opacity: Math.min(1, grown)
            visible: entry !== null
            clip: root.growth === "height" && grown < 1
            z: leaving ? -1 : 0
            function place(to: var, animate: bool): void {
                entry = to;
                glide = animate;
                x = to.x ?? 0;
                y = to.y;
            }
            function enter(from: real, order: int): void {
                glide = false; grown = 0; y = from;
                glide = true; y = entry.y;
                if (order > 0 && !Theme.reduceMotion) { late.interval = order * 26 * Theme.slow; late.restart(); } else grown = 1;
            }
            Timer { id: late; onTriggered: cell.grown = 1 }
            function leave(to: real): void { late.stop(); leaving = true; glide = true; grown = 0; y = to; }
            function reset(): void { late.stop(); glide = false; leaving = false; entry = null; grown = 1; }
            onGrownChanged: if (leaving && grown <= 0.004) Qt.callLater(() => { if (cell.leaving) root.recycle(cell); })
            Behavior on x { enabled: cell.glide; SSpring { response: 0.35 } }
            Behavior on y { enabled: cell.glide; SSpring { response: 0.35 } }
            Behavior on grown { enabled: cell.glide; SSpring { response: root.growth === "height" ? 0.3 : 0.36; dampingFraction: root.growth === "height" ? 1 : cell.leaving ? 1 : 0.68; epsilon: 0.004 } }
            Component.onCompleted: root.delegate.createObject(cell, { cell: cell })
        }
    }
}
