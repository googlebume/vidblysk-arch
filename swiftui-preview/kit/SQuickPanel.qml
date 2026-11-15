import QtQuick
import "SMenuMotion.js" as Motion

/**
 * The control center: tiles on a grid, sliders and the player on one sheet of glass. Sample data, no system calls.
 *
 *   SQuickPanel {
 *       tiles: [{ type: "wifi", name: "Wi-Fi", icon: "wifi", on: true, status: "Дім", details: [{ text: "Дім", icon: "wifi", note: "5 ГГц" }] }, …]
 *       layout: [{ type: "wifi", size: 2 }, …]        // Order and size: 1 or 2 cells. Tiles that are not here wait below in the edit mode
 *       backdrop: scene;  tracks: […];  onSwitched: (type, on) => …
 *   }
 * A tile with command: true is not switched, it opens its details, and those are commands. `intent` of a tile or a detail colors its press.
 * Editing: drag to reorder, below the line to remove, back up to add; the right edge changes the size. The keyboard does the same.
 */
Item {
    id: root
    property var tiles: []
    property var layout: []
    property int columns: 4
    property bool editing: false
    property string openType: "" // Its details are shown
    property real brightness: 0.7
    property real volume: 0.45
    property var tracks: []
    property string title: Theme.tr("Пульт")
    property Item backdrop: null
    readonly property alias canvas: canvas
    readonly property alias player: player
    signal switched(string type, bool on)
    signal picked(string type, string choice)
    signal rearranged(var layout)

    // State of the tiles
    property var states: ({})
    property var choices: ({})
    function infoOf(type: string): var { return tiles.find(t => t.type === type) ?? {}; }
    function isOn(type: string): bool { return states[type] ?? infoOf(type).on ?? false; }
    function choiceOf(type: string): string { return choices[type] ?? (infoOf(type).details?.length ? infoOf(type).status ?? "" : ""); }
    function setOn(type: string, value: bool): void { states = Object.assign({}, states, { [type]: value }); switched(type, value); }
    function pick(type: string, choice: string): void { choices = Object.assign({}, choices, { [type]: choice }); if (!isOn(type)) setOn(type, true); picked(type, choice); }
    function command(type: string, text: string): void { openType = ""; picked(type, text); }
    function toggleDetails(type: string): void { openType = openType === type ? "" : type; }
    function tileOf(type: string): Item { for (let i = 0; i < all.count; i++) if (all.itemAt(i)?.type === type) return all.itemAt(i); return null; }
    function focusNext(type: string, by: int): void { const list = arranged, i = list.findIndex(t => t.type === type) + by; if (list[i]) tileOf(list[i].type)?.forceActiveFocus(Qt.TabFocusReason); }

    // Movement of the tiles, all on one clock. Those that stay in their line slide. One that goes to another line, or past another tile,
    // melts and wells up at the new place. Whatever is still in the way is cut at the edge that comes, so two tiles never overlap
    readonly property alias flowing: clock.running
    function each(f: var): void { for (let i = 0; i < all.count; i++) { const t = all.itemAt(i); if (t?.type) f(t); } }
    function wake(): void { clock.running = true; }
    onPlanChanged: replan()
    function replan(): void {
        const list = [], still = laying.running || !Theme.liquid || Theme.reduceMotion;
        each(t => { const p = plan.tiles[t.type]; if (!p) return; if (!t.placed || still || !p.used && !editing) t.snap(p); else list.push(t); });
        if (list.length === 0) return;
        const crossed = (a, b) => Math.sign(Math.round(a)) !== Math.sign(Math.round(b)), away = list.filter(t => {
            const h = t.home, p = plan.tiles[t.type], dx = Math.abs(p.x - h.x) > 1, dy = Math.abs(p.y - h.y) > 1;
            if (t.loose || t.gripped || !dx && !dy) return false;
            return dx && dy || list.some(o => { if (o === t || o.loose) return false; const q = plan.tiles[o.type]; return dy ? crossed(h.y - o.home.y, p.y - q.y) : Math.abs(o.home.y - h.y) < 1 && Math.abs(q.y - p.y) < 1 && crossed(h.x - o.home.x, p.x - q.x); });
        });
        for (const t of list) { t.leaving = away.includes(t); if (!t.leaving) t.home = plan.tiles[t.type]; }
        wake();
    }
    function launch(t: Item): void { t.free = [t.x, t.y, t.width, t.height]; t.aim = t.free.slice(); t.drop = [100, 0]; replan(); }
    function resolve(): void {
        let low = 0;
        each(t => { if (t.placed && t.used && !t.loose && !t.leaving && t.drop[0] > 99) low = Math.max(low, t.free[1] + t.free[3]); });
        canvas.held = low;
        const list = [], set = [], gap = 3, rank = t => t.gripped ? 4 : t.opened ? 3 : t.tall ? 2 : t.leaving || t.drop[0] < 99 ? 0 : 1;
        each(t => { if (t.loose) { t.squeeze = 1; t.show(t.free); } else if (t.visible && t.placed) list.push(t); });
        list.sort((a, b) => rank(b) - rank(a) || a.index - b.index);
        for (const t of list) {
            const f = t.free, m = Motion.clamp(t.drop[0] / 100, 0, 1);
            let r = [f[0] + f[2] * (1 - m) / 2, f[1] + f[3] * (1 - m) / 2, f[0] + f[2] * (1 + m) / 2, f[1] + f[3] * (1 + m) / 2]; // left, top, right, bottom
            r[3] = Math.max(r[1], Math.min(r[3], canvas.height));
            for (const o of set) {
                if (r[2] <= o[0] + 0.5 || r[0] >= o[2] - 0.5 || r[3] <= o[1] + 0.5 || r[1] >= o[3] - 0.5) continue;
                const size = c => Math.max(0, c[2] - c[0]) * Math.max(0, c[3] - c[1]); // Cut where the most is left
                r = [[Math.max(r[0], o[2] + gap), r[1], r[2], r[3]], [r[0], r[1], Math.min(r[2], o[0] - gap), r[3]], [r[0], Math.max(r[1], o[3] + gap), r[2], r[3]], [r[0], r[1], r[2], Math.min(r[3], o[1] - gap)]].reduce((best, c) => size(c) > size(best) ? c : best, [r[0], r[1], r[0], r[1]]);
            }
            const w = Math.max(0, r[2] - r[0]), h = Math.max(0, r[3] - r[1]);
            t.squeeze = Motion.clamp(Math.min(w / Math.max(1, f[2]), h / Math.max(1, f[3])), 0, 1);
            t.show([r[0], r[1], w, h]);
            if (w > 0 && h > 0) set.push(r);
        }
        thinNecks();
    }
    function thinNecks(): void { // SLiquid remembers where the neighbour was at the press. Here both go on: the neck follows and thins with the distance
        let top = root; while (top.parent) top = top.parent;
        for (const bridge of top.children) {
            if (!(bridge instanceof SLiquidBridge) || !bridge.bodies.length) continue;
            let mine = false, left = 0;
            each(t => { for (const body of bridge.bodies) if (body.item === t.plate) {
                mine = true;
                const own = bridge.box, r = t.mapToItem(top, 0, 0, t.width, t.height), px = bridge.x + own.x, py = bridge.y + own.y;
                const far = Math.hypot(Math.max(0, Math.abs(r.x + r.width / 2 - px) - r.width / 2 - own.z), Math.max(0, Math.abs(r.y + r.height / 2 - py) - r.height / 2 - own.w));
                const hold = (1 - Motion.smooth(8.5, 16, far)) * Motion.smooth(0.5, 1, t.squeeze), high = 0.45 * Math.min(own.w * 2, r.height);
                body.rect = r; body.gap = (hold * (2.6 * 8 + high) - high) / 2.6; // `gap` gives the thickness there
                left = Math.max(left, hold);
            } });
            if (mine && left < 0.02) bridge.close();
        }
    }
    FrameAnimation {
        id: clock
        running: false
        onTriggered: {
            const time = Math.min(frameTime, 0.05) / Theme.slow;
            let moving = false;
            root.each(t => { moving = t.step(time) || moving; });
            root.resolve();
            running = moving;
        }
    }

    // Where every tile goes
    readonly property real spacing: 8
    readonly property real padding: 12
    readonly property real cellWidth: (canvas.width - spacing * (columns - 1)) / columns
    readonly property real cellHeight: 56
    readonly property real rowHeight: Math.round(32 * Math.max(1, Theme.textScale * 0.85))
    readonly property real nameHeight: 18
    readonly property real headerHeight: 42
    property var draft: null // The list as it would be if the held tile was dropped now
    property string held: ""
    property int heldSize: 1
    property bool dragging: false
    readonly property var saved: layout.filter((t, i) => infoOf(t.type).type && layout.findIndex(o => o.type === t.type) === i)
    readonly property var arranged: draft ?? saved
    readonly property alias laying: laying.running // A new size is taken at once, only a new order flies
    Timer { id: laying; interval: 120; running: true }
    onWidthChanged: laying.restart()
    readonly property var plan: arrange(arranged, editing ? "" : openType)
    onEditingChanged: { openType = ""; if (!editing) cancel(); }

    function detailHeight(type: string): real { return (infoOf(type).details?.length ?? 0) * rowHeight + 8; }
    function arrange(list: var, open: string): var {
        const out = {}, stepX = cellWidth + spacing;
        let order = list, after = null; // The first one of the next line: it keeps a line of its own, so the lines below only go down
        if (open !== "") { // An open tile takes a whole line above the ones it shared the line with
            let column = 0, start = 0, at = -1;
            list.forEach((t, i) => { if (column + t.size > columns) { column = 0; start = i; if (at >= 0 && !after) after = t; } if (t.type === open) at = start; column += t.size; });
            if (at >= 0) { const rest = list.filter(t => t.type !== open); order = rest.slice(0, at).concat(list.find(t => t.type === open), rest.slice(at)); }
        }
        let column = 0, y = 0, line = 0;
        const next = () => { y += line + spacing; column = 0; line = 0; };
        for (const t of order) {
            const isOpen = t.type === open, size = isOpen ? columns : t.size;
            if (column + size > columns || t === after && column > 0) next();
            const h = cellHeight + (isOpen ? detailHeight(open) : 0);
            out[t.type] = { used: true, index: list.indexOf(t), size: isOpen ? columns : t.size, x: column * stepX, y, w: stepX * size - spacing, h };
            column += size; line = Math.max(line, h);
        }
        const usedHeight = y + Math.max(line, cellHeight), top = usedHeight + headerHeight, spare = tiles.filter(t => !out[t.type]);
        spare.forEach((t, i) => out[t.type] = { used: false, index: i, size: 1, x: i % columns * stepX, y: top + Math.floor(i / columns) * (cellHeight + spacing + nameHeight), w: cellWidth, h: cellHeight });
        return { tiles: out, usedHeight, height: top + Math.max(1, Math.ceil(spare.length / columns)) * (cellHeight + spacing + nameHeight) - spacing };
    }
    function save(list: var): void { if (JSON.stringify(list) !== JSON.stringify(saved)) { layout = list; rearranged(list); } }
    function sized(type: string, size: int): var { return arranged.map(t => t.type === type ? { type, size: Math.max(1, Math.min(2, columns, size)) } : t); }
    function edit(type: string): void { const p = plan.tiles[type]; save(p.used ? sized(type, 3 - p.size) : arranged.concat({ type, size: 1 })); }
    function remove(type: string): void { save(arranged.filter(t => t.type !== type)); }
    function moveBy(type: string, by: int): void {
        const p = plan.tiles[type], list = arranged.slice(), to = p.index + by;
        if (!p.used || to < 0 || to >= list.length) return;
        list.splice(to, 0, list.splice(p.index, 1)[0]);
        save(list);
    }
    function hold(type: string, drag: bool): void { heldSize = plan.tiles[type].size; draft = saved.slice(); held = type; dragging = drag; }
    function resizeDraft(type: string, size: int): void { if (draft?.find(t => t.type === type)?.size !== size) draft = sized(type, size); }
    function dragTo(x: real, y: real): void { // Its place is the one nearest to it
        const rest = draft.filter(t => t.type !== held), now = draft.findIndex(t => t.type === held);
        if (y > plan.usedHeight + headerHeight / 2) { if (now >= 0) draft = rest; return; }
        let best = null;
        for (let i = 0; i <= rest.length; i++) {
            const list = [...rest.slice(0, i), { type: held, size: heldSize }, ...rest.slice(i)], p = arrange(list, "").tiles[held];
            const far = Math.hypot(p.x + p.w / 2 - x, p.y + cellHeight / 2 - y) - (i === now ? 12 : 0); // No flicker halfway
            if (!best || far < best.far) best = { i, list, far };
        }
        if (best.i !== now) draft = best.list;
    }
    function drop(): void { const list = draft; held = ""; dragging = false; if (list) save(list); draft = null; }
    function cancel(): void { held = ""; dragging = false; draft = null; }

    implicitWidth: 380
    implicitHeight: column.height + padding * 2
    Accessible.role: Accessible.Pane
    Accessible.name: title

    readonly property alias sheet: sheet
    /** A card inside the panel goes along with its button, the panel goes along with the card */
    function passOn(card: Item, bulges: var): void {
        if (!sheet.pulled && !bulges.some(b => b)) return; // Also while the panel is being made
        const p = card.mapToItem(sheet, 0, 0), gap = padding;
        bulges.forEach((b, i) => sheet.pull(i, b ? Qt.rect(b.box.x + p.x - gap, b.box.y + p.y - gap, b.box.width + gap * 2, b.box.height + gap * 2) : Qt.rect(0, 0, 0, 0), b ? b.radius + gap : 0));
    }
    SGlass { id: sheet; anchors.fill: parent; radius: 30; backdrop: root.backdrop; SGlassRim { radius: 30; strength: Theme.dark ? 0.2 : 0.4 } }
    Column {
        id: column
        x: root.padding; y: root.padding; width: root.width - root.padding * 2
        spacing: 10
        Item {
            width: parent.width; height: Math.max(30, heading.implicitHeight)
            SText { id: heading; x: 6; anchors.verticalCenter: parent.verticalCenter; text: root.editing ? Theme.tr("Зміна плиток") : root.title; style: "title3"; emphasized: true }
            SControl {
                id: pencil
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 30; height: 30
                hull: sheet; preventStealing: true
                label: root.editing ? Theme.tr("Готово") : Theme.tr("Змінити плитки")
                onClicked: root.editing = !root.editing
                plate: Rectangle { parent: pencil; anchors.fill: parent; radius: height / 2; color: root.editing ? Theme.accent : pencil.down ? Theme.fillPressed : pencil.hovered ? Theme.fillHover : Theme.fill; Behavior on color { SFade {} } SGlassRim { strength: 0.35 } SFocusRing { shown: pencil.focusVisible } }
                SIcon { anchors.centerIn: parent; name: root.editing ? "check" : "edit"; size: 17; color: root.editing ? Theme.accentInk : Theme.label }
            }
        }
        Item {
            id: canvas
            // Not drawn. It makes the grid a surface for SLiquid: a pulled tile keeps its gap to the edge of the panel and still melts
            // with its neighbours, which the tiles of one hull do not
            readonly property color color: Theme.raisedBg
            width: parent.width
            property real settled: root.editing ? root.plan.height : root.plan.usedHeight
            property real held: 0 // The lowest edge of the tiles on their way: the panel does not close faster than they go
            height: Math.max(settled, root.flowing ? held : 0)
            Behavior on settled { enabled: !root.laying; SSpring { response: root.openType !== "" ? 0.36 : 0.46; dampingFraction: 0.95 } }
            Column { // Between the tiles in use and the others
                visible: opacity > 0
                opacity: root.editing ? 1 : 0
                y: root.plan.usedHeight + 10; width: parent.width; spacing: 6
                Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }
                Rectangle { width: parent.width; height: 1; color: Theme.separator }
                SText { width: parent.width; elide: Text.ElideRight; style: "subheadline"; level: "secondary"
                    text: !root.dragging ? Theme.tr("Перетягніть плитку, щоб додати, пересунути чи прибрати") : root.plan.tiles[root.held]?.used ? Theme.tr("Під лінію, щоб прибрати") : Theme.tr("Над лінію, щоб додати") }
            }
            Rectangle { // Where the held tile will land
                readonly property var spot: root.dragging ? root.plan.tiles[root.held] ?? null : null
                visible: spot !== null
                x: spot?.x ?? 0; y: spot?.y ?? 0; width: spot?.w ?? 0; height: root.cellHeight; radius: height / 2
                color: Theme.fill2; border.width: 1; border.color: Theme.separator
            }
            Repeater { // One object for each tile for good: it flies, it is not made anew
                id: all
                model: root.tiles.length
                SQuickToggle { required property int index; panel: root; info: root.tiles[index] ?? {}; type: info.type ?? "" }
            }
        }
        SHull {
            id: levels
            width: parent.width; height: sliders.height + 12; radius: 24
            property bool liquidApart: true
            color: Theme.fill
            borderWidth: Theme.increaseContrast ? 1 : 0; borderColor: Theme.controlBorder
            rim: Theme.dark ? 0.3 : 0.5
            onBulgesChanged: root.passOn(levels, bulges)
            Column {
                id: sliders
                x: 8; y: 6; width: parent.width - 20
                SQuickSlider { bed: levels; backdrop: root.backdrop; width: parent.width; text: Theme.tr("Яскравість"); icons: ["brightness_low", "brightness_medium", "brightness_high"]; value: root.brightness; onEdited: v => root.brightness = v }
                SQuickSlider { bed: levels; backdrop: root.backdrop; width: parent.width; text: Theme.tr("Гучність"); value: root.volume; onEdited: v => root.volume = v }
            }
        }
        SQuickMedia { id: player; visible: root.tracks.length > 0; width: parent.width; tracks: root.tracks; onBulgesChanged: root.passOn(player, bulges) }
    }
}
