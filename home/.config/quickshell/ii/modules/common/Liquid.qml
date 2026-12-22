pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

/**
 * Liquid Glass response to a press: the control swells, stretches after the pointer, lights up under it and springs back.
 * There is one pointer, so two shared slots serve every control: idle controls cost nothing, and nothing runs at rest.
 * The light keeps to the shape of the background, and the control never grows over a neighbour or out of the surface it is on.
 *   onPressed: Liquid.press(item, x, y)    onPositionChanged: Liquid.move(item, x, y)    onReleased/onCanceled: Liquid.release(item)
 */
Singleton {
    id: root

    function press(item: Item, x: real, y: real): void {
        if (!Appearance.apple || !item || !Appearance.appleOptions.motion.liquidPress) return;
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
    function slotOf(item: Item): var {
        return !item ? null : first.item === item ? first : second.item === item ? second : null;
    }
    // Resists more the further it is pulled
    function rubber(distance: real, limit: real): real {
        return distance * limit / (limit + Math.abs(distance));
    }

    function isSurface(item: Item): bool {
        return item.clip || (item.color?.a ?? 0) > 0.02 || (item.background?.color?.a ?? 0) > 0.02;
    }
    // Free space on each side, px: up to the nearest neighbour or the edge of the surface under the item
    function roomAround(item: Item): var {
        const room = [1e3, 1e3, 1e3, 1e3]; // left, right, top, bottom
        const inside = (outer, r) => {
            room[0] = Math.min(room[0], r.x - outer.x);
            room[1] = Math.min(room[1], outer.x + outer.width - r.x - r.width);
            room[2] = Math.min(room[2], r.y - outer.y);
            room[3] = Math.min(room[3], outer.y + outer.height - r.y - r.height);
        };
        for (let at = item; at.parent; at = at.parent) {
            const parent = at.parent, r = item.mapToItem(parent, 0, 0, item.width, item.height);
            for (const other of parent.children) {
                if (other === at || !other.visible || other.opacity < 0.05 || other.width < 1 || other.height < 1) continue;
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
            if (isSurface(parent) || !parent.parent) inside(Qt.rect(0, 0, parent.width, parent.height), r);
        }
        return room.map(gap => Math.max(0, gap - 1));
    }

    readonly property LiquidBridge knobBridge: LiquidBridge {} // Of a held slider or switch, see LiquidKnob.qml
    Slot { id: first }
    Slot { id: second }

    component Slot: QtObject {
        id: slot
        property Item item: null
        property bool held: false
        property Item surface: null // What is seen of the item
        property var room: [0, 0, 0, 0]
        property point origin
        property point pointer
        // Current value and speed: how far each edge has moved out (left, right, top, bottom, px), light
        property var now: [0, 0, 0, 0, 0]
        property var speed: [0, 0, 0, 0, 0]

        function attach(target: Item, x: real, y: real): void {
            if (item !== target) {
                detach();
                item = target;
                surface = target.background ?? target;
                light.parent = target;
                target.transform = [stretch, shift];
            }
            room = root.roomAround(target);
            origin = pointer = Qt.point(x, y);
            light.wave = 0;
            held = true;
            bridge.open(target, surface, light);
            clock.running = true;
        }
        function detach(): void {
            clock.running = false;
            bridge.close();
            if (item) item.transform = [];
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
            const out = room.map((free, i) => Math.min(now[i], free)); // The bounce has to fit as well
            stretch.xScale = 1 + (out[0] + out[1]) / w;
            stretch.yScale = 1 + (out[2] + out[3]) / h;
            shift.x = (out[1] - out[0]) / 2;
            shift.y = (out[3] - out[2]) / 2;
            light.amount = Math.max(0, now[4]);
            if (item && bridge.bodies.length > 0) {
                bridge.update(surface.mapToItem(bridge.ground, 0, 0, surface.width, surface.height), bridge.cornerOf(surface),
                    surface.color ?? "transparent", item.mapToItem(bridge.ground, pointer.x, pointer.y), now[4]);
            }
        }

        readonly property LiquidBridge bridge: LiquidBridge {}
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
            readonly property real flow: Appearance.liquidGlass ? 1 : 0
            property real dark: Appearance.m3colors.darkmode ? 1 : 0
            readonly property size size: Qt.size(width, height)
            readonly property bool inset: slot.surface !== slot.item && slot.surface !== null
            readonly property point point: Qt.point(slot.pointer.x - x, slot.pointer.y - y)
            x: inset ? slot.surface.x : 0
            y: inset ? slot.surface.y : 0
            width: slot.surface?.width ?? 0
            height: slot.surface?.height ?? 0
            z: -0.5 // Over the background of a control, under its label
            visible: amount > 0.004
            fragmentShader: Quickshell.shellPath("assets/shaders/liquidPress.frag.qsb")
        }
        readonly property FrameAnimation clock: FrameAnimation {
            onTriggered: {
                if (!slot.item) return slot.detach();
                const still = Appearance.reduceMotion || slot.item.width > 280; // A whole row only lights up
                const w = slot.item.width, h = slot.item.height;
                const dx = root.rubber(slot.pointer.x - slot.origin.x, Math.min(14, w * 0.3)), dy = root.rubber(slot.pointer.y - slot.origin.y, Math.min(14, h * 0.18));
                const swell = Math.min(2.5, h * 0.07), thinX = Math.abs(dy) * 0.22, thinY = Math.abs(dx) * 0.22;
                let goal = [0, 0, 0, 0, slot.held ? 1 : 0];
                if (slot.held && !still) {
                    goal = [swell + Math.max(-dx * 1.1, -dx * 0.1) - thinX, swell + Math.max(dx * 1.1, dx * 0.1) - thinX,
                        swell + Math.max(-dy * 1.1, -dy * 0.1) - thinY, swell + Math.max(dy * 1.1, dy * 0.1) - thinY, 1];
                    // No room to grow: gives way under the finger instead
                    goal = goal.map((v, i) => i === 4 ? v : slot.room[i] < 1 ? Math.min(v, -Math.min(1.5, h * 0.04)) : Math.min(v, slot.room[i]));
                }
                // Follows the finger closely, lets go with a bounce
                const stiffness = slot.held ? 620 : 420, damping = slot.held ? 34 : 17;
                let moving = false;
                const total = Math.min(frameTime, 0.05) * Appearance.motionSpeed, steps = Math.max(1, Math.ceil(total / 0.006)), dt = total / steps;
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
