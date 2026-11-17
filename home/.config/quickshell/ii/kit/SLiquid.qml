pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick

/**
 * Liquid Glass response to a press: the control swells, stretches after the pointer, lights up under it and springs back.
 * There is one pointer, so two shared slots serve every control: idle controls cost nothing, and nothing runs at rest.
 * A control with a `hull` lies on a surface shared with others: the surface stretches with it and nothing leaves the outline.
 * The light keeps to the shape of the background, and the control never grows over a neighbour or out of the surface it is on.
 * In a card of a popup (SAlert, SPopover, SSheet, SPanel) it softly runs into the outline of the card, together with its focus ring.
 * Such a card says `readonly property real liquidWall: <its corner radius>`.
 *   SControl calls press, move and release by itself for every control that has a `plate`.
 * Ported from the shell: modules/common/Liquid.qml, with a stronger pull and more swing
 */
Item {
    id: root

    function press(item: Item, x: real, y: real): void {
        if (!item || !Theme.liquid) return;
        const slot = first.item === item ? first : second.item === item ? second : !first.item ? first : !second.item ? second : first.held ? second : first;
        slot.attach(item, x, y);
    }
    function move(item: Item, x: real, y: real): void {
        const slot = slotOf(item);
        if (slot?.held) slot.pointer = Qt.point(x, y);
    }
    function release(item: Item): void {
        const slot = slotOf(item);
        if (slot) slot.held = false;
    }
    /** A drop has come back into the control: it swells and swings, as if hit from inside. dx, dy: where it came from, -1…1 */
    function pulse(item: Item, dx: real, dy: real): void {
        if (!item || !Theme.liquidGlass || !item.visible || slotOf(item)) return;
        press(item, item.width / 2, item.height / 2);
        const slot = slotOf(item);
        if (!slot) return;
        const push = Math.min(130, item.height * 3.4);
        slot.held = false;
        slot.speed = [push * (1 - (dx || 0)), push * (1 + (dx || 0)), push * (1 - (dy || 0)), push * (1 + (dy || 0)), 6];
    }
    function slotOf(item: Item): var {
        return !item ? null : first.item === item ? first : second.item === item ? second : null;
    }
    // Resists more the further it is pulled
    function rubber(distance: real, limit: real): real {
        return distance * limit / (limit + Math.abs(distance));
    }

    function isSurface(item: Item): bool {
        return item.clip || (item.color?.a ?? 0) > 0.02 || (item.plate?.color?.a ?? 0) > 0.02;
    }
    function holds(outer: Item, inner: Item): bool { for (let at = inner; at; at = at.parent) if (at === outer) return true; return false; }
    // Free space on each side, px: up to the nearest neighbour or the edge of the surface under the item.
    // The edge of a hull is no limit, it gives way
    function roomAround(item: Item): var {
        const room = [1e3, 1e3, 1e3, 1e3], hull = item.hull ?? null; // left, right, top, bottom
        const inside = (outer, r) => {
            room[0] = Math.min(room[0], r.x - outer.x);
            room[1] = Math.min(room[1], outer.x + outer.width - r.x - r.width);
            room[2] = Math.min(room[2], r.y - outer.y);
            room[3] = Math.min(room[3], outer.y + outer.height - r.y - r.height);
        };
        for (let at = item; at.parent; at = at.parent) {
            const parent = at.parent, r = item.mapToItem(parent, 0, 0, item.width, item.height);
            for (const other of parent.children) {
                if (other === at || (hull && holds(other, hull)) || !other.visible || other.opacity < 0.05 || other.width < 1 || other.height < 1) continue;
                const left = r.x - other.x - other.width, right = other.x - r.x - r.width;
                const above = r.y - other.y - other.height, below = other.y - r.y - r.height;
                const contains = other.x <= r.x + 0.5 && other.y <= r.y + 0.5 && right + other.width >= -0.5 && below + other.height >= -0.5;
                if (left < -0.5 && right < -0.5 && above < -0.5 && below < -0.5) { // Overlap: only a surface under the item matters
                    if (contains && isSurface(other)) inside(other, r);
                    continue;
                }
                // A diagonal neighbour limits the side where it is further away
                const side = [left, right, above, below].reduce((best, gap, i, all) => gap > all[best] ? i : best, 0);
                room[side] = Math.min(room[side], [left, right, above, below][side]);
            }
            if ((isSurface(parent) && parent !== hull) || !parent.parent) inside(Qt.rect(0, 0, parent.width, parent.height), r);
        }
        return room.map(gap => Math.max(0, gap - 1));
    }

    readonly property real wallGap: 7 // A focus ring, 4 px and a bit more when stretched, and some air
    // Moves freely through the first half of the space, then resists more and more and never gets to its end
    function yieldTo(distance: real, space: real): real {
        const free = space / 2;
        return distance <= free ? distance : free + rubber(distance - free, free);
    }
    // out: how far the edges (left, right, top, bottom) want to go, rest: their distances to the edges of the wall,
    // corner: radius of the plate, round: of the wall. A side that lies outside of the wall by design is free
    function keepInside(out: var, rest: var, corner: real, round: real): var {
        const kept = out.map((v, i) => rest[i] < 0 || v <= 0 ? v : yieldTo(v, Math.max(0, rest[i] - wallGap)));
        const most = round - corner - wallGap;
        if (most <= 0) return kept;
        const result = kept.slice();
        for (const x of [0, 1]) for (const y of [2, 3]) {
            if (rest[x] < 0 || rest[y] < 0) continue;
            // From the center of the round corner of the wall to that of the plate, 1: they touch. The square of what the two sides allow is pressed into a circle
            const px = Math.min(1, (round - corner - rest[x] + kept[x]) / most), py = Math.min(1, (round - corner - rest[y] + kept[y]) / most);
            if (px <= 0 || py <= 0) continue;
            const part = Math.min(1, (Math.max(0, kept[x]) + Math.max(0, kept[y])) / 4); // Nothing moves at rest
            result[x] = Math.min(result[x], kept[x] - part * most * px * (1 - Math.sqrt(1 - py * py / 2)));
            result[y] = Math.min(result[y], kept[y] - part * most * py * (1 - Math.sqrt(1 - px * px / 2)));
        }
        return result;
    }

    readonly property SLiquidBridge knobBridge: SLiquidBridge {} // Of a held slider or switch, see LiquidKnob.qml
    Slot { id: first; index: 0 }
    Slot { id: second; index: 1 }

    component Slot: QtObject {
        id: slot
        property int index
        property Item item: null
        property Item hull: null
        property real gap: 0 // Between the plate and the edge of the hull at rest. It stays
        property bool held: false
        property Item surface: null // What is seen of the item
        property var room: [0, 0, 0, 0]
        property Item wall: null // The card of a popup it is in
        property var toWall: [0, 0, 0, 0] // From the plate, or from the hull around it, at rest
        property point origin
        property point pointer
        property point lean // Which way the finger pulls, -1…1: glass turns its light and its picture by it
        // Current value and speed: how far each edge has moved out (left, right, top, bottom, px), light
        property var now: [0, 0, 0, 0, 0]
        property var speed: [0, 0, 0, 0, 0]

        function attach(target: Item, x: real, y: real): void {
            if (item !== target) {
                detach();
                item = target;
                surface = target.plate ?? target;
                light.parent = target;
                hull = target.hull?.pulls !== undefined ? target.hull : null;
                if (hull) {
                    const r = surface.mapToItem(hull, 0, 0, surface.width, surface.height);
                    gap = Math.max(0, Math.min(12, r.x, r.y, hull.width - r.x - r.width, hull.height - r.y - r.height));
                }
                wall = bridge.wallOf(target);
                if (wall) {
                    const r = surface.mapToItem(wall, 0, 0, surface.width, surface.height);
                    toWall = [r.x, wall.width - r.x - r.width, r.y, wall.height - r.y - r.height].map(v => v - gap);
                }
                target.transform = [stretch, shift];
            }
            room = root.roomAround(target);
            origin = pointer = Qt.point(x, y);
            light.wave = 0;
            held = true;
            if (!hull) bridge.open(target, surface, light); // No necks between the buttons of one hull
            clock.running = true;
        }
        function tell(pull: var): void { const all = hull.pulls.slice(); all[index] = pull; hull.pulls = all; }
        function detach(): void {
            clock.running = false;
            bridge.close();
            if (item) item.transform = [];
            if (item?.lift !== undefined) item.lift = 0;
            if (hull) tell(null);
            hull = null;
            wall = null;
            gap = 0;
            if (surface?.tilt !== undefined) surface.tilt = Qt.point(0, 0);
            lean = Qt.point(0, 0);
            light.parent = null;
            item = null;
            surface = null;
            held = false;
            now = [0, 0, 0, 0, 0];
            speed = [0, 0, 0, 0, 0];
            apply();
        }
        function apply(): void {
            const w = Math.max(item?.width ?? 1, 1), h = Math.max(item?.height ?? 1, 1);
            let out = room.map((free, i) => Math.min(now[i], free)); // The bounce has to fit as well
            if (wall) out = root.keepInside(out, toWall, bridge.cornerOf(surface) + gap, wall.liquidWall);
            stretch.xScale = 1 + (out[0] + out[1]) / w;
            stretch.yScale = 1 + (out[2] + out[3]) / h;
            shift.x = (out[1] - out[0]) / 2;
            shift.y = (out[3] - out[2]) / 2;
            light.amount = Math.max(0, now[4]);
            if (surface?.tilt !== undefined) surface.tilt = Qt.point(lean.x * light.amount, lean.y * light.amount);
            if (item?.lift !== undefined) item.lift = Math.min(1, light.amount);
            if (hull) {
                const r = surface.mapToItem(hull, 0, 0, surface.width, surface.height), base = surface.radius ?? 0; // The real place, with the swing
                const corner = Math.min(surface.topLeftRadius ?? base, surface.topRightRadius ?? base, surface.bottomLeftRadius ?? base, surface.bottomRightRadius ?? base);
                const thin = Math.min(1, r.width / Math.max(1, surface.width), r.height / Math.max(1, surface.height)); // Corners of a stretched plate are ovals: never rounder than they are
                tell({ box: Qt.rect(r.x - gap, r.y - gap, r.width + gap * 2, r.height + gap * 2), radius: corner * thin + gap });
            }
            if (item && bridge.bodies.length > 0) {
                bridge.update(surface.mapToItem(bridge.ground, 0, 0, surface.width, surface.height), bridge.cornerOf(surface),
                    surface.color ?? "transparent", item.mapToItem(bridge.ground, pointer.x, pointer.y), now[4]);
            }
        }

        readonly property SLiquidBridge bridge: SLiquidBridge {}
        readonly property Connections gone: Connections {
            target: slot.item
            function onVisibleChanged() { if (!slot.item.visible) slot.detach(); }
        }
        readonly property Scale stretch: Scale {
            origin.x: (slot.item?.width ?? 0) / 2
            origin.y: (slot.item?.height ?? 0) / 2
        }
        readonly property Translate shift: Translate {}
        readonly property ShaderEffect light: ShaderEffect {
            readonly property real radius: slot.surface?.radius ?? 0
            readonly property vector4d corners: Qt.vector4d(slot.surface?.topLeftRadius ?? radius, slot.surface?.topRightRadius ?? radius,
                slot.surface?.bottomRightRadius ?? radius, slot.surface?.bottomLeftRadius ?? radius)
            property real amount: 0
            property real wave: 0
            property real joints: 0 // Set by LiquidBridge while a pressed neighbour flows into this one
            property matrix4x4 boxesA
            property matrix4x4 boxesB
            property matrix4x4 boxesC
            property matrix4x4 infosA
            property matrix4x4 infosB
            property matrix4x4 infosC
            readonly property real flow: Theme.liquidGlass ? 1 : 0
            property real dark: Theme.dark ? 1 : 0
            readonly property color tone: Qt.alpha(slot.item?.pressColor ?? "transparent", slot.item?.pressStrength ?? 0) // Of what the action does
            readonly property size size: Qt.size(width, height)
            readonly property bool inset: slot.surface !== slot.item && slot.surface !== null
            readonly property point point: Qt.point(slot.pointer.x - x, slot.pointer.y - y)
            x: inset ? slot.surface.x : 0
            y: inset ? slot.surface.y : 0
            width: slot.surface?.width ?? 0
            height: slot.surface?.height ?? 0
            z: -0.5 // Over the background of a control, under its label
            visible: amount > 0.004
            fragmentShader: Qt.resolvedUrl("../shaders/liquidPress.frag.qsb")
        }
        readonly property FrameAnimation clock: FrameAnimation {
            onTriggered: {
                if (!slot.item) return slot.detach();
                const still = Theme.reduceMotion || slot.item.width > 280; // A whole row only lights up
                const w = slot.item.width, h = slot.item.height;
                const limitX = Math.min(20, w * 0.3), limitY = Math.min(16, h * 0.3);
                const dx = root.rubber(slot.pointer.x - slot.origin.x, limitX) * Theme.pressStretch, dy = root.rubber(slot.pointer.y - slot.origin.y, limitY) * Theme.pressStretch;
                const swell = Math.min(3.5, h * 0.085) * Theme.pressSwell, thinX = Math.abs(dy) * 0.24, thinY = Math.abs(dx) * 0.24;
                // Let go it keeps its volume: what is still too long is too thin, so it wobbles and does not just shrink
                const long_ = (slot.now[0] + slot.now[1]) * 0.16, tall = (slot.now[2] + slot.now[3]) * 0.16;
                let goal = [-tall, -tall, -long_, -long_, slot.held ? 1 : 0];
                if (slot.held && !still) slot.lean = Qt.point(root.rubber((slot.pointer.x - w / 2) / w, 1), root.rubber((slot.pointer.y - h / 2) / h, 1));
                if (slot.held && !still) {
                    goal = [swell + Math.max(-dx * 1.1, -dx * 0.1) - thinX, swell + Math.max(dx * 1.1, dx * 0.1) - thinX,
                        swell + Math.max(-dy * 1.1, -dy * 0.1) - thinY, swell + Math.max(dy * 1.1, dy * 0.1) - thinY, 1];
                    // No room to grow: gives way under the finger instead
                    goal = goal.map((v, i) => i === 4 ? v : slot.room[i] < 1 ? Math.min(v, -Math.min(1.5, h * 0.04)) : Math.min(v, slot.room[i]));
                }
                // Follows the finger closely, lets go with a bounce
                const stiffness = slot.held ? 620 : 420, damping = slot.held ? 30 : Math.max(5, 41 - 27 * Theme.pressBounce); // 41 is the least without a swing
                let moving = false;
                const total = Math.min(frameTime, 0.05) / Theme.slow, steps = Math.max(1, Math.ceil(total / 0.006)), dt = total / steps;
                const now = slot.now.slice(), speed = slot.speed.slice();
                for (let i = 0; i < 5; i++) {
                    const light = i === 4;
                    for (let s = 0; s < steps; s++) {
                        speed[i] += ((goal[i] - now[i]) * (light ? 300 : stiffness) - speed[i] * (light ? 35 : damping)) * dt;
                        now[i] += speed[i] * dt;
                    }
                    if (Math.abs(goal[i] - now[i]) > (light ? 0.004 : 0.03) || Math.abs(speed[i]) > (light ? 0.05 : 0.5)) moving = true;
                }
                if (light.flow > 0 && light.wave < 400) {
                    light.wave += total * 260;
                    if (slot.held) moving = true;
                }
                slot.now = now;
                slot.speed = speed;
                slot.apply();
                if (!moving && !slot.held) slot.detach();
            }
        }
    }
}
