import QtQuick
import "SMenuMotion.js" as Motion

/**
 * The glass of an SMenu: one drop for the button, the menu and its submenus.
 * Birth: the button swells and sags, a drop gathers under it, widens into the panel and hangs on a neck that gets thin and lets go last.
 * A submenu buds from its row and stays fused with it by a bridge; the bridge moves when another row opens. Closing goes the same way
 * back, a little quicker, from whatever shape there is at that moment. Every edge is a spring whose goal is led softly, so nothing jerks.
 */
SMenuDrop {
    id: root
    property var menu
    property var panels // Repeater of SMenuPanel
    property size bounds
    readonly property bool flows: Theme.liquidGlass
    property var now: [] // For each level: left, top, right, bottom, and the bridge to its parent: top, bottom
    property var speed: []
    property var aim: []
    property var there: [] // Which levels are drawn
    property real unrest: 0 // 0 at rest
    readonly property alias moving: clock.running

    backdrop: menu.backdrop
    opaque: menu.opaque
    body: 0.6 // A page of text: more of the veil than on a button
    melt: flows ? 24 : 0
    property Item first: null // The panel of the first level. itemAt() does not tell when it comes
    presence: flows ? 1 : first?.opacity ?? 0
    visible: presence > 0 && there.includes(true)

    function rectOf(level: int): rect {
        const e = now[level];
        return e ? Qt.rect(e[0], e[1], Math.max(1, e[2] - e[0]), Math.max(1, e[3] - e[1])) : Qt.rect(0, 0, 1, 1);
    }
    function bridgeOf(s: rect): var { return [s.y - 3, s.y + s.height + 3]; }
    function goalOf(level: int): var {
        const panel = panels.itemAt(level), f = panel.frame;
        if (panel.live) return [f.x, f.y, f.x + f.w, f.y + f.h, ...bridgeOf(panel.place())];
        // Another row with a submenu is under the pointer: wait for it, the bridge will move there
        const above = level > 0 ? panels.itemAt(level - 1) : null;
        if (above?.live && menu.waiting && above.cells[above.hot]?.submenu) return aim[level].slice();
        return seedOf(level);
    }
    function seedOf(level: int, parent: var): var { // parent: its edges, when they are newer than those on the screen
        const s = panels.itemAt(level).place();
        if (level > 0) { // Under the edge of the parent, at the row, wherever that is now
            const p = parent ?? now[level - 1] ?? [s.x, s.y, s.x + s.width, s.y + s.height], left = panels.itemAt(level).frame.left, h = Math.min(s.height, p[3] - p[1]), w = Math.min(18, p[2] - p[0]);
            const y = Motion.clamp(s.y, p[1], p[3] - h), x = left ? p[0] + 1 : p[2] - w - 1;
            return [x, y, x + w, y + h, y, y + h];
        }
        let e;
        if (menu.mode === "point") e = [s.x - 5, s.y - 5, s.x + 5, s.y + 5];
        else if (menu.previewing) e = [s.x + 6, s.y + s.height - 24, s.x + Math.min(s.width - 6, 120), s.y + s.height - 4];
        else if (menu.mode === "over") e = [s.x, s.y, s.x + s.width, s.y + s.height];
        else { // A drop that gathers inside of the button, at the side of the menu
            const w = s.width * 0.3, h = Math.min(12, s.height * 0.5), up = panels.itemAt(0).placedUp;
            e = [s.x + w, up ? s.y + 1 : s.y + s.height - h - 1, s.x + s.width - w, up ? s.y + h + 1 : s.y + s.height - 1];
        }
        return [...e, e[1], e[3]];
    }
    function wake(level: int): void {
        const n = now.slice(), v = speed.slice(), t = there.slice(), a = aim.slice(), live = panels.itemAt(level).live;
        if (!n[level] || !t[level]) { n[level] = seedOf(level); a[level] = n[level].slice(); v[level] = [0, 0, 0, 0, 0, 0]; }
        if (live) t[level] = true;
        if (!flows || menu.instant && live) {
            if (live) { n[level] = goalOf(level); a[level] = n[level].slice(); }
            v[level] = [0, 0, 0, 0, 0, 0];
            if (!live && level > 0) t[level] = false;
        } else clock.running = true;
        now = n; speed = v; aim = a; there = t;
        reachOut();
    }
    function settle(): void { // The frame of a menu that stands there has changed, as after a toggle inside it
        const n = now.slice(), a = aim.slice();
        for (let i = 0; i < there.length; i++) if (there[i] && panels.itemAt(i).live && !clock.running) { if (i > 0 && flows && !menu.instant) { clock.running = true; continue; } n[i] = goalOf(i); a[i] = n[i].slice(); }
        now = n; aim = a;
        reachOut();
    }
    Connections { target: root.menu; function onHotChanged(): void { if (root.flows && root.there.includes(true)) clock.running = true; } }

    // The button as a part of the drop
    readonly property real parting: { // How far the root has left it. 0: still inside, 1: at its own place
        const p = panels.itemAt(0), e = now[0];
        if (!p || !e || menu.mode !== "below" || menu.previewing) return 1;
        const s = p.source, f = p.frame, bottom = s.y + s.height;
        return Motion.clamp(p.placedUp ? (s.y + 5 - e[3]) / Math.max(1, s.y + 5 - f.y - f.h) : (e[1] - bottom + 5) / Math.max(1, f.y - bottom + 5), 0, 1);
    }
    readonly property bool near: flows && ready && there[0] === true && !menu.previewing
    readonly property bool holding: near && (menu.mode === "below" ? parting < 0.985 : menu.mode === "over" && moving)
    property real taken: holding ? 1 : 0 // The plate of the button fades while the drop has its place, so its tone does not jump
    Behavior on taken { NumberAnimation { duration: Theme.duration(110) } }
    readonly property real sag: { // It leans to the menu while the drop hangs on it
        const p = panels.itemAt(0), e = now[0];
        if (!holding || !e || menu.mode !== "below") return 0;
        const grown = Motion.clamp((e[3] - e[1]) / 60, 0, 1);
        return 5 * grown * (1 - parting) * (p.placedUp ? -1 : 1);
    }
    drops: {
        const list = [], p = panels.itemAt(0), tint = menu.seedTint, q = parting;
        if (!there.includes(true) || !now[0] || !p) return []; // First what tells about changes: itemAt() does not
        if (there[0] && flows && menu.mode === "below" && !menu.previewing && q < 0.985) {
            const s = p.source, up = p.placedUp, fat = Math.abs(sag) * 0.45, e = now[0], hold = Motion.smooth(0, 1, q);
            const fill = tint.a > 0 ? Qt.alpha(tint, 0.95) : menu.seedFill;
            list.push({ x: s.x - fat, y: s.y - (up ? -sag : fat * 0.4), w: s.width + fat * 2, h: s.height + Math.abs(sag) + fat * 0.4, r: Math.min(menu.seedRadius + fat, s.height / 2 + fat), tint: fill, sticky: 0.3 });
            const wide = Motion.mix(Math.min(s.width, e[2] - e[0]) * 0.62, 5, hold), middle = Motion.clamp(s.x + s.width / 2, e[0] + wide / 2 + 6, Math.max(e[0] + wide / 2 + 6, e[2] - wide / 2 - 6));
            const from = up ? e[3] - 7 : s.y + s.height - 7, to = up ? s.y + 7 : e[1] + 7;
            if (to - from > 8) list.push({ x: middle - wide / 2, y: from, w: wide, h: to - from, r: Math.min(wide, to - from) * 0.3, tint: undefined, sticky: 1.5 * (1 - hold * 0.45) });
        }
        for (let i = 0; i < 6; i++) {
            if (!there[i]) continue;
            const r = rectOf(i), young = Motion.clamp(1.25 - r.height / 130, 0, 1) * unrest;
            list.push({ x: r.x, y: r.y, w: r.width, h: r.height, r: Math.min(Motion.mix(Theme.radius.popup, 24, young), r.width / 2, r.height / 2), sticky: 0.25,
                tint: i === 0 && tint.a > 0 && q < 1 ? Qt.alpha(tint, (1 - Motion.smooth(0, 0.7, q)) * Motion.smooth(1, 0.3, grownOf(0)) * 0.9) : undefined });
            if (i > 0 && flows && there[i - 1]) { // The bridge: from inside of the parent to inside of the submenu
                const a = rectOf(i - 1), left = panels.itemAt(i).frame.left, e = now[i], x0 = left ? r.x + r.width - 16 : a.x + a.width - 16, x1 = left ? a.x + 16 : r.x + 16;
                const top = Motion.clamp(e[4], Math.max(a.y, r.y), Math.min(a.y + a.height, r.y + r.height) - 8), low = Motion.clamp(e[5], top + 8, Math.max(top + 8, Math.min(a.y + a.height, r.y + r.height)));
                if (x1 - x0 > 2) list.push({ x: x0, y: top, w: x1 - x0, h: low - top, r: Math.min(8, (x1 - x0) / 2, (low - top) / 2), tint: undefined, sticky: 2.4 });
            }
        }
        return list;
    }
    function grownOf(level: int): real { const f = panels.itemAt(level).frame, e = now[level]; return e ? Math.min((e[2] - e[0]) / Math.max(1, f.w), (e[3] - e[1]) / Math.max(1, f.h)) : 0; }

    // It only grows while the menu is there: a new size of the glass is a new picture under it, one frame late
    property var reach: null
    area: reach ? Qt.rect(reach[0], reach[1], reach[2] - reach[0], reach[3] - reach[1]) : Qt.rect(0, 0, 0, 0)
    function reachOut(): void {
        let box = there.includes(true) ? reach : null;
        const add = (x, y, r, b) => box = box ? [Math.min(box[0], x), Math.min(box[1], y), Math.max(box[2], r), Math.max(box[3], b)] : [x, y, r, b];
        for (let i = 0; i < 6; i++) if (there[i]) { const f = panels.itemAt(i).frame, s = panels.itemAt(i).source; add(f.x, f.y, f.x + f.w, f.y + f.h); if (s.width > 0) add(s.x, s.y, s.x + s.width, s.y + s.height); }
        if (JSON.stringify(box) !== JSON.stringify(reach)) reach = box;
    }

    FrameAnimation {
        id: clock
        running: false
        onTriggered: {
            const time = Math.min(frameTime, 0.05) / Theme.slow, n = root.now.map(e => e?.slice()), v = root.speed.map(e => e?.slice()), a = root.aim.map(e => e?.slice()), t = root.there.slice();
            const pace = Theme.springPace, come = Motion.appear, go = Motion.vanish, sp = (response, fraction) => Motion.spring(Theme, response, fraction);
            let moving = false, far = 0;
            for (let i = 0; i < t.length; i++) {
                if (i > 0 && !t[i - 1]) t[i] = false;
                if (!t[i]) continue;
                const panel = root.panels.itemAt(i), live = panel.live;
                if (i > 0 && !live) { // A closing bud goes along with the parent, else it would be left behind
                    const was = root.seedOf(i, root.now[i - 1]), is = root.seedOf(i, n[i - 1]);
                    for (const e of [n[i], a[i]]) for (let k = 0; k < 6; k++) e[k] += is[k] - was[k];
                }
                const goal = i > 0 && !live && !root.menu.waiting ? root.seedOf(i, n[i - 1]) : root.goalOf(i), up = i === 0 && panel.placedUp, left = i > 0 && panel.frame.left;
                // Which edge is the far one, which one lets go of the button or of the parent last
                const last = i === 0 ? root.menu.mode === "below" ? up ? 3 : 1 : -1 : left ? 2 : 0, first = i === 0 ? up ? 1 : 3 : left ? 0 : 2;
                const kind = [0, 1, 2, 3, 4, 5].map(e => e > 3 ? "side" : e === first ? "first" : e === last ? "last" : "side");
                const set = live ? { first: [...sp(come, 0.93), come * 0.12], side: [...sp(come, 0.95), come * 0.19], last: [...sp(come * 0.86, 1), come * 0.33] }
                    : i > 0 ? { first: [...sp(root.menu.isOpen ? go : go * 0.6, 1), go * 0.05], side: [...sp(root.menu.isOpen ? go : go * 0.6, 1), go * 0.05], last: [...sp(go * 0.6, 1), 0] }
                    : { first: [...sp(go, 1), go * 0.11], side: [...sp(go, 1), go * 0.12], last: [...sp(go * 0.72, 1), go * 0.04] };
                const moves = Motion.chase(n[i], v[i], a[i], goal, kind.map(e => set[e][0]), kind.map(e => set[e][1]), kind.map(e => set[e][2] * pace), time);
                const away = Math.max(...goal.slice(0, 4).map((g, e) => Math.abs(g - n[i][e])));
                far = Math.max(far, away);
                if (!live && away < (i > 0 ? 3 : 2) && !root.menu.waiting) { t[i] = false; continue; }
                moving = moves || moving;
            }
            root.unrest = moving ? Motion.clamp(far / 40, 0, 1) : 0;
            root.now = n; root.speed = v; root.aim = a; root.there = t;
            root.reachOut();
            running = moving;
        }
    }
    readonly property bool shown: menu.isOpen
    onShownChanged: if (!shown && !flows) hide.restart()
    Timer { id: hide; interval: Theme.duration(170); onTriggered: if (!root.menu.isOpen) { root.there = []; root.reachOut(); } }
}
