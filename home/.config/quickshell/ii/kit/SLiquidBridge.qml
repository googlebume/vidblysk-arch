import QtQuick

/**
 * The neck of water between a pressed glass control and the glass next to it. There is one per pressed control:
 * open() finds all the neighbours, update() follows the control every frame, close() hides it.
 * When the pressed one is SGlass the neck is real glass over the same backdrop, otherwise a flat color.
 */
ShaderEffect {
    id: root
    readonly property real reach: 8.5 // px, neighbours further away stay separate
    property var bodies: []
    property Item ground: null // Root of the window. Coordinates are its own

    property var ownRims: [] // Edge lights of the pressed control

    property real amount: 0
    property real dark: Theme.dark ? 1 : 0
    property real radius: 0
    property real strength: Theme.increaseContrast ? 0 : (dark ? 0.42 : 0.9)
    property real lens: 0
    readonly property size size: Qt.size(width, height)
    property point light
    property vector4d box
    property color color: "transparent"
    property color tone: "transparent" // Of what the pressed action does, as in SLiquid
    property real joints: 0
    property matrix4x4 boxesA
    property matrix4x4 boxesB
    property matrix4x4 boxesC
    property matrix4x4 infosA
    property matrix4x4 infosB
    property matrix4x4 infosC
    property matrix4x4 colorsA
    property matrix4x4 colorsB
    property matrix4x4 colorsC

    // The glass of the pressed control, null: it is a plain fill
    property Item pane: null
    readonly property var under: pane ? picture : null
    readonly property var sharp: pane ? picture.sharp : null
    readonly property real bend: pane?.bend ?? 0
    readonly property real rim: pane?.rim ?? 0
    readonly property real cap: pane?.cap ?? 0
    property real lap: 1.25 // px, how far the neck goes under both edges. Translucent fills only touch: twice would show
    readonly property color veil: pane?.veil ?? "transparent"
    SGlassBackdrop { id: picture; anchors.fill: parent; wanted: root.pane !== null && root.visible; backdrop: root.pane?.backdrop ?? null; blurRadius: 12 * Theme.glassBlur }

    parent: ground
    z: 9000
    visible: bodies.length > 0 && amount > 0.02
    fragmentShader: Qt.resolvedUrl(pane ? "../shaders/liquidNeck.frag.qsb" : "../shaders/liquidBridge.frag.qsb")

    function rootOf(item: Item): Item {
        let at = item;
        while (at?.parent) at = at.parent;
        return at;
    }
    // The card of a popup draws no background itself, its glass lies beside it, so roomAround does not see it
    function wallOf(item: Item): Item {
        for (let at = item.parent; at; at = at.parent) if (at.liquidWall !== undefined) return at;
        return null;
    }
    function lives(item: var): bool { return !!item && item.children !== undefined; } // A destroyed one is still in the list, without its properties
    function pack(target: Item, name: string, list: var): void { // Up to 12 vectors, four in the columns of each matrix
        for (let m = 0; m < 3; m++) {
            const v = [0, 1, 2, 3].map(i => list[m * 4 + i] ?? [0, 0, 0, 0]);
            target[name + "ABC"[m]] = Qt.matrix4x4(...[].concat(...[0, 1, 2, 3].map(row => v.map(column => column[row]))));
        }
    }
    function cornerOf(item: Item): real { // Some set only the four corners
        return Math.min(Math.max(item.radius ?? 0, item.topLeftRadius ?? 0, item.topRightRadius ?? 0), Math.min(item.width, item.height) / 2);
    }
    function gapOf(a: rect, b: rect): real {
        const x = Math.max(b.x - a.x - a.width, a.x - b.x - b.width, 0), y = Math.max(b.y - a.y - a.height, a.y - b.y - b.height, 0);
        return Math.hypot(x, y);
    }

    function toneOf(item: Item): color { // Glass gives its tint, the rest of it is the picture below
        return item ? pane && item.paint !== undefined ? item.paint : item.color : "transparent";
    }
    function rimsOf(item: Item): var { // Edge lights of a body
        const result = [];
        const search = (at, depth) => {
            if (at.joints !== undefined && at !== root) result.push(at);
            if (depth < 3) for (const child of at.children) search(child, depth + 1);
        };
        search(item, 0);
        return result;
    }

    function open(owner: Item, surface: Item, press: Item): void {
        close();
        if (!Theme.liquidGlass) return;
        // A button without a background of its own, as a tab, has nothing to flow with
        if (press && !owner.toggled && (surface.color?.a ?? 1) < 0.04) return;
        const top = rootOf(owner), a = surface.mapToItem(top, 0, 0, surface.width, surface.height), found = [];
        const holds = (outer, inner) => outer.x <= inner.x + 1 && outer.y <= inner.y + 1
            && outer.x + outer.width >= inner.x + inner.width - 1 && outer.y + outer.height >= inner.y + inner.height - 1;
        const search = (item, clip) => {
            for (const child of item.children) {
                if (child === owner || child === surface || !child.visible || child.opacity < 0.05) continue;
                const r = child.mapToItem(top, 0, 0, child.width, child.height), gap = gapOf(a, r);
                if (gap > 60 && r.width > 0 && r.height > 0) continue;
                // Nothing flows into knobs at rest, switches and the selection of a segmented control
                if (child.trackLength !== undefined || child.liquidApart === true || child instanceof SLiquidSelection) continue;
                const solid = cornerOf(child) >= 5 && (child.color?.a ?? 0) > 0.04;
                if (solid && gap > 0.5 && gap <= reach && r.width >= 14 && r.height >= 14 && r.width <= 420 && r.height <= 160
                        && (!clip || gapOf(clip, r) === 0)) {
                    found.push({ item: child, rect: r, gap, radius: cornerOf(child) });
                    continue;
                }
                search(child, child.clip ? r : clip);
            }
        };
        search(wallOf(owner) ?? top, null); // Not to what lies below the popup
        found.sort((x, y) => x.gap - y.gap);
        const chosen = [];
        for (const body of found) {
            if (chosen.length < 12 && !chosen.some(other => holds(other.rect, body.rect))) chosen.push(Object.assign(body, { rims: rimsOf(body.item) }));
        }
        ground = top;
        tone = owner.pressColor !== undefined ? Qt.alpha(owner.pressColor, owner.pressStrength) : "transparent";
        lap = surface.hollow === true ? 0.5 : 1.25;
        pane = surface.real === true && surface.paint !== undefined ? surface : null;
        bodies = chosen;
        lens = press ? 0 : 1;
        ownRims = press ? [press, ...rimsOf(surface)] : [];
    }
    function update(a: rect, corner: real, tint: color, at: point, power: real): void {
        if (bodies.length === 0) return;
        const margin = reach + 24;
        x = Math.floor(a.x - margin);
        y = Math.floor(a.y - margin);
        width = Math.ceil(a.width + margin * 2) + 1;
        height = Math.ceil(a.height + margin * 2) + 1;
        const place = r => Qt.vector4d(r.x + r.width / 2 - x, r.y + r.height / 2 - y, r.width / 2, r.height / 2);
        // In the middle of the gap, or where the two face each other the nearest place to the pointer
        const between = (from, size, otherFrom, otherSize, pointer) => {
            const start = Math.max(from, otherFrom), end = Math.min(from + size, otherFrom + otherSize);
            if (start >= end) return (start + end) / 2;
            const inset = Math.min(10, (end - start) / 2);
            return Math.max(start + inset, Math.min(end - inset, pointer));
        };
        const boxes = [], infos = [], colors = [], ownBoxes = [], ownInfos = [];
        const flat = c => [c.r, c.g, c.b, c.a], own = flat(pane ? pane.paint : tint);
        const seenFrom = (to, r) => [r.x + r.width / 2 - to.x, r.y + r.height / 2 - to.y, r.width / 2, r.height / 2];
        const there = bodies.filter(body => lives(body.item));
        for (const body of there) {
            const r = body.rect, fx = between(a.x, a.width, r.x, r.width, at.x), fy = between(a.y, a.height, r.y, r.height, at.y);
            const thick = Math.max(0, power) * (2.6 * body.gap + 0.9 * Math.min(a.height, r.height) / 2), tone = toneOf(body.item);
            boxes.push(seenFrom(root, r));
            infos.push([fx - x, fy - y, thick, body.radius]);
            colors.push(flat(tone));
            ownBoxes.push(seenFrom(a, r));
            ownInfos.push([fx - a.x, fy - a.y, thick, body.radius]);
            for (const rim of body.rims) {
                if (!lives(rim)) continue;
                if (rim.colorsA !== undefined) pack(rim, "colors", [own]);
                pack(rim, "boxes", [seenFrom(r, a)]);
                pack(rim, "infos", [[fx - r.x, fy - r.y, thick, corner]]);
                rim.joints = 1;
            }
        }
        for (const rim of ownRims) {
            if (!lives(rim)) continue;
            pack(rim, "boxes", ownBoxes);
            pack(rim, "infos", ownInfos);
            if (rim.colorsA !== undefined) pack(rim, "colors", colors);
            rim.joints = there.length;
        }
        pack(root, "boxes", boxes);
        pack(root, "infos", infos);
        pack(root, "colors", colors);
        joints = there.length;
        box = place(a);
        radius = corner;
        color = pane ? pane.paint : tint;
        light = Qt.point(at.x - x, at.y - y);
        amount = power;
    }
    function close(): void {
        for (const rims of [ownRims, ...bodies.map(body => body.rims)])
            for (const rim of rims) if (lives(rim)) rim.joints = 0;
        ownRims = [];
        bodies = [];
        amount = 0;
        pane = null;
        ground = null;
    }
}
