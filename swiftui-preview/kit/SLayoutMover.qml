import QtQuick

/** Brings items to their frames with springs, all on one clock. A new frame in the middle of the way keeps the speed. The first frame of an item is at once. */
QtObject {
    id: root
    property bool animated: true
    property real response: 0.42
    property real dampingFraction: 0.86
    property var going: [] // [{ item, now: [x, y, w, h], to: […], speed: […] }]
    property bool moving: false
    function move(item: Item, x: real, y: real, w: real, h: real): void { // w or h below 0: the item keeps its own
        let one = going.find(g => g.item === item);
        const to = [x, y, w, h];
        if (!one) { one = { item, now: to.slice(), to, speed: [0, 0, 0, 0] }; going.push(one); return apply(one); }
        if (one.to.every((v, i) => v === to[i])) return;
        for (let i = 2; i < 4; i++) if (to[i] < 0 || one.now[i] < 0) one.now[i] = to[i];
        one.to = to;
        if (!animated || Theme.reduceMotion) { one.now = to.slice(); one.speed = [0, 0, 0, 0]; apply(one); }
        else moving = true;
    }
    function forget(items: var): void { going = going.filter(g => g.item && items.includes(g.item)); }
    function apply(one: var): void {
        const i = one.item, n = one.now;
        i.x = n[0]; i.y = n[1];
        if (n[2] >= 0) i.width = n[2];
        if (n[3] >= 0) i.height = n[3];
    }
    function step(dt: real): void {
        const w = 2 * Math.PI / Math.max(0.05, response * Theme.springPace), z = Math.min(1, Theme.springDamping(dampingFraction)), d = w * Math.sqrt(Math.max(1e-6, 1 - z * z)), e = Math.exp(-z * w * dt), c = Math.cos(d * dt), s = Math.sin(d * dt);
        let busy = false;
        for (const one of going) {
            if (!one.item) continue;
            let own = false;
            for (let i = 0; i < 4; i++) {
                const far = one.now[i] - one.to[i], v = one.speed[i];
                if (far === 0 && v === 0) continue;
                const b = (v + z * w * far) / d, left = e * (far * c + b * s);
                one.speed[i] = e * ((d * b - z * w * far) * c - (z * w * b + d * far) * s);
                if (Math.abs(left) < 0.1 && Math.abs(one.speed[i]) < 3) { one.now[i] = one.to[i]; one.speed[i] = 0; }
                else one.now[i] = one.to[i] + left;
                own = true;
            }
            if (own) { apply(one); busy = true; }
        }
        if (!busy) moving = false;
    }
    readonly property FrameAnimation clock: FrameAnimation { running: root.moving; onTriggered: root.step(Math.min(frameTime, 0.05) / Theme.slow) }
}
