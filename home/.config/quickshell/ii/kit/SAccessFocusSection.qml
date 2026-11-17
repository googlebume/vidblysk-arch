import QtQuick

/**
 * .focusSection() with .prefersDefaultFocus(in:): one stop for Tab, arrows move to the nearest control inside.
 * Focus comes back to the control it left, the first time to `defaultItem`. resetFocus() forgets that.
 */
FocusScope {
    id: root
    property Item defaultItem: null
    property Item last: null
    default property alias content: holder.data
    implicitWidth: holder.childrenRect.width
    implicitHeight: holder.childrenRect.height
    Accessible.role: Accessible.Grouping

    function stops(item: Item, found: var): var {
        const list = found ?? [];
        for (const c of (item ?? holder).children) {
            if (!c.visible || !c.enabled) continue;
            if (c.activeFocusOnTab) list.push(c); else stops(c, list);
        }
        return list;
    }
    function current(): Item { return stops(null).find(i => i.activeFocus) ?? null; }
    function resetFocus(): void { last = null; (defaultItem ?? stops(null)[0])?.forceActiveFocus(Qt.TabFocusReason); }
    function go(dx: int, dy: int): bool {
        const from = current();
        if (!from) return false;
        const at = i => i.mapToItem(root, i.width / 2, i.height / 2), a = at(from);
        let best = null, near = 1e9;
        for (const i of stops(null)) {
            const b = at(i), along = (b.x - a.x) * dx + (b.y - a.y) * dy, aside = Math.abs((b.x - a.x) * dy) + Math.abs((b.y - a.y) * dx);
            if (i === from || along < 2 || along + aside * 3 >= near) continue; // Straight ahead is better than close
            near = along + aside * 3; best = i;
        }
        best?.forceActiveFocus(Qt.TabFocusReason);
        return best !== null;
    }
    function wire(): void { // An item handles Tab before its parents see it, so every stop gets the way out
        const all = stops(null);
        if (!all.length) return;
        const next = all[all.length - 1].nextItemInFocusChain(true), previous = all[0].nextItemInFocusChain(false);
        for (const i of all) { i.KeyNavigation.tab = next; i.KeyNavigation.backtab = previous; }
    }
    onActiveFocusChanged: {
        if (!activeFocus) { for (const i of stops(null)) i.focus = false; return; } // SControl shows its ring when `focus` changes, and a scope keeps it
        wire();
        // After the press of the mouse is handled: a click on a control must not be taken to another one
        Qt.callLater(() => { const c = root.current(), to = root.last ?? root.defaultItem; if (c && to && to !== c && c.byKeyboard && to.enabled) to.forceActiveFocus(Qt.TabFocusReason); else root.last = c ?? root.last; });
    }
    Keys.onPressed: event => {
        const to = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[event.key];
        if (to) { event.accepted = go(to[0], to[1]); last = current(); }
    }
    Item { id: holder; width: childrenRect.width; height: childrenRect.height }
}
