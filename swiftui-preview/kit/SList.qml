import QtQuick

/**
 * List. Any number of rows: only the visible ones exist.
 *   SList { sections: [{ id: "a", header: "Скриньки", footer: "…", collapsible: true, rows: [{ id: "1", title: "Вхідні", icon: "inbox", badge: 3 }] }] }
 * or `rows: [...]` for one section without a header. A row: id, title, subtitle, icon, tint, value, badge, badgeProminence, checked, link,
 * disabled, selectionDisabled, moveDisabled, deleteDisabled, background, separator, separatorTint, separatorInset, children (an outline).
 * The list edits `sections` itself, like a Binding does, and every change animates by id. Changes from outside animate too.
 * listStyle: automatic, plain, inset, insetGrouped, sidebar, bordered
 * Keyboard: arrows, Shift+arrows, Alt+Up/Down (first, last), Home, End, Page, Ctrl+A, type to select, Enter (rename or open), F2,
 * Delete, Ctrl+Z, Ctrl+Shift+Z, Ctrl+R (refresh), Alt+Shift+Up/Down (move the row), Left and Right for an outline (with Alt: all levels).
 */
FocusScope {
    id: root
    SKeep { id: kept; of: root; name: "selection"; root.selection: kept.next }
    SKeep { id: keptOpen; of: root; name: "expanded"; root.expanded: keptOpen.next }
    SKeep { id: keptFolds; of: root; name: "collapsed"; root.collapsed: keptFolds.next }
    property var sections: []
    property var rows: null
    property string listStyle: "automatic"
    property string controlSize: "regular"
    property string selectionMode: "single" // none, single, multiple
    property var selection: [] // Ids
    property Component rowDelegate: null // Your own row. Gets `line`: line.row, line.selected, line.ink, line.lead
    property var rowHeight: null // Number or row => number
    property real minRowHeight: 0 // \.defaultMinListRowHeight
    property real minHeaderHeight: 0 // \.defaultMinListHeaderHeight
    property real rowSpacing: 0
    property real sectionSpacing: st.sectionSpacing
    property real insetLeft: st.inset // .listRowInsets
    property real insetRight: st.inset + (sectionIndexVisible ? 14 : 0)
    property string headerProminence: "standard" // standard, increased
    property string badgeProminence: "standard" // decreased, standard, increased
    property color itemTint: Theme.accent // .listItemTint
    property color separatorTint: Theme.separator
    property string rowSeparator: "automatic" // automatic, visible, hidden
    property bool alternatingRowBackgrounds: listStyle === "bordered"
    property bool stickyHeaders: st.sticky
    property bool hoverEffect: true
    property bool animateChanges: true
    property bool canRename: false
    property bool canDelete: false
    property bool canMove: false
    property bool acceptsDrops: false // Shows a line between rows; the signal `dropped` tells the place
    property var swipeActions: null // row => ({ leading: [{ id, text, icon, tint, role }], trailing: [], fullSwipe: true })
    property bool refreshable: false
    property bool refreshing: false // Set it to false when the new data is here
    property bool hasMore: false
    property bool loadingMore: false
    property bool loading: false
    property Component placeholder: null // Shown when there are no rows
    property bool sectionIndexVisible: false // Section: indexLabel
    property var expanded: [] // Ids of open branches
    property var collapsed: [] // Ids of closed sections
    property real indentWidth: 16
    property var keyFilter: null // event => true when handled. For STable and SColumnBrowser
    property var typeText: row => row.title ?? "" // What the typed letters are compared with
    property bool showsScroller: true
    property string label: "" // Accessible name

    signal activated(string id) // Double click or Enter
    signal renamed(string id, string title)
    signal deleted(var ids)
    signal moved(var ids, string sectionId, int index)
    signal swipeAction(string id, string action)
    signal dropped(string sectionId, int index, var drop)
    signal contextRequested(string id, real x, real y)
    signal refresh
    signal loadMore

    readonly property var st: ({
        plain: { inset: 12, selectionInset: 0, selectionRadius: 0, sectionSpacing: 0, sticky: true, minRow: 24 },
        inset: { inset: 18, selectionInset: 10, selectionRadius: 6, sectionSpacing: 6, sticky: true, minRow: 24, pad: 6 },
        insetGrouped: { inset: 14, selectionInset: 0, selectionRadius: 0, sectionSpacing: 16, sticky: false, minRow: 30, card: true, margin: 14, pad: 12 },
        sidebar: { inset: 16, selectionInset: 8, selectionRadius: 8, sectionSpacing: 10, sticky: false, minRow: 28, pad: 8, noSeparators: true },
        bordered: { inset: 10, selectionInset: 0, selectionRadius: 0, sectionSpacing: 0, sticky: true, minRow: 24, frame: true, noSeparators: true }
    })[listStyle === "automatic" ? "inset" : listStyle]
    readonly property bool separators: rowSeparator === "visible" || (rowSeparator === "automatic" && !st.noSeparators && !alternatingRowBackgrounds)
    readonly property bool focused: activeFocus && Theme.windowActive
    readonly property real chevronWidth: 18
    readonly property int count: cells.count
    readonly property alias flick: flick
    readonly property alias contentHeight: store.total
    readonly property alias selectedMap: store.selectedMap
    readonly property alias expandedMap: store.expandedMap
    readonly property alias hiddenMap: store.hidden
    readonly property alias outline: store.outline
    readonly property alias editingKey: store.editingKey
    readonly property alias hoverKey: mouse.hoverKey
    readonly property alias pressedKey: mouse.pressedKey
    readonly property alias currentKey: store.currentKey
    readonly property alias swipedKey: store.swipedKey
    readonly property alias swipeX: swipe.value
    readonly property alias swiped: store.swiped
    readonly property alias swipeFull: store.swipeFull
    readonly property bool canUndo: store.undo.length > 0
    readonly property bool canRedo: store.redo.length > 0
    readonly property bool dragging: store.drag !== null
    property bool byKeyboard: false

    implicitWidth: 280
    implicitHeight: Math.min(store.total + (st.frame ? 2 : 0), 320)
    activeFocusOnTab: true
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    Accessible.role: outline ? Accessible.Tree : Accessible.List
    Accessible.name: label
    Accessible.focusable: true

    QtObject {
        id: store
        property bool ready: false
        property var heads: [] // [{ y, h, end, section, open, from, until }]
        property var footers: ({}) // Heights, told by the footers themselves
        property real total: 0
        property bool outline: false
        property var selectedMap: ({})
        property var expandedMap: ({})
        property var collapsedMap: ({})
        property var hidden: ({})
        property string currentKey: ""
        property string anchorKey: ""
        property string editingKey: ""
        property string typed: ""
        property string swipedKey: ""
        property var swiped: ({ leading: [], trailing: [] })
        property bool swipeFull: false
        property var drag: null // { keys, map, h, section, index, grab, entry }
        property var undo: []
        property var redo: []
    }
    function toMap(keys: var): var { const m = {}; for (const k of keys) m[k] = true; return m; }
    onRowsChanged: if (rows) sections = [{ id: "", rows: rows }]
    onSectionsChanged: relayout(animateChanges)
    onSelectionChanged: {
        const before = store.selectedMap;
        store.selectedMap = toMap(selection);
        flowTo(Object.keys(before));
    }
    readonly property alias flow: drop_
    // One row to another: the plate flows. Many rows, a far place or a row that is moved: it only changes
    function flowTo(before: var): void {
        const to = selection.length === 1 ? String(selection[0]) : "", from = before.length === 1 ? before[0] : "";
        const a = entryOf(from), b = entryOf(to), seen = e => e.y + e.h > flick.contentY - 40 && e.y < flick.contentY + flick.height + 40;
        if (from === to) return;
        if (!store.ready || !visible || store.drag || !a || !b || a.row.background !== undefined || b.row.background !== undefined || !(drop_.flowing || seen(a)) || !seen(b)) return drop_.stop();
        drop_.go(plateOf(from), () => root.plateOf(root.selection.length === 1 ? String(root.selection[0]) : ""));
    }
    function plateOf(key: string): rect {
        const e = entryOf(key), cell = cells.cellOf(key), gap = st.selectionInset;
        return e ? Qt.rect((e.x ?? 0) + gap, cell?.y ?? e.y, (e.w ?? flick.width) - gap * 2, e.h) : Qt.rect(0, 0, 0, 0);
    }
    onExpandedChanged: { store.expandedMap = toMap(expanded); relayout(animateChanges); }
    onCollapsedChanged: { store.collapsedMap = toMap(collapsed); relayout(animateChanges); }
    readonly property real sizeSignature: Theme.textScale * 1000 + rowSpacing + sectionSpacing * 7 + minRowHeight * 11 + minHeaderHeight * 13
    onSizeSignatureChanged: relayout(false)
    onListStyleChanged: relayout(false)
    onRowHeightChanged: relayout(false)
    onHeaderProminenceChanged: relayout(false)
    onControlSizeChanged: relayout(false)
    onActiveFocusChanged: {
        if (!activeFocus) byKeyboard = false;
        else if (!mouse.pressed) byKeyboard = true;
    }
    Component.onCompleted: { store.ready = true; relayout(false); }
    Component.onDestruction: store.ready = false

    // ---- Layout. Heights are known in advance, so places are exact even for 10 000 rows
    function heightOf(row: var): real {
        const own = typeof rowHeight === "function" ? rowHeight(row) : rowHeight;
        if (own) return own;
        const least = Math.max(minRowHeight, st.minRow + ({ mini: -6, small: -3, large: 6, extraLarge: 12 }[controlSize] ?? 0));
        return Math.max(least, Math.round(Theme.textSize("body") * 1.25) + 8 + (row.subtitle ? Math.round(Theme.textSize("subheadline") * 1.3) + 6 : 0));
    }
    function headHeight(section: var): real {
        if (!section.header) return 0;
        const big = (section.headerProminence ?? headerProminence) === "increased";
        return Math.max(minHeaderHeight, Math.round(Theme.textSize(big ? "title3" : "subheadline") * 1.3) + (big ? 14 : 12));
    }
    function relayout(animate: bool): void {
        if (!store.ready) return;
        const entries = [], heads = [], pad = st.pad ?? 0, x = st.margin ?? 0, w = x > 0 ? Math.max(0, flick.width - x * 2) : undefined;
        const drag = store.drag;
        let y = pad, outline = false;
        const add = (row, depth, s, parent) => {
            const h = heightOf(row);
            entries.push({ key: String(row.id), y: y, h: h, x: x, w: w, row: row, depth: depth, section: s, parent: parent });
            y += h + rowSpacing;
            if (row.children) {
                outline = true;
                if (store.expandedMap[row.id]) for (const child of row.children) add(child, depth + 1, s, String(row.id));
            }
        };
        for (let s = 0; s < sections.length; s++) {
            const section = sections[s], h = headHeight(section), open = !(section.collapsible && store.collapsedMap[section.id]);
            if (s > 0) y += sectionSpacing;
            const head = { y: y, h: h, section: section, open: open, from: y + h, until: 0, end: 0, i: entries.length, n: 0 };
            y += h;
            if (open) {
                const start = entries.length;
                let at = 0;
                for (const row of section.rows) {
                    if (drag?.map[row.id]) continue;
                    if (drag && drag.section === s && drag.index === at) { drag.y = y; y += drag.h; }
                    add(row, 0, s, "");
                    at++;
                }
                if (drag && drag.section === s && drag.index >= at) { drag.y = y; y += drag.h; }
                if (entries.length > start) { entries[start].first = true; entries[entries.length - 1].last = true; }
                head.n = entries.length - start;
            }
            head.until = y;
            if (section.footer && open) y += store.footers[s] ?? 20;
            head.end = y;
            heads.push(head);
        }
        store.outline = outline;
        if (sectionRepeater.count !== heads.length || !animate) sectionRepeater.still = true;
        store.heads = heads;
        cells.show(entries, animate && store.ready);
        store.total = y + pad;
        sectionRepeater.still = false;
        if (!animate) flick.returnToBounds();
    }

    // ---- Selection
    function entryOf(key: string): var { return cells.entryOf(key); }
    function entryAt(i: int): var { return cells.entryAt(i); }
    function isSelectedAt(i: int): bool { const e = cells.entryAt(i); return e !== undefined && store.selectedMap[e.key] === true; }
    function joins(a: int, b: int): bool {
        const p = cells.entryAt(a), q = cells.entryAt(b);
        return rowSpacing === 0 && p !== undefined && q !== undefined && p.section === q.section && store.selectedMap[p.key] === true && store.selectedMap[q.key] === true;
    }
    function canPick(entry: var): bool { return entry !== undefined && !entry.row.selectionDisabled && !entry.row.disabled; }
    function takeFocus(): void { forceActiveFocus(Qt.MouseFocusReason); }
    function pick(key: string): void {
        store.currentKey = key;
        store.anchorKey = key;
        if (selectionMode !== "none" && canPick(entryOf(key))) kept.take([key]);
    }
    function pickRange(from: string, to: string): void {
        const a = entryOf(from), b = entryOf(to);
        if (!b) return;
        if (!a || selectionMode !== "multiple") return pick(to);
        const keys = [];
        for (let i = Math.min(a.i, b.i); i <= Math.max(a.i, b.i); i++) if (canPick(cells.entryAt(i))) keys.push(cells.entryAt(i).key);
        kept.take(keys);
        store.currentKey = to;
    }
    function togglePick(key: string): void {
        if (selectionMode === "none" || !canPick(entryOf(key))) return;
        if (selectionMode === "single") kept.take(store.selectedMap[key] ? [] : [key]);
        else kept.take(store.selectedMap[key] ? selection.filter(k => k !== key) : selection.concat([key]));
        store.currentKey = key;
        store.anchorKey = key;
    }
    function selectAll(): void {
        if (selectionMode !== "multiple") return;
        const keys = [];
        for (let i = 0; i < cells.count; i++) if (canPick(cells.entryAt(i))) keys.push(cells.entryAt(i).key);
        kept.take(keys);
    }
    function go(from: int, direction: int, extend: bool): void { // The next row that can be selected
        for (let i = from; i >= 0 && i < cells.count; i += direction) {
            const e = cells.entryAt(i);
            if (selectionMode !== "none" ? !canPick(e) : e.row.disabled) continue;
            if (extend && selectionMode === "multiple" && entryOf(store.anchorKey)) pickRange(store.anchorKey, e.key); else pick(e.key);
            return reveal(e.key);
        }
    }
    function reveal(key: string): void {
        const e = entryOf(key);
        if (!e) return;
        const over = stickyHeaders ? store.heads[e.section].h : 0;
        if (e.y - over < flick.contentY) flick.contentY = Math.max(0, e.i === 0 ? 0 : e.y - over);
        else if (e.y + e.h > flick.contentY + flick.height) flick.contentY = Math.min(Math.max(0, store.total - flick.height), e.y + e.h + 2 - flick.height);
    }
    function scrollTo(key: string): void { const e = entryOf(key); if (e) scrollToY(e.y - (stickyHeaders ? store.heads[e.section].h : 0)); }
    function scrollToY(y: real): void { flick.contentY = Math.max(0, Math.min(store.total - flick.height, y)); }
    function typeSelect(text: string): void {
        store.typed = typing.running ? store.typed + text.toLowerCase() : text.toLowerCase();
        typing.restart();
        const n = cells.count, now = entryOf(store.currentKey)?.i ?? -1, first = store.typed.length === 1 ? now + 1 : Math.max(0, now);
        for (let k = 0; k < n; k++) {
            const e = cells.entryAt((first + k) % n);
            if (canPick(e) && String(typeText(e.row)).toLowerCase().startsWith(store.typed)) { pick(e.key); return reveal(e.key); }
        }
    }
    Timer { id: typing; interval: 1000 }

    // ---- Changes, with undo
    function edit(next: var): void {
        store.undo = store.undo.slice(-49).concat([sections]);
        store.redo = [];
        sections = next;
    }
    function undo(): void {
        if (!store.undo.length) return;
        const last = store.undo[store.undo.length - 1];
        store.redo = store.redo.concat([sections]);
        store.undo = store.undo.slice(0, -1);
        sections = last;
    }
    function redo(): void {
        if (!store.redo.length) return;
        const last = store.redo[store.redo.length - 1];
        store.undo = store.undo.concat([sections]);
        store.redo = store.redo.slice(0, -1);
        sections = last;
    }
    function changeRows(rows: var, change: var): var { // Copies only the branches that change. change returns null to delete
        let same = true;
        const next = [];
        for (const row of rows) {
            let r = change(row);
            if (r && r.children) { const c = changeRows(r.children, change); if (c !== r.children) r = Object.assign({}, r, { children: c }); }
            if (r !== row) same = false;
            if (r) next.push(r);
        }
        return same ? rows : next;
    }
    function changeAll(change: var): var { return sections.map(s => { const r = changeRows(s.rows, change); return r === s.rows ? s : Object.assign({}, s, { rows: r }); }); }
    function deleteRows(ids: var): void {
        const gone = toMap(ids.filter(id => !entryOf(id)?.row.deleteDisabled));
        const list = Object.keys(gone);
        if (!list.length) return;
        // The selection goes to the next row, else the keyboard would lose its place
        let next = "", last = -1;
        for (const id of list) last = Math.max(last, entryOf(id)?.i ?? -1);
        for (let i = last + 1; i < cells.count && next === ""; i++) if (canPick(cells.entryAt(i)) && !gone[cells.entryAt(i).key]) next = cells.entryAt(i).key;
        for (let i = last - 1; i >= 0 && next === ""; i--) if (canPick(cells.entryAt(i)) && !gone[cells.entryAt(i).key]) next = cells.entryAt(i).key;
        const hadSelected = list.some(id => store.selectedMap[id]);
        edit(changeAll(row => gone[row.id] ? null : row));
        if (hadSelected) { kept.take(selection.filter(k => !gone[k])); if (!selection.length && next !== "") pick(next); }
        deleted(list);
    }
    function startEdit(key: string): void {
        const e = entryOf(key);
        if (!canRename || !e || e.row.disabled || e.row.renameDisabled) return;
        reveal(key);
        store.editingKey = key;
    }
    function endEdit(): void { keys.focus = true; store.editingKey = ""; }
    function commitName(key: string, text: string): void {
        endEdit();
        edit(changeAll(row => String(row.id) === key ? Object.assign({}, row, { title: text }) : row));
        renamed(key, text);
    }

    // ---- Outline and sections
    function branchIds(row: var, into: var): var { if (row.children) { into.push(String(row.id)); for (const c of row.children) branchIds(c, into); } return into; }
    function setExpanded(key: string, open: bool, deep: bool): void {
        const e = entryOf(key);
        if (!e || !e.row.children) return;
        const ids = deep ? branchIds(e.row, []) : [key], set = toMap(ids);
        const rest = expanded.filter(k => !set[k]);
        // A closed branch takes the selection of its children
        if (!open) for (let i = e.i + 1; i < cells.count && cells.entryAt(i).depth > e.depth; i++) if (store.selectedMap[cells.entryAt(i).key]) { pick(key); break; }
        keptOpen.take(open ? rest.concat(ids) : rest);
    }
    function toggleSection(id: string): void { keptFolds.take(store.collapsedMap[id] ? collapsed.filter(k => k !== id) : collapsed.concat([id])); }

    // ---- Swipe actions
    function actionsOf(row: var): var {
        const own = swipeActions ? swipeActions(row) : null;
        const set = { leading: own?.leading ?? [], trailing: own?.trailing ?? [], fullSwipe: own?.fullSwipe !== false };
        if (!set.trailing.length && canDelete && !row.deleteDisabled) set.trailing = [{ id: "delete", text: Theme.tr("Видалити"), icon: "delete", role: "destructive" }];
        return set;
    }
    function beginSwipe(key: string): bool {
        const e = entryOf(key);
        if (!e || e.row.disabled) return false;
        if (store.swipedKey !== key) {
            const set = actionsOf(e.row);
            if (!set.leading.length && !set.trailing.length) return false;
            swipe.hold(0);
            store.swiped = set;
            store.swipedKey = key;
            store.swipeFull = false;
        }
        swipe.raw = swipe.value;
        swipe.running = false;
        return true;
    }
    function swipeOpenWidth(side: real): real { return (side > 0 ? store.swiped.leading : store.swiped.trailing).length * Math.max(58, 58 * Theme.textScale); }
    function swipeTo(raw: real): void {
        swipe.raw = raw;
        const side = Math.sign(raw), open = swipeOpenWidth(side), over = Math.abs(raw) - open, w = flick.width;
        // Past the buttons it follows only when a full swipe means something, else it resists
        const soft = d => (1 - 1 / (d * 0.55 / 80 + 1)) * 80;
        swipe.value = side * (over <= 0 ? Math.abs(raw) : open > 0 && store.swiped.fullSwipe ? Math.min(w, open + over) : open + soft(over));
        store.swipeFull = open > 0 && store.swiped.fullSwipe && Math.abs(swipe.value) > Math.max(w * 0.55, open + 20);
    }
    function endSwipe(speed: real): void {
        if (store.swipedKey === "") return;
        const v = swipe.value, side = Math.sign(v), open = swipeOpenWidth(side), key = store.swipedKey;
        if (store.swipeFull) return runSwipe(key, (side > 0 ? store.swiped.leading : store.swiped.trailing)[0]);
        const ahead = v + speed * 0.15;
        swipe.go(open > 0 && ahead * side > open / 2 ? side * open : 0, speed);
    }
    function closeSwipe(): void { if (store.swipedKey !== "") { store.swipeFull = false; swipe.go(0, 0); } }
    function runSwipe(key: string, action: var): void {
        if (action.id === "delete" && canDelete) { deleteRows([key]); swipe.hold(0); store.swipedKey = ""; store.swipeFull = false; }
        else closeSwipe();
        swipeAction(key, action.id);
    }
    SListSpring {
        id: swipe
        property real raw: 0
        response: 0.35; dampingFraction: 0.9
        onSettled: if (value === 0) store.swipedKey = ""
    }
    Timer { id: wheelEnd; interval: 130; onTriggered: root.endSwipe(0) }

    // ---- Move by drag
    function canDrag(key: string): bool { const e = entryOf(key); return canMove && e !== undefined && e.depth === 0 && !e.row.moveDisabled && !e.row.disabled; }
    function startMove(key: string, y: real): void { // y: in the content
        const e = entryOf(key), all = store.selectedMap[key] ? selection.filter(k => canDrag(k)) : [key];
        all.sort((a, b) => entryOf(a).i - entryOf(b).i);
        closeSwipe();
        let index = 0;
        const map = toMap(all), rows = sections[e.section].rows;
        for (const r of rows) { if (String(r.id) === key) break; if (!map[r.id]) index++; }
        store.drag = { keys: all, map: map, h: all.length * (e.h + rowSpacing), section: e.section, index: index, grab: y - e.y, entry: e, y: e.y };
        store.hidden = map;
        carried.entry = e;
        carried.amount = all.length;
        drop.hold(e.y);
        relayout(true);
    }
    function moveTo(y: real): void { // y: of the pointer in the content
        const d = store.drag;
        if (!d) return;
        const raw = y - d.grab, low = 0, high = Math.max(0, store.total - d.entry.h);
        const soft = v => (1 - 1 / (v * 0.55 / 18 + 1)) * 18;
        const place = raw < low ? low - soft(low - raw) : raw > high ? high + soft(raw - high) : raw;
        drop.speed(place);
        drop.value = place;
        const top = place, bottom = place + d.h, middle = place + d.entry.h / 2;
        let s = 0;
        for (let i = 1; i < store.heads.length; i++) if (store.heads[i].open && store.heads[i].y + store.heads[i].h / 2 < middle) s = i;
        const head = store.heads[s];
        let index = 0;
        // Rows before the gap wait for the upper edge, rows after it for the lower one: no trembling
        for (let i = head.i; i < head.i + head.n; i++) {
            const e = cells.entryAt(i);
            if (e.depth > 0) continue;
            if (e.y + e.h / 2 < (e.y < d.y ? top : bottom)) index++; else break;
        }
        if (s !== d.section || index !== d.index) { d.section = s; d.index = index; relayout(true); }
    }
    function endMove(save: bool): void {
        const d = store.drag;
        if (!d) return;
        if (save) {
            const picked = [];
            for (const s of sections) for (const r of s.rows) if (d.map[r.id]) picked.push(r);
            const next = sections.map((s, i) => {
                const rest = s.rows.filter(r => !d.map[r.id]);
                if (i === d.section) rest.splice(d.index, 0, ...picked);
                return Object.assign({}, s, { rows: rest });
            });
            const same = next.every((s, i) => s.rows.length === sections[i].rows.length && s.rows.every((r, k) => r === sections[i].rows[k]));
            store.drag = null;
            if (same) relayout(true); else { edit(next); moved(d.keys, String(sections[d.section].id ?? ""), d.index); }
        } else { store.drag = null; relayout(true); }
        drop.go(entryOf(d.entry.key)?.y ?? drop.value, drop.last);
    }
    function moveByKeyboard(direction: int): void {
        const e = entryOf(store.currentKey);
        if (!e || !canDrag(e.key)) return;
        const rows = sections[e.section].rows.slice(), at = rows.findIndex(r => String(r.id) === e.key), to = at + direction;
        if (to < 0 || to >= rows.length) return;
        rows.splice(to, 0, rows.splice(at, 1)[0]);
        edit(sections.map((s, i) => i === e.section ? Object.assign({}, s, { rows: rows }) : s));
        moved([e.key], String(sections[e.section].id ?? ""), to);
        reveal(e.key);
    }
    SListSpring {
        id: drop
        property real last: 0
        property real stamp: 0
        function speed(to: real): void {
            const now = Date.now(), dt = Math.max(1, now - stamp) / 1000;
            last = dt > 0.1 ? 0 : last * 0.4 + 0.6 * (to - value) / dt;
            stamp = now;
        }
        onSettled: if (!store.drag) { store.hidden = {}; carried.entry = null; }
    }
    FrameAnimation { // Scrolls when a dragged row or a range comes to the edge
        running: mouse.pressed && (mouse.mode === "move" || mouse.mode === "range") && mouse.edge !== 0 && store.total > flick.height
        onTriggered: {
            root.scrollToY(flick.contentY + mouse.edge * frameTime * 14);
            mouse.track();
        }
    }

    // ---- Look
    Rectangle {
        anchors.fill: parent
        radius: Theme.radius.small
        color: root.listStyle === "sidebar" ? "transparent" : root.st.card ? Theme.windowBg : Theme.contentBg
    }
    Item { // Holds the keyboard, so the editor of a name can take it for a while
        id: keys
        focus: true
        Keys.onPressed: event => {
            root.byKeyboard = true;
            if (root.keyFilter && root.keyFilter(event)) { event.accepted = true; return; }
            const shift = (event.modifiers & Qt.ShiftModifier) !== 0, ctrl = (event.modifiers & Qt.ControlModifier) !== 0, alt = (event.modifiers & Qt.AltModifier) !== 0;
            const now = root.entryOf(store.currentKey), i = now?.i ?? -1, last = cells.count - 1;
            event.accepted = true;
            switch (event.key) {
            case Qt.Key_Down:
                if (alt && shift) root.moveByKeyboard(1);
                else if (alt || ctrl) root.go(last, -1, shift);
                else root.go(now ? Math.min(last, i + 1) : 0, 1, shift);
                break;
            case Qt.Key_Up:
                if (alt && shift) root.moveByKeyboard(-1);
                else if (alt || ctrl) root.go(0, 1, shift);
                else root.go(now ? Math.max(0, i - 1) : last, -1, shift);
                break;
            case Qt.Key_Right:
                if (!now?.row.children) event.accepted = false;
                else if (!store.expandedMap[now.key]) root.setExpanded(now.key, true, alt);
                else if (alt) root.setExpanded(now.key, true, true);
                else if (now.row.children.length) root.go(i + 1, 1, false);
                break;
            case Qt.Key_Left:
                if (now?.row.children && store.expandedMap[now.key]) root.setExpanded(now.key, false, alt);
                else if (now && now.parent !== "") { root.pick(now.parent); root.reveal(now.parent); }
                else event.accepted = false;
                break;
            case Qt.Key_Home: root.scrollToY(0); break;
            case Qt.Key_End: root.scrollToY(store.total); break;
            case Qt.Key_PageUp: root.scrollToY(flick.contentY - flick.height * 0.9); break;
            case Qt.Key_PageDown: root.scrollToY(flick.contentY + flick.height * 0.9); break;
            case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_F2:
                if (!now || event.isAutoRepeat) event.accepted = now !== undefined;
                else if (root.canRename) root.startEdit(now.key);
                else if (event.key !== Qt.Key_F2) root.activated(now.key);
                break;
            case Qt.Key_Delete: case Qt.Key_Backspace:
                if (root.canDelete && root.selection.length) root.deleteRows(root.selection); else event.accepted = false;
                break;
            case Qt.Key_Escape:
                if (root.dragging) { mouse.mode = "cancelled"; root.endMove(false); }
                else if (store.swipedKey !== "") root.closeSwipe();
                else event.accepted = false;
                break;
            default:
                if (ctrl && event.key === Qt.Key_A) root.selectAll();
                else if (ctrl && event.key === Qt.Key_Z) { if (shift) root.redo(); else root.undo(); }
                else if (ctrl && event.key === Qt.Key_R && root.refreshable) root.startRefresh();
                else if (!ctrl && !alt && event.text.length === 1 && event.text >= " " && (event.text !== " " || typing.running)) root.typeSelect(event.text);
                else event.accepted = false;
            }
        }
    }
    function startRefresh(): void { if (!refreshing) { refreshing = true; refresh(); } }
    onRefreshingChanged: if (!refreshing) puller.pull = 0

    Item {
        id: puller
        property real pull: 0
        readonly property real shown: root.refreshing ? 40 : pull
        property real offset: shown
        width: parent.width; height: offset
        clip: true
        visible: offset > 0.5
        Behavior on offset { enabled: root.refreshing || puller.pull === 0; SSpring { response: 0.35 } }
        Timer { id: pullEnd; interval: 160; onTriggered: puller.pull = 0 }
        SSpinner { anchors.horizontalCenter: parent.horizontalCenter; y: puller.height / 2 - size / 2; visible: root.refreshing; size: 18 }
        SIcon { // Before the release the arrow shows how far there is to go
            anchors.horizontalCenter: parent.horizontalCenter; y: puller.height / 2 - size / 2
            visible: !root.refreshing; name: "arrow_downward"; size: 18; color: Theme.label2
            opacity: Math.min(1, puller.offset / 44); rotation: Math.min(1, puller.offset / 44) * 180
        }
    }
    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: root.st.frame ? 1 : 0
        anchors.topMargin: puller.offset + (root.st.frame ? 1 : 0)
        clip: true
        contentWidth: width
        contentHeight: store.total + (more.visible ? more.height : 0)
        acceptedButtons: Qt.NoButton // The mouse selects and drags, only a finger or a wheel scrolls
        boundsBehavior: Flickable.DragOverBounds
        onWidthChanged: if (root.st.card) root.relayout(false)
        onContentYChanged: {
            if (contentY < 0 && root.refreshable && dragging) { if (contentY < -56) root.startRefresh(); }
            root.askMore();
        }
        onHeightChanged: root.askMore()

        MouseArea {
            id: mouse
            property string hoverKey: ""
            readonly property var under: hoverKey === "" ? null : root.entryOf(hoverKey)?.row ?? null
            cursorShape: !under || (root.selectionMode === "none" && !root.canRename) ? Qt.ArrowCursor : under.disabled ? Qt.ForbiddenCursor : Qt.PointingHandCursor
            property string pressedKey: ""
            property string mode: "" // press, move, range, swipe, cancelled
            property string startKey: ""
            property point from
            property bool late: false // A press on a selected row selects only it after the release, so the group can be dragged
            property real edge: 0
            property real lastX: 0
            property real lastT: 0
            property real speedX: 0
            y: flick.contentY
            width: flick.width; height: flick.height
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            function keyAt(px: real, py: real): string {
                if (root.stickyHeaders) for (const h of store.heads) { // A stuck header covers the rows
                    if (h.h > 0 && h.y < flick.contentY && h.end > flick.contentY && py < Math.min(h.h, h.end - flick.contentY)) return "";
                }
                const cy = py + flick.contentY, e = cells.entryAt(cells.firstBelow(cy));
                return e !== undefined && cy >= e.y && px >= (e.x ?? 0) && px < (e.x ?? 0) + (e.w ?? flick.width) ? e.key : "";
            }
            function track(): void { // After a scroll the pointer is over another place
                const cy = mouseY + flick.contentY;
                if (mode === "move") root.moveTo(cy);
                else if (mode === "range") {
                    const e = cells.entryAt(Math.max(0, Math.min(cells.count - 1, cells.firstBelow(cy))));
                    if (e && e.key !== root.currentKey) root.pickRange(root.entryOf(startKey) ? startKey : e.key, e.key);
                }
            }
            onExited: hoverKey = ""
            onPressed: event => {
                preventStealing = event.source === Qt.MouseEventNotSynthesized;
                const key = keyAt(event.x, event.y);
                root.takeFocus();
                keys.forceActiveFocus(Qt.MouseFocusReason);
                root.byKeyboard = false;
                late = false; mode = "press"; startKey = key; from = Qt.point(event.x, event.y);
                if (store.swipedKey !== "" && swipe.value !== 0 && key !== store.swipedKey) { mode = "cancelled"; return root.closeSwipe(); }
                const e = root.entryOf(key);
                if (!e) { if (root.selectionMode !== "none" && event.button === Qt.LeftButton) kept.take([]); return; }
                if (e.row.disabled) { mode = "cancelled"; return; }
                if (event.button === Qt.RightButton) {
                    mode = "cancelled";
                    if (!store.selectedMap[key]) root.pick(key);
                    const p = mapToItem(root, event.x, event.y);
                    return root.contextRequested(key, p.x, p.y);
                }
                pressedKey = key;
                if (event.modifiers & (Qt.ControlModifier | Qt.MetaModifier)) root.togglePick(key);
                else if (event.modifiers & Qt.ShiftModifier && root.entryOf(store.anchorKey)) root.pickRange(store.anchorKey, key);
                else if (store.selectedMap[key]) late = true;
                else root.pick(key);
            }
            onPositionChanged: event => {
                if (!pressed) { hoverKey = keyAt(event.x, event.y); return; }
                const dx = event.x - from.x, dy = event.y - from.y;
                if (mode === "press" && Math.max(Math.abs(dx), Math.abs(dy)) > 5) {
                    pressedKey = "";
                    if (startKey !== "" && Math.abs(dx) > Math.abs(dy) * 1.2 && root.beginSwipe(startKey)) { mode = "swipe"; from.x = event.x - swipe.raw; lastX = event.x; lastT = Date.now(); speedX = 0; }
                    else if (!preventStealing) mode = "cancelled"; // A finger scrolls
                    else if (startKey !== "" && root.canDrag(startKey)) { mode = "move"; root.startMove(startKey, from.y + flick.contentY); }
                    else if (root.selectionMode === "multiple") { mode = "range"; if (startKey !== "") store.anchorKey = startKey; }
                    else mode = "cancelled";
                    late = false;
                }
                edge = event.y < 24 ? event.y - 24 : event.y > height - 24 ? event.y - height + 24 : 0;
                if (mode === "swipe") {
                    const t = Date.now(), dt = Math.max(1, t - lastT) / 1000;
                    speedX = dt > 0.1 ? 0 : speedX * 0.4 + 0.6 * (event.x - lastX) / dt;
                    lastX = event.x; lastT = t;
                    root.swipeTo(event.x - from.x);
                } else track();
            }
            function finish(save: bool): void {
                const was = mode;
                mode = ""; pressedKey = ""; edge = 0;
                if (was === "move") root.endMove(save);
                else if (was === "swipe") { if (save) root.endSwipe(Date.now() - lastT > 100 ? 0 : speedX); else root.closeSwipe(); }
                else if (was === "press" && save) {
                    if (store.swipedKey !== "") root.closeSwipe();
                    if (late) root.pick(startKey);
                }
            }
            onReleased: finish(true)
            onCanceled: finish(false)
            onDoubleClicked: event => {
                const key = keyAt(event.x, event.y);
                if (key === "" || event.button !== Qt.LeftButton || event.modifiers || root.entryOf(key).row.disabled) return;
                if (root.canRename) root.startEdit(key); else root.activated(key);
            }
            onWheel: event => {
                const dx = event.pixelDelta.x || event.angleDelta.x / 2, dy = event.pixelDelta.y || event.angleDelta.y / 2;
                if (Math.abs(dx) > Math.abs(dy)) {
                    const key = wheelEnd.running ? store.swipedKey : keyAt(event.x, event.y);
                    if (key !== "" && root.beginSwipe(key)) { root.swipeTo(swipe.raw + dx); wheelEnd.restart(); return; }
                } else if (root.refreshable && !root.refreshing && flick.contentY <= 0 && (dy > 0 || puller.pull > 0)) {
                    // Resists: the farther, the harder
                    puller.pull = Math.max(0, puller.pull + dy * 0.45 / (1 + puller.pull / 40));
                    if (puller.pull > 44) { root.startRefresh(); puller.pull = 0; } else pullEnd.restart();
                    return;
                } else if (dy !== 0) root.closeSwipe();
                event.accepted = false;
            }
        }
        // Cards of insetGrouped lie under the rows
        Repeater {
            model: root.st.card ? store.heads.length : 0
            Rectangle {
                required property int index
                readonly property var head: store.heads[index] ?? null
                visible: height > 0.5
                x: root.st.margin
                y: head?.from ?? 0
                width: flick.width - x * 2
                height: Math.max(0, (head?.until ?? 0) - (head?.from ?? 0))
                radius: Theme.radius.card
                color: Theme.groupedBg
                border.width: 1; border.color: Theme.separator
                Behavior on y { enabled: !sectionRepeater.still; SSpring { response: 0.35 } }
                Behavior on height { enabled: !sectionRepeater.still; SSpring { response: 0.35 } }
            }
        }
        SFlowSelection {
            id: drop_
            corner: root.st.selectionRadius
            color: root.focused ? Theme.accent : Theme.fillPressed
        }
        Repeater { // Stripes go on below the last row
            model: root.alternatingRowBackgrounds && flick.height > store.total && !empty.active ? Math.ceil((flick.height - store.total) / root.heightOf({}) / 2) + 1 : 0
            Rectangle {
                required property int index
                readonly property real h: root.heightOf({})
                y: store.total + h * (index * 2 + (cells.count % 2 ? 0 : 1))
                width: flick.width; height: h
                color: Theme.alternateRow
            }
        }
        SListCells {
            id: cells
            width: flick.width
            viewTop: flick.contentY
            viewSpan: flick.height
            floorOf: entry => { const h = store.heads[Math.min(entry.section, store.heads.length - 1)]; return h ? h.from : 0; }
            delegate: Component { SListRow { required property var cell; anchors.fill: parent; list: root; entry: cell.entry; leaving: cell.leaving; place: cell.y } }
        }
        Repeater {
            id: sectionRepeater
            property bool still: true
            model: store.heads.length
            Item {
                id: sec
                required property int index
                readonly property var head: store.heads[index] ?? null
                readonly property var section: head?.section ?? ({})
                readonly property bool big: (section.headerProminence ?? root.headerProminence) === "increased"
                property real base: head?.y ?? 0
                property real end: head?.end ?? 0
                readonly property bool stuck: root.stickyHeaders && base < flick.contentY && end > flick.contentY
                readonly property bool inView: end > flick.contentY - 40 && base < flick.contentY + flick.height + 40
                z: 2
                width: flick.width
                Behavior on base { enabled: !sectionRepeater.still; SSpring { response: 0.35 } }
                Behavior on end { enabled: !sectionRepeater.still; SSpring { response: 0.35 } }
                Item {
                    visible: sec.section.header !== undefined && sec.inView && (sec.head?.h ?? 0) > 0
                    width: parent.width; height: sec.head?.h ?? 0
                    y: sec.stuck ? Math.min(flick.contentY, sec.end - height) : sec.base
                    Rectangle {
                        anchors.fill: parent
                        visible: root.stickyHeaders
                        color: root.listStyle === "plain" || root.listStyle === "bordered" ? Theme.windowBg : Theme.contentBg
                        opacity: sec.stuck ? 1 : root.listStyle === "plain" || root.listStyle === "bordered" ? 0.7 : 0
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.separator; opacity: sec.stuck ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.duration(120) } } }
                    }
                    SControl {
                        id: headButton
                        readonly property bool can: sec.section.collapsible === true
                        readonly property bool open: sec.head?.open ?? true
                        anchors.fill: parent
                        focusable: can
                        acceptedButtons: can ? Qt.LeftButton : Qt.NoButton
                        role: can ? Accessible.Button : Accessible.Heading
                        label: sec.section.header ?? ""
                        Accessible.expandable: can
                        Accessible.expanded: can && open
                        onClicked: if (can) root.toggleSection(sec.section.id)
                        plate: can ? headBed : null
                        Rectangle { id: headBed; anchors.fill: parent; anchors.margins: 3; radius: Theme.radius.small; color: headButton.down && headButton.can ? Theme.fill2 : "transparent" }
                        SText {
                            id: headText
                            x: (root.st.margin ?? 0) + root.insetLeft - (root.listStyle === "sidebar" ? 2 : 0)
                            width: Math.min(implicitWidth, parent.width - x - 60)
                            anchors.verticalCenter: parent.verticalCenter
                            text: sec.section.header ?? ""
                            elide: Text.ElideRight
                            style: sec.big ? "title3" : "subheadline"
                            emphasized: true
                            level: sec.big ? "primary" : "secondary"
                        }
                        SText { anchors { verticalCenter: parent.verticalCenter; right: parent.right; rightMargin: (root.st.margin ?? 0) + root.insetRight + (headButton.can ? 20 : 0) } text: sec.section.headerValue ?? ""; style: "subheadline"; level: "secondary" }
                        SIcon {
                            visible: headButton.can
                            anchors { verticalCenter: parent.verticalCenter; right: parent.right; rightMargin: (root.st.margin ?? 0) + root.insetRight - 4 }
                            name: "chevron_right"; size: 16 * Theme.textScale; weight: 600; color: Theme.label2
                            // In a sidebar the arrow shows only under the pointer, or when the section is closed
                            opacity: root.listStyle !== "sidebar" || headButton.hovered || headButton.focusVisible || !headButton.open ? 1 : 0
                            rotation: headButton.open ? 90 : 0
                            Behavior on rotation { SSpring { response: 0.35; dampingFraction: 0.7 } }
                            Behavior on opacity { NumberAnimation { duration: Theme.duration(120) } }
                        }
                        Rectangle { anchors.fill: parent; anchors.margins: 4; radius: Theme.radius.small; color: "transparent"; SFocusRing { shown: headButton.focusVisible; gap: -3 } }
                    }
                }
                SText {
                    visible: text !== "" && (sec.head?.open ?? false) && sec.inView
                    x: (root.st.margin ?? 0) + root.insetLeft
                    y: sec.end - height
                    width: flick.width - x * 2
                    topPadding: 6; bottomPadding: 6
                    text: sec.section.footer ?? ""
                    style: "subheadline"; level: "secondary"
                    wrapMode: Text.WordWrap
                    onImplicitHeightChanged: tell()
                    Component.onCompleted: tell()
                    function tell(): void {
                        if (text === "" || store.footers[sec.index] === implicitHeight) return;
                        store.footers[sec.index] = implicitHeight;
                        Qt.callLater(root.relayout, false);
                    }
                }
            }
        }
        Item { // The moved row
            id: carried
            property var entry: null
            property int amount: 1
            visible: entry !== null
            z: 5
            x: entry?.x ?? 0; y: drop.value
            width: entry?.w ?? flick.width; height: entry?.h ?? 0
            scale: store.drag && !Theme.reduceMotion ? 1 + 6 / Math.max(100, width) : 1
            Behavior on scale { SSpring { response: 0.3; dampingFraction: 0.7; epsilon: 0.001 } }
            Rectangle { anchors.fill: parent; anchors.margins: 1; anchors.topMargin: 4; anchors.bottomMargin: -4; radius: 8; color: Theme.shadow; opacity: store.drag ? 0.5 : 0; Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } } }
            Rectangle { visible: carried.amount > 1; x: 5; y: 4; width: parent.width - 10; height: parent.height; radius: root.st.selectionRadius; color: Theme.raisedBg; border.width: 1; border.color: Theme.separator }
            Loader { active: carried.entry !== null; anchors.fill: parent; sourceComponent: SListRow { list: root; entry: carried.entry; lifted: true } }
            Rectangle {
                visible: carried.amount > 1
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                width: Math.max(height, many.implicitWidth + 10); height: many.implicitHeight + 3; radius: height / 2
                color: Theme.destructive
                SText { id: many; anchors.centerIn: parent; text: carried.amount; style: "subheadline"; emphasized: true; color: Theme.onColor(Theme.destructive) }
            }
        }
        Rectangle { // Where a thing from outside will go
            visible: dropArea.containsDrag
            z: 6
            x: (root.st.margin ?? 0) + root.insetLeft; y: dropArea.lineY - 1
            width: flick.width - x - root.insetRight - (root.st.margin ?? 0); height: 2
            color: Theme.accent
            Rectangle { x: -6; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: Theme.contentBg; border.width: 2; border.color: Theme.accent }
        }
        Item {
            id: more
            visible: root.hasMore || root.loadingMore
            y: store.total
            width: flick.width; height: 40
            Row {
                anchors.centerIn: parent
                spacing: 7
                SSpinner { size: 16; anchors.verticalCenter: parent.verticalCenter }
                SText { text: Theme.tr("Завантаження…"); level: "secondary"; style: "callout"; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
    function askMore(): void {
        if (hasMore && !loadingMore && store.ready && flick.height > 0 && flick.contentY + flick.height > store.total - 120) { loadingMore = true; Qt.callLater(root.loadMore); }
    }
    DropArea {
        id: dropArea
        property real lineY: 0
        property int section: 0
        property int index: 0
        anchors.fill: flick
        enabled: root.acceptsDrops && root.enabled
        function find(y: real): void {
            const cy = y + flick.contentY;
            let s = 0;
            for (let i = 1; i < store.heads.length; i++) if (store.heads[i].y + store.heads[i].h / 2 < cy) s = i;
            const h = store.heads[s];
            if (!h) return;
            let at = 0, line = h.from;
            for (let i = h.i; i < h.i + h.n; i++) {
                const e = cells.entryAt(i);
                if (e.y + e.h / 2 >= cy) break;
                if (e.depth === 0) at++;
                line = e.y + e.h;
            }
            section = s; index = at; lineY = line;
        }
        onEntered: drag => find(drag.y)
        onPositionChanged: drag => find(drag.y)
        onDropped: drop => {
            find(drop.y);
            root.dropped(String(root.sections[section]?.id ?? ""), index, drop);
            drop.accept();
        }
    }
    function insertRow(sectionId: string, index: int, row: var): void {
        edit(sections.map(s => { if (String(s.id ?? "") !== sectionId) return s; const r = s.rows.slice(); r.splice(index, 0, row); return Object.assign({}, s, { rows: r }); }));
    }
    Loader { // Empty and first loading
        id: empty
        anchors.fill: flick
        active: root.loading || (root.count === 0 && root.placeholder !== null && !root.sections.some(s => s.header && s.rows.length))
        sourceComponent: root.loading ? busy : root.placeholder
        Component { id: busy; Item { SSpinner { anchors.centerIn: parent; size: 28 } } }
    }
    Column { // .listSectionIndexVisibility(.visible)
        id: letters
        visible: root.sectionIndexVisible
        anchors { right: parent.right; rightMargin: 3; verticalCenter: parent.verticalCenter }
        z: 3
        readonly property var labels: root.sectionIndexVisible ? store.heads.map(h => String(h.section.indexLabel ?? (h.section.header ?? "").charAt(0))) : []
        Repeater { model: letters.labels; SText { required property string modelData; width: 16; horizontalAlignment: Text.AlignHCenter; text: modelData; style: "caption"; emphasized: true; color: Theme.accent } }
    }
    MouseArea {
        anchors.fill: letters
        cursorShape: Qt.PointingHandCursor
        visible: letters.visible
        z: 4
        preventStealing: true
        function to(y: real): void { const n = store.heads.length, h = store.heads[Math.max(0, Math.min(n - 1, Math.floor(y / height * n)))]; if (h) root.scrollToY(h.y); }
        onPressed: event => to(event.y)
        onPositionChanged: event => to(event.y)
    }
    SListScroller {
        visible: root.showsScroller && total > size + 1 && !root.sectionIndexVisible
        flick: flick
        z: 4
        anchors { right: flick.right; top: flick.top; bottom: flick.bottom }
    }
    Rectangle {
        anchors.fill: parent
        radius: root.st.frame ? Theme.radius.small : Theme.radius.control
        color: "transparent"
        border.width: root.st.frame ? 1 : 0
        border.color: Theme.controlBorder
        SFocusRing { shown: root.focused && root.byKeyboard && !root.selection.length && !root.entryOf(root.currentKey) }
    }
    SForbiddenArea {}
}
