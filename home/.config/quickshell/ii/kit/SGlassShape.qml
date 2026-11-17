import QtQuick

/**
 * One piece of glass of a SGlassContainer: .glassEffect(…, in: shape) with .glassEffectID, .glassEffectUnion, .glassEffectTransition.
 * May lie inside a Row of the container. The container draws the glass, this item holds the content and the gestures.
 * `interactive`: it swells, stretches after the pointer and springs back like a drop. `draggable`: it is carried and thrown.
 */
SControl {
    id: root
    property bool shown: true // false: flows back into `morphsFrom`
    property Item morphsFrom: null // The shape with the same glassEffectID
    property string transition: morphsFrom ? "matchedGeometry" : "materialize" // matchedGeometry, materialize, identity
    property string unionID: "" // Shapes with one ID are one piece
    property string variant: "regular" // regular, clear, identity
    property color glassTint: "transparent" // .tint(…)
    property real radius: height / 2
    property bool interactive: false // Swells and lights up under the pointer
    property bool draggable: false
    default property alias content: holder.data

    readonly property bool isGlassShape: true
    property Item container: null
    readonly property point at: { // In the container
        let x = 0, y = 0;
        for (let p = root; p && p !== container; p = p.parent) { x += p.x; y += p.y; }
        return Qt.point(x, y);
    }
    property real presence: shown ? 1 : 0
    property real swell: holding && !Theme.reduceMotion ? 1 : 0
    // What the container draws, with the way from and to the other shape
    readonly property rect area: {
        const t = presence, o = morphsFrom, moves = o && transition === "matchedGeometry" && !Theme.reduceMotion;
        const mix = (a, b) => a + (b - a) * t;
        let w = width, h = height, x = at.x, y = at.y;
        if (moves) { x = mix(o.at.x + (o.width - Math.min(o.width, width)) / 2, x); y = mix(o.at.y + (o.height - Math.min(o.height, height)) / 2, y); w = mix(Math.min(o.width, w), w); h = mix(Math.min(o.height, h), h); }
        else { x += w * (1 - t) / 2; y += h * (1 - t) / 2; w *= t; h *= t; }
        if (!container?.soft) { const s = swell * Math.min(5, h * 0.09); return Qt.rect(x - s, y - s, Math.max(0, w + s * 2), Math.max(0, h + s * 2)); }
        const e = edges, k = thin * Math.min(1, t);
        return Qt.rect(x - e[0] + e[4] + k, y - e[2] + e[5] + k, Math.max(0, w + e[0] + e[1] - k * 2), Math.max(0, h + e[2] + e[3] - k * 2));
    }
    // Soft body, moved by the clock of the container
    property int index: 0
    property var edges: [0, 0, 0, 0, 0, 0] // How far they are out: left, right, top, bottom. The shift of all: x, y
    property var edgeSpeed: [0, 0, 0, 0, 0, 0]
    property var flow: [0, 0, 0, 0] // Strain and wobble, see glassField.frag
    property var flowSpeed: [0, 0, 0, 0]
    property real sticky: 1
    property real thin: 0
    property point pinned // How deep a wall is pressed into it, px
    property point origin // Of the press
    property var last: null
    property var velocity: [0, 0]
    readonly property bool dragged: drag.active
    readonly property point middle: Qt.point(area.x + area.width / 2, area.y + area.height / 2)
    readonly property point lean: { // How far the pointer pulls. Resists more and more
        if (!holding || draggable) return Qt.point(0, 0);
        const soft = (v, m) => v * m / (m + Math.abs(v));
        return Qt.point(soft(pressPoint.x - origin.x, Math.min(34, width * 0.42)), soft(pressPoint.y - origin.y, Math.min(34, height * 0.42)));
    }
    onLeanChanged: container?.wake()
    onAtChanged: container?.wake()
    onPinnedChanged: container?.wake()
    onPresenceChanged: container?.wake()
    property bool holding: false // `down` ends outside, but a drop that is held still stretches after the pointer
    onDownChanged: container?.wake()
    onPressed: { origin = pressPoint; holding = interactive; container?.wake(); }
    onReleased: { holding = false; container?.wake(); }
    onEnabledChanged: if (!enabled) holding = false
    /** A push along dx, dy (length 1). power < 0: it gets flat along the way, > 0: longer */
    function kick(dx: real, dy: real, power: real): void {
        const v = flowSpeed.slice(), e = edgeSpeed.slice(), c = dx * dx - dy * dy, s = 2 * dx * dy, a = Math.atan2(dy, dx) * 3, wobble = Math.min(110, Math.min(width, height) * 1.3) * power;
        v[0] += c * 2.6 * power; v[1] += s * 2.6 * power; v[2] += Math.cos(a) * wobble; v[3] += Math.sin(a) * wobble;
        e[4] += dx * 90 * Math.abs(power); e[5] += dy * 90 * Math.abs(power);
        flowSpeed = v; edgeSpeed = e;
        container?.wake();
    }
    function calmDown(): void { edges = [0, 0, 0, 0, 0, 0]; edgeSpeed = [0, 0, 0, 0, 0, 0]; flow = [0, 0, 0, 0]; flowSpeed = [0, 0, 0, 0]; sticky = 1; thin = 0; last = null; velocity = [0, 0]; }
    /** One frame. false: it is at rest */
    function step(time: real, pull: var, stick: real, less: real): bool {
        const here = [middle.x - edges[4], middle.y - edges[5]], was = last;
        last = here;
        if (was && time > 0) {
            let vx = (here[0] - was[0]) / time, vy = (here[1] - was[1]) / time;
            if (Math.hypot(here[0] - was[0], here[1] - was[1]) > 160) vx = vy = 0; // The layout has jumped, it did not fly
            const k = 1 - Math.exp(-time / 0.035);
            velocity = [velocity[0] + (vx - velocity[0]) * k, velocity[1] + (vy - velocity[1]) * k];
        }
        const size = Math.max(20, Math.min(area.width, area.height)), fast = Math.hypot(velocity[0], velocity[1]), fly = Math.min(0.24, fast / 5200 * Math.min(1, 70 / size));
        const two = 2 * Math.atan2(velocity[1], velocity[0]), px = Math.min(0.25, Math.abs(pinned.x) / size), py = Math.min(0.25, Math.abs(pinned.y) / size);
        const long_ = holding && !draggable, s = holding ? Math.min(6, height * 0.1) : 0;
        const x = long_ ? lean.x : 0, y = long_ ? lean.y : 0, nx = Math.abs(y) * 0.26, ny = Math.abs(x) * 0.26;
        // A wall presses it flat, but it still touches the wall
        const sx = Math.sign(pinned.x) * px * width * 0.5, sy = Math.sign(pinned.y) * py * height * 0.5;
        const free = holding ? 0 : 0.14, e = edges.slice(), ev = edgeSpeed.slice(), f = flow.slice(), fv = flowSpeed.slice();
        const goal = [s + Math.max(-x, -x * 0.12) - nx - (e[2] + e[3]) * free, s + Math.max(x, x * 0.12) - nx - (e[2] + e[3]) * free,
            s + Math.max(-y, -y * 0.12) - ny - (e[0] + e[1]) * free, s + Math.max(y, y * 0.12) - ny - (e[0] + e[1]) * free, pull[0] + sx, pull[1] + sy];
        const bend = [fly * Math.cos(two) - px + py, fly * Math.sin(two), 0, 0], steps = Math.max(1, Math.ceil(time / 0.005)), dt = time / steps;
        let moving = false;
        for (let i = 0; i < 6; i++) {
            const k = i > 3 ? 320 : long_ ? 560 : 380, c = i > 3 ? 17 : long_ ? 27 : 12;
            for (let n = 0; n < steps; n++) { ev[i] += ((goal[i] - e[i]) * k - ev[i] * c) * dt; e[i] += ev[i] * dt; }
            if (Math.abs(goal[i] - e[i]) > 0.04 || Math.abs(ev[i]) > 0.8) moving = true; else { e[i] = goal[i]; ev[i] = 0; }
        }
        for (let i = 0; i < 4; i++) {
            const k = i > 1 ? 950 : 330, c = i > 1 ? 7.5 : 10;
            for (let n = 0; n < steps; n++) { fv[i] += ((bend[i] - f[i]) * k - fv[i] * c) * dt; f[i] += fv[i] * dt; }
            const m = i > 1 ? 6 : 0.34; // Never inside out
            if (Math.abs(f[i]) > m) { f[i] = Math.sign(f[i]) * m; fv[i] *= 0.4; }
            if (Math.abs(bend[i] - f[i]) > (i > 1 ? 0.04 : 0.001) || Math.abs(fv[i]) > (i > 1 ? 1 : 0.02)) moving = true; else { f[i] = bend[i]; fv[i] = 0; }
        }
        edges = e; edgeSpeed = ev; flow = f; flowSpeed = fv;
        const to = 1 - Math.exp(-time * 13);
        sticky += (stick - sticky) * to; thin += (less - thin) * to;
        if (Math.abs(stick - sticky) + Math.abs(less - thin) > 0.004) moving = true; else { sticky = stick; thin = less; }
        return moving || fast > 6;
    }
    readonly property real corner: radius * (height > 0 ? Math.max(0, area.height) / height : 1)
    readonly property bool drawn: variant !== "identity" && (presence > 0.02) && visible

    enabled: shown
    opacity: enabled || !shown ? 1 : Theme.disabledOpacity
    focusable: interactive
    acceptedButtons: interactive ? Qt.LeftButton : Qt.NoButton
    role: interactive ? Accessible.Button : Accessible.Grouping
    Behavior on presence { enabled: root.transition !== "identity"; SSpring { response: 0.48; dampingFraction: 0.74; epsilon: 0.001 } }
    Behavior on swell { SSpring { response: 0.3; dampingFraction: 0.5; epsilon: 0.002 } }
    Component.onCompleted: {
        let p = parent;
        while (p && !p.isGlassContainer) p = p.parent;
        container = p;
        p?.add(root);
    }
    Component.onDestruction: container?.remove(root)

    Item {
        id: holder
        width: root.width; height: root.height
        x: root.area.x + root.area.width / 2 - root.at.x - width / 2
        y: root.area.y + root.area.height / 2 - root.at.y - height / 2
        scale: root.width > 0 ? Math.min(1.1, Math.sqrt(Math.max(0, root.area.width * root.area.height / Math.max(1, root.width * root.height)))) : 1
        transform: Matrix4x4 { // The label goes along with the stretch, half as much
            readonly property real a: root.flow[0] * 0.45
            readonly property real b: 0 // No slant: letters would get ragged
            readonly property real cx: holder.width / 2
            readonly property real cy: holder.height / 2
            matrix: Qt.matrix4x4(1 + a, b, 0, -a * cx - b * cy, b, 1 - a, 0, a * cy - b * cx, 0, 0, 1, 0, 0, 0, 0, 1)
        }
        opacity: Math.max(0, Math.min(1, root.presence * 1.6 - 0.6))
        visible: opacity > 0
    }
    SFocusRing { shown: root.focusVisible; targetRadius: root.radius }

    DragHandler {
        id: drag
        property point start
        enabled: root.draggable
        target: null
        cursorShape: active ? Qt.ClosedHandCursor : Qt.ArrowCursor
        onActiveChanged: {
            if (active) { start = Qt.point(root.x, root.y); throwX.snap(root.x); throwY.snap(root.y); return; }
            const w = root.parent.width - root.width, h = root.parent.height - root.height, clamp = (v, m) => Math.max(0, Math.min(m, v));
            const vx = throwX.velocity(), vy = throwY.velocity(), ex = throwX.projected(), ey = throwY.projected();
            throwX.animateTo(clamp(ex, w), vx); // What flies past the edge presses the wall into the drop: see place()
            throwY.animateTo(clamp(ey, h), vy);
        }
        onCentroidChanged: if (active) {
            const soft = (v, m) => v < 0 ? throwX.rubber(v, 120) : v > m ? m + throwX.rubber(v - m, 120) : v;
            throwX.track(soft(start.x + centroid.scenePosition.x - centroid.scenePressPosition.x, root.parent.width - root.width));
            throwY.track(soft(start.y + centroid.scenePosition.y - centroid.scenePressPosition.y, root.parent.height - root.height));
        }
    }
    function place(): void {
        if (!draggable) return;
        const w = parent.width - width, h = parent.height - height, put = (v, m) => Math.max(0, Math.min(m, v));
        const px = throwX.value - put(throwX.value, w), py = throwY.value - put(throwY.value, h), hard = container?.soft ? 0.3 : 1;
        x = put(throwX.value, w) + px * hard; y = put(throwY.value, h) + py * hard;
        pinned = container?.soft ? Qt.point(px * 0.7, py * 0.7) : Qt.point(0, 0);
    }
    SSheetMotion { id: throwX; response: 0.5; dampingFraction: 0.72; onValueChanged: root.place() }
    SSheetMotion { id: throwY; response: 0.5; dampingFraction: 0.72; onValueChanged: root.place() }
}
