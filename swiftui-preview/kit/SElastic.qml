import QtQuick
import "SAnimMath.js" as Anim

/**
 * A thing on a rubber band. Pulled, it follows the pointer with growing resistance and gets longer that way and thinner across, so its
 * area stays. Let go, it flies back with the speed of the hand and wobbles. `magnetic`: leans to a pointer that comes near.
 * On a shared surface: `hull` (SGlass, SHull) goes along with it, `within` (any item) stops it at the edge. Never across.
 *   SElastic { magnetic: true; SButton { … } }
 */
Item {
    id: root
    default property alias content: body.data
    property bool pulls: true
    property bool magnetic: false
    property real field: 70 // How near is near, px
    property real reach: 120 // It can never get so far
    property real softness: 1 // Of the stretch
    property real response: 0.42
    property real dampingFraction: 0.34
    property real radius: Math.min(width, height) / 2 // Of the outline, for the hull
    property Item hull: null
    property real gap: 4 // Between it and the edge of the hull
    property Item within: null
    property Item ground: null // The hull of the group, told by it
    readonly property alias held: drag.active
    readonly property bool near: aura.item?.hovered ?? false
    readonly property real offsetX: ox.value
    readonly property real offsetY: oy.value
    readonly property bool moving: ox.running || oy.running
    signal pulled // While the hand moves it
    signal released(real vx, real vy)
    implicitWidth: body.childrenRect.width
    implicitHeight: body.childrenRect.height
    z: held ? 1 : 0

    // How it is stretched: along the offset and along the speed, as one tensor, so the axis turns without a jump
    readonly property var strain: {
        if (Theme.reduceMotion) return [0, 0];
        const part = (x, y, k) => { const l = Math.hypot(x, y); return l < 1e-6 ? [0, 0] : [k * (x * x - y * y) / l, k * 2 * x * y / l]; };
        const a = part(ox.value, oy.value, 0.0055 * softness), b = part(ox.velocity * Theme.slow, oy.velocity * Theme.slow, 0.00030 * softness);
        const x = a[0] + b[0], y = a[1] + b[1], size = Math.hypot(x, y), soft = Math.tanh(size / 0.42) * 0.42;
        return size < 1e-6 ? [0, 0] : [x / size * soft, y / size * soft];
    }
    readonly property real stretch: Math.hypot(strain[0], strain[1])

    function room(): var { // To the edges of `within`: left, right, top, bottom
        const surface = within ?? hull ?? root.ground, more = within ? 2 : gap - 24; // A hull gives way, but only so far: the thing stays a part of it
        if (!surface) return [reach, reach, reach, reach];
        const p = root.mapToItem(surface, 0, 0);
        return [p.x - more, surface.width - p.x - width - more, p.y - more, surface.height - p.y - height - more].map(v => Math.max(0, Math.min(reach, v)));
    }
    function soften(v: real, low: real, high: real): real { return v < 0 ? (low > 0 ? -low * Math.tanh(-v * 0.75 / low) : 0) : high > 0 ? high * Math.tanh(v * 0.75 / high) : 0; }
    /** Pulls it by so much, as if by a hand. The spring of `slow` seconds lies between */
    function lean(dx: real, dy: real, slow: real): void {
        const r = room();
        for (const s of [ox, oy]) { s.response = slow; s.dampingFraction = 0.8; }
        ox.target = Theme.reduceMotion ? 0 : soften(dx, r[0], r[1]);
        oy.target = Theme.reduceMotion ? 0 : soften(dy, r[2], r[3]);
    }
    function letGo(vx: real, vy: real): void {
        for (const s of [ox, oy]) { s.response = response; s.dampingFraction = dampingFraction; }
        if (Theme.reduceMotion) { ox.jump(0); oy.jump(0); return; }
        ox.animateTo(0, vx);
        oy.animateTo(0, vy);
    }
    /** A push out of nowhere: a sign that something is wrong or new */
    function nudge(vx: real, vy: real): void { letGo(vx, vy); }

    SSpringValue { id: ox; epsilon: 0.08; onValueChanged: root.tellHull() }
    SSpringValue { id: oy; epsilon: 0.08; onValueChanged: root.tellHull() }
    function tellHull(): void {
        if (!hull?.pull) return;
        const box = outlineIn(hull);
        hull.pull(0, box, Math.min(radius, box.width / 2 - gap, box.height / 2 - gap) + gap);
    }
    /** Its present outline with the gap round it. Empty at rest */
    function outlineIn(surface: Item): rect {
        if (!moving && !held && Math.abs(ox.value) + Math.abs(oy.value) < 0.1) return Qt.rect(0, 0, 0, 0);
        const wide = width * (1 + strain[0]), high = height * (1 - strain[0]), p = root.mapToItem(surface, (width - wide) / 2 + ox.value, (height - high) / 2 + oy.value);
        return Qt.rect(p.x - gap, p.y - gap, wide + gap * 2, high + gap * 2);
    }
    onMovingChanged: tellHull()

    Item {
        id: body
        width: root.width; height: root.height
        transform: Matrix4x4 {
            matrix: {
                const cx = root.width / 2, cy = root.height / 2, x = root.strain[0], y = root.strain[1];
                // exp of the tensor: the determinant is exactly 1, the area does not change
                const l = root.stretch, c = Math.cosh(l), s = l > 1e-6 ? Math.sinh(l) / l : 1;
                const xx = c + s * x, xy = s * y, yy = c - s * x;
                return Qt.matrix4x4(xx, xy, 0, cx - xx * cx - xy * cy + ox.value, xy, yy, 0, cy - xy * cx - yy * cy + oy.value, 0, 0, 1, 0, 0, 0, 0, 1);
            }
        }
    }
    SDragGesture {
        id: drag
        minimumDistance: 2
        enabled: root.pulls && root.enabled
        cursorShape: active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property point from
        onStarted: from = Qt.point(ox.value, oy.value) // Caught in flight: goes on from there
        // The hand is never followed slower, whatever the pace of the springs
        onChanged: { root.lean(from.x + translation.x, from.y + translation.y, 0.1 / Math.max(0.1, Theme.springPace)); root.pulled(); }
        onEnded: { root.letGo(velocity.x * 0.6, velocity.y * 0.6); root.released(velocity.x * 0.6, velocity.y * 0.6); }
    }
    Loader { // A wider place that feels the pointer and lets every click through
        id: aura
        active: root.magnetic && root.enabled && !Theme.reduceMotion
        anchors.fill: parent
        anchors.margins: -root.field
        sourceComponent: Item {
            readonly property alias hovered: hover.hovered
            HoverHandler {
                id: hover
                onPointChanged: {
                    if (drag.active || !hovered) return;
                    const dx = point.position.x - parent.width / 2, dy = point.position.y - parent.height / 2;
                    const far = Math.hypot(Math.max(0, Math.abs(dx) - root.width / 2), Math.max(0, Math.abs(dy) - root.height / 2)), k = Math.max(0, 1 - far / root.field);
                    root.lean(dx * 0.42 * k * (2 - k), dy * 0.42 * k * (2 - k), 0.22);
                }
                onHoveredChanged: if (!hovered && !drag.active) root.letGo(NaN, NaN)
            }
        }
    }
}
