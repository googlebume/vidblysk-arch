import QtQuick

/**
 * GlassEffectContainer(spacing:). Draws all SGlassShape inside it (16 at most) as one glass: closer than `spacing` they flow together.
 * Shapes are soft: they stretch with their speed, get flat at a wall, pull their neighbours when they are pressed. A neck
 * that is pulled gets thin and tears at 1.6 × spacing, then both ends jump back. `backdrop` must not contain the container.
 */
Item {
    id: root
    property real spacing: 20
    property Item backdrop: null
    property real blurRadius: 14
    readonly property bool isGlassContainer: true
    readonly property bool solid: Theme.reduceTransparency || Theme.increaseContrast || backdrop === null
    readonly property bool soft: Theme.liquidGlass
    property var shapes: []
    property var joined: ({}) // Pairs that hold together
    readonly property alias moving: clock.running
    function add(shape: Item): void { shape.index = ++serial; shapes = shapes.concat([shape]); }
    function remove(shape: Item): void { shapes = shapes.filter(s => s && s !== shape); }
    property int serial: 0
    onSpacingChanged: { joined = {}; wake(); }
    function wake(): void { if (soft && visible && !clock.running) clock.running = true; }

    // Shapes of one union become one box
    readonly property var pieces: {
        const list = [], unions = {};
        for (const s of shapes) {
            if (!s || !s.drawn) continue;
            const a = s.area, box = [a.x, a.y, a.x + a.width, a.y + a.height];
            const u = s.unionID !== "" ? unions[s.unionID] : undefined;
            if (u) { u.box = [Math.min(u.box[0], box[0]), Math.min(u.box[1], box[1]), Math.max(u.box[2], box[2]), Math.max(u.box[3], box[3])]; continue; }
            const piece = { box: box, radius: s.corner, tint: s.glassTint.a > 0 ? s.glassTint : null, sticky: s.sticky, flow: s.unionID !== "" ? [0, 0, 0, 0] : s.flow };
            if (s.unionID !== "") unions[s.unionID] = piece;
            list.push(piece);
        }
        return list.slice(0, 16);
    }
    readonly property Item lit: shapes.find(s => s && s.interactive && (s.holding || s.swell > 0.01)) ?? null

    function gapOf(a: Item, b: Item): real { // Between the rounded outlines
        const p = a.area, q = b.area, r = Math.min(a.corner, Math.min(p.width, p.height) / 2), s = Math.min(b.corner, Math.min(q.width, q.height) / 2);
        const x = Math.max(q.x + s - p.x - p.width + r, p.x + r - q.x - q.width + s, 0), y = Math.max(q.y + s - p.y - p.height + r, p.y + r - q.y - q.height + s, 0);
        return Math.hypot(x, y) - r - s;
    }
    FrameAnimation { // One clock for all the shapes, and only while something moves
        id: clock
        onTriggered: {
            const list = root.shapes.filter(s => s && s.drawn), time = Math.min(frameTime, 0.05) / Theme.slow;
            if (!root.soft) { for (const s of list) s.calmDown(); return stop(); }
            const pulls = {}, sticky = {}, thin = {};
            for (let i = 0; i < list.length; i++) for (let j = i + 1; j < list.length; j++) {
                const a = list[i], b = list[j];
                if (a.unionID !== "" && a.unionID === b.unionID) continue;
                if (a.morphsFrom === b || b.morphsFrom === a) continue; // They have their own way
                const gap = root.gapOf(a, b), key = a.index + "-" + b.index;
                if (gap > root.spacing * 3 && !root.joined[key]) continue;
                const ca = a.middle, cb = b.middle, far = Math.max(1, Math.hypot(cb.x - ca.x, cb.y - ca.y)), dx = (cb.x - ca.x) / far, dy = (cb.y - ca.y) / far;
                if (!root.joined[key] && gap < root.spacing) {
                    if (root.joined.known) { a.kick(dx, dy, 0.5); b.kick(-dx, -dy, 0.5); } // Drawn to each other
                    root.joined[key] = true;
                } else if (root.joined[key] && gap > root.spacing * 1.6) {
                    delete root.joined[key];
                    a.kick(-dx, -dy, -1); b.kick(dx, dy, -1); // The neck tears: both ends jump back and get flat
                    a.sticky = 1; b.sticky = 1;
                }
                if (root.joined[key]) {
                    const pull = Math.max(0, Math.min(1, gap / Math.max(1, root.spacing) - 0.4)) / 0.6;
                    for (const s of [a, b]) sticky[s.index] = Math.max(sticky[s.index] ?? 1, 1 + 0.6 * Math.min(1, pull));
                    const neck = Math.max(0, Math.min(1, 1 - gap / Math.max(1, root.spacing * 1.6))); // The water of the neck comes from both
                    for (const s of [a, b]) thin[s.index] = Math.min(2.2, (thin[s.index] ?? 0) + neck * 1.3);
                }
                for (const [me, other, sx, sy] of [[a, b, -dx, -dy], [b, a, dx, dy]]) { // A pressed one draws the others to it
                    if (!me.holding || me.dragged || gap > root.spacing * 2.5) continue;
                    const near = 1 - Math.max(0, gap) / (root.spacing * 2.5), lean = me.lean, p = pulls[other.index] ?? [0, 0];
                    pulls[other.index] = [p[0] + near * (sx * 3 + lean.x * 0.42), p[1] + near * (sy * 3 + lean.y * 0.42)];
                }
            }
            root.joined.known = true;
            let moving = false;
            for (const s of list) if (s.step(time, pulls[s.index] ?? [0, 0], sticky[s.index] ?? 1, thin[s.index] ?? 0)) moving = true;
            if (!moving) stop();
        }
    }
    onVisibleChanged: if (!visible) clock.running = false
    Component.onCompleted: wake()
    SGlassField {
        anchors.fill: parent
        pieces: root.pieces
        melt: root.spacing * 2
        backdrop: root.backdrop
        blurRadius: root.blurRadius
        press: root.lit ? Qt.vector4d(root.lit.at.x + root.lit.pressPoint.x, root.lit.at.y + root.lit.pressPoint.y, Math.max(24, root.lit.height * 0.8), root.lit.swell) : Qt.vector4d(0, 0, 1, 0)
    }
}
