import QtQuick
import "SMenuMotion.js" as Motion

/** One level of an SMenu: glass, cells, scrolling. Only SMenu makes it. All geometry is in the window. */
Item {
    id: root
    property var menu
    property int level
    property Item above: null
    property size bounds
    readonly property bool live: menu.hot.length > level
    readonly property int hot: live ? menu.hot[level] : -1

    // What was shown stays while it fades
    readonly property var feed: !live ? null : level === 0 ? menu.items : above?.cells[menu.hot[level - 1]]?.item.items ?? null
    property var entries: []
    onFeedChanged: if (feed && feed !== entries) entries = feed

    // Sizes
    readonly property real k: Theme.textScale
    readonly property real pad: 5
    readonly property real inset: 9
    readonly property real iconSize: Math.round(16 * k)
    readonly property real lineHeight: Theme.metrics("regular").height - 4
    FontMetrics { id: body; font.family: Theme.fontFamily; font.pixelSize: Theme.textSize("body") }
    FontMetrics { id: tiny; font.family: Theme.fontFamily; font.pixelSize: Theme.textSize("subheadline"); font.weight: 600 }

    readonly property var plan: arrange(entries ?? [], k, body.font.pixelSize + tiny.font.pixelSize) // advanceWidth() does not tell that the font has changed
    readonly property var cells: plan.cells
    readonly property real contentW: plan.w
    readonly property real contentH: plan.h

    function shortcutText(keys: string): string {
        const marks = { Meta: "⌃", Alt: "⌥", Shift: "⇧", Ctrl: "⌘" }, names = { Return: "↩", Enter: "⌅", Backspace: "⌫", Delete: "⌦", Del: "⌦", Escape: "⎋", Esc: "⎋", Tab: "⇥",
            Up: "↑", Down: "↓", Left: "←", Right: "→", Home: "↖", End: "↘", PgUp: "⇞", PgDown: "⇟", Space: "␣" };
        const parts = keys.split(/\+(?=.)/), key = parts.pop();
        return ["Meta", "Alt", "Shift", "Ctrl"].filter(m => parts.includes(m)).map(m => marks[m]).join("") + (names[key] ?? key);
    }
    function flatten(list: var, out: var): var {
        const divide = () => { if (out.length && out[out.length - 1].kind !== "divider") out.push({ kind: "divider", item: {} }); };
        for (const item of list) {
            if (item === "-" || item.divider) divide();
            else if (item.hidden) continue;
            else if (item.section !== undefined) {
                divide();
                if (item.section !== "") out.push({ kind: "header", item: { text: item.section } });
                flatten(item.items ?? [], out);
                divide();
            } else if (item.palette) item.palette.forEach((one, i) => out.push({ kind: "palette", item: one, order: i, count: item.palette.length, labels: item.labels === true }));
            else out.push({ kind: "item", item });
        }
        return out;
    }
    function arrange(list: var, k: real, fonts: real): var {
        let cells = flatten(list, []);
        if (cells.length && cells[cells.length - 1].kind === "divider") cells.pop();
        if (level === 0 && menu.menuOrder === "priority" && placedUp) cells = cells.reverse();
        const lines = cells.filter(c => c.kind === "item");
        const pictured = c => !!(c.item.icon || c.item.image || c.item.color), stated = c => c.item.checked !== undefined;
        const iconW = lines.some(pictured) ? iconSize + 7 : 0;
        // Marks and icons share a column unless a line has both: two half empty ones look like a wrong indent
        const stateW = lines.some(stated) && (iconW === 0 || lines.some(c => pictured(c) && stated(c))) ? Math.round(14 * k) + 5 : 0;
        const textX = inset + stateW + iconW, wide = (t, m) => t ? Math.ceil(m.advanceWidth(String(t))) + 2 : 0;
        let w = Math.max(96, level > 0 ? 0 : menu.minimumWidth - pad * 2 + (menu.mode === "over" ? textX + pad - menu.sourceInset + 6 : 0));
        for (const c of cells) {
            const i = c.item, a = i.alternate ?? {};
            c.submenu = c.kind === "item" && (i.items?.length ?? 0) > 0;
            c.selectable = (c.kind === "item" || c.kind === "palette") && i.enabled !== false && !(i.items && !c.submenu);
            if (c.kind === "palette") { w = Math.max(w, c.count * (c.labels ? Math.max(48 * k, wide(i.text, tiny) + 12) : lineHeight + 8)); continue; }
            const text = Math.max(wide(i.text, body), wide(a.text, body), wide(i.subtitle, tiny), wide(a.subtitle, tiny));
            const keys = Math.max(i.shortcut ? wide(shortcutText(i.shortcut), body) : 0, a.shortcut ? wide(shortcutText(a.shortcut), body) : 0);
            const right = (keys ? keys + 26 : 0) + (i.badge !== undefined ? wide(i.badge, tiny) + 12 + 16 : 0) + (i.items ? iconSize + 14 : 0);
            w = Math.max(w, (c.kind === "header" ? inset : textX) + text + right + inset + 4);
        }
        w = Math.round(Math.min(w, 440 * Math.max(1, k * 0.9), bounds.width > 0 ? bounds.width - 16 - pad * 2 : 9999));
        let y = pad;
        for (const c of cells) {
            c.h = c.kind === "divider" ? 11 : c.kind === "header" ? Math.round(tiny.height) + 8 : c.kind === "palette" ? (c.labels ? Math.round(iconSize + tiny.height + 16) : lineHeight + 8)
                : lineHeight + (c.item.subtitle ? Math.round(tiny.height) : 0);
            c.x = pad; c.w = w; c.y = y; c.textX = textX; c.stateW = stateW;
            if (c.kind === "palette") { c.w = w / c.count; c.x = pad + c.w * c.order; if (c.order < c.count - 1) continue; }
            y += c.h;
        }
        return { cells, w: w + pad * 2, h: y + pad };
    }

    // Place
    readonly property real span: Theme.liquidGlass ? 10 : 2 // Between a menu and its submenu. The bridge fills it, see SMenuGlass
    readonly property rect source: place()
    function place(): rect { // Also asked for directly: `source` may not have heard yet that this level opens
        if (level > 0) { const c = above?.cells[menu.hot[level - 1]]; return c && live ? Qt.rect(above.frame.x, above.frame.y + c.y - above.scroll, above.frame.w, c.h) : lastSource; }
        return menu.previewing ? menu.previewFrame : menu.source;
    }
    property rect lastSource
    onSourceChanged: if (live) lastSource = source
    onLiveChanged: {
        if (live) mark.forget();
        glass?.wake(level);
    }
    readonly property bool placedUp: level === 0 && menu.mode === "below" && bounds.height - source.y - source.height - 12 < Math.min(contentGuess, 320) && source.y - 12 > bounds.height - source.y - source.height - 12
    readonly property real contentGuess: flatten(entries ?? [], []).length * lineHeight // Order may depend on the side, so the side may not depend on the plan
    readonly property var frame: {
        const edge = 8, W = bounds.width, H = bounds.height, s = source, w = contentW, inside = (v, low, high) => Math.max(low, Math.min(high, v));
        let x, y, h = Math.min(contentH, H - edge * 2), left = false, start = 0;
        if (level > 0) {
            left = above?.frame.left && s.x - w - span >= edge || s.x + s.width + span + w > W - edge && s.x - w - span >= edge;
            x = left ? s.x - w - span : s.x + s.width + span;
            y = s.y - pad;
        } else if (menu.mode === "over") {
            const c = cells.find(one => one.item.checked === true) ?? cells.find(one => one.selectable);
            x = s.x + menu.sourceInset - (c?.textX ?? 0) - pad;
            y = s.y + (s.height - (c?.h ?? 0)) / 2 - (c?.y ?? 0);
            start = inside(inside(y, edge, H - edge - h) - y, 0, contentH - h);
        } else if (menu.mode === "point") {
            x = menu.upward ? s.x - w / 2 : s.x + w > W - edge ? s.x - w : s.x;
            y = (menu.upward || s.y + h > H - edge) && s.y - h >= edge ? s.y - h : s.y;
        } else {
            h = Math.min(h, placedUp ? s.y - menu.gap - edge : H - edge - s.y - s.height - menu.gap);
            x = s.x + w > W - edge ? s.x + s.width - w : s.x;
            y = placedUp ? s.y - menu.gap - h : s.y + s.height + menu.gap;
        }
        return { x: Math.round(inside(x, edge, Math.max(edge, W - edge - w))), y: Math.round(inside(y, edge, Math.max(edge, H - edge - h))), w, h: Math.round(h), left, scroll: start };
    }

    // The glass moves, see SMenuGlass. This item keeps to it and holds the text
    property Item glass: null
    readonly property bool drawn: glass?.there[level] === true
    readonly property rect shape: drawn ? glass.rectOf(level) : Qt.rect(frame.x, frame.y, frame.w, frame.h)
    readonly property real grown: Math.min(1, shape.height / Math.max(1, frame.h), shape.width / Math.max(1, frame.w))
    readonly property real legible: !Theme.liquidGlass ? 1 : menu.mode === "over" && level === 0 ? Motion.smooth(0.42, 0.9, grown) : Motion.smooth(0.34, 0.9, grown) // Of the text: with the glass, not before it
    onFrameChanged: if (live) glass?.settle()
    x: shape.x; y: shape.y; width: shape.width; height: shape.height
    opacity: live ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { enabled: !root.menu.instant; NumberAnimation { duration: Theme.duration(root.live ? 90 : Theme.liquidGlass ? 110 : 160); easing.type: Easing.OutCubic } }

    // Pointer
    function covers(p: point): bool { // The bridge belongs to the submenu
        const l = level > 0 && !frame.left ? span : 0, r = level > 0 && frame.left ? span : 0;
        return p.x >= frame.x - l && p.y >= frame.y && p.x < frame.x + frame.w + r && p.y < frame.y + frame.h;
    }
    function cellAt(p: point): int {
        const y = p.y - frame.y, x = p.x - frame.x;
        if (moreUp && y < arrow || moreDown && y >= frame.h - arrow) return -1;
        return cells.findIndex(c => c.selectable && y + scroll >= c.y && y + scroll < c.y + c.h && (c.kind !== "palette" || x >= c.x && x < c.x + c.w));
    }

    function refusesAt(p: point): bool { const y = p.y - frame.y + scroll; return cells.some(c => c.kind === "item" && c.item.enabled === false && y >= c.y && y < c.y + c.h); }

    // Scrolling, when the menu is higher than the window
    property real scroll: 0
    readonly property real arrow: lineHeight
    readonly property real maxScroll: Math.max(0, contentH - frame.h)
    readonly property bool moreUp: scroll > 0.5
    readonly property bool moreDown: scroll < maxScroll - 0.5
    property int push: 0
    onMaxScrollChanged: scroll = Math.min(scroll, maxScroll)
    function wheel(by: real): void { scroll = Math.max(0, Math.min(maxScroll, scroll - by)); }
    function pushScroll(p: var): void { push = !p ? 0 : moreUp && p.y < frame.y + arrow ? -1 : moreDown && p.y >= frame.y + frame.h - arrow ? 1 : 0; }
    function reveal(i: int): void {
        const c = cells[i];
        if (!c || !maxScroll) return;
        if (c.y - scroll < arrow) wheel(scroll - (i === cells.findIndex(o => o.selectable) ? 0 : c.y - arrow));
        else if (c.y + c.h - scroll > frame.h - arrow) wheel(scroll - (c.y + c.h - frame.h + arrow));
    }
    FrameAnimation { running: root.push !== 0 && root.live; onTriggered: { root.wheel(-root.push * 420 * frameTime); if (root.push < 0 ? !root.moreUp : !root.moreDown) root.push = 0; } }

    readonly property int slots: { // The most cells that can be seen at once, and one more at each end
        const n = cells.length;
        if (maxScroll <= 0) return n;
        let most = 0;
        for (let i = 0, from = 0; i < n; i++) {
            while (cells[from].y + cells[from].h < cells[i].y - frame.h) from++;
            most = Math.max(most, i - from + 1);
        }
        return Math.min(n, most + 2);
    }
    readonly property int firstSlot: slots >= cells.length ? 0 : Math.max(0, Math.min(cells.length - slots, cells.findIndex(c => c.y + c.h > scroll) - 1))
    readonly property alias selection: mark
    function litAt(c: var): bool { // The flowing highlight is over the middle of the cell: its ink changes in that moment
        if (!mark.shown) return false;
        const x = c.x + c.w / 2, y = c.y + c.h / 2;
        return mark.x <= x && mark.x + mark.width >= x && mark.y <= y && mark.y + mark.height >= y;
    }
    Item {
        anchors.fill: parent
        clip: root.maxScroll > 0 || root.grown < 0.995
        opacity: root.legible
        Item { // Between the arrows
            id: view
            y: root.moreUp ? root.arrow : 0
            width: parent.width; height: parent.height - y - (root.moreDown ? root.arrow : 0)
            clip: root.maxScroll > 0
            Item {
                id: sheet
                y: -root.scroll - view.y + (root.placedUp ? root.height - root.frame.h : 0)
                x: root.frame.left ? root.width - root.frame.w : 0
                SMenuSelection {
                    id: mark
                    readonly property var cell: root.cells[root.hot] ?? null
                    menu: root.menu; panel: root; sheet: sheet
                    shown: root.live ? root.hot >= 0 : root.menu.flashed >= 0 && Math.floor(root.menu.flashed / 1000) === root.level
                    readonly property real into: root.level < 5 && Theme.liquidGlass && cell?.submenu && root.glass?.there[root.level + 1] && root.menu.hot.length > root.level + 1 ? root.pad + root.span * 0.55 : 0 // An open row flows into the bridge
                    readonly property bool leftward: into > 0 && root.glass.panels.itemAt(root.level + 1).frame.left
                    goal: cell ? Qt.rect(cell.x - (leftward ? into : 0) + (cell.kind === "palette" ? 1 : 0), cell.y + (cell.kind === "palette" ? 1 : 0), cell.w + into - (cell.kind === "palette" ? 2 : 0), cell.h - (cell.kind === "palette" ? 2 : 0)) : Qt.rect(0, 0, 0, 0)
                    readonly property var item: root.menu.resolved(cell?.item ?? {})
                    readonly property string told: item.role === "destructive" ? "destructive" : Theme.actionColors && (root.menu.pressing || root.menu.flashed >= 0) ? Theme.intentOfItem(item) : ""
                    tint: told !== "" ? Theme.intentFill(told) : root.menu.tint
                    danger: told !== "" && Theme.onColor(tint).hslLightness > 0.5
                }
                Repeater { // Only what fits is made: a row that has left at one end comes in at the other
                    model: root.slots
                    SMenuCell { required property int index; readonly property int row: root.firstSlot + ((index - root.firstSlot) % root.slots + root.slots) % root.slots; cell: root.cells[row] ?? blank; menu: root.menu; hot: root.hot === row; panel: root }
                }
            }
        }
        SIcon { visible: root.moreUp; width: parent.width; height: root.arrow; name: "keyboard_arrow_up"; size: root.iconSize; color: Theme.label2 }
        SIcon { visible: root.moreDown; width: parent.width; height: root.arrow; anchors.bottom: parent.bottom; name: "keyboard_arrow_down"; size: root.iconSize; color: Theme.label2 }
    }
}
