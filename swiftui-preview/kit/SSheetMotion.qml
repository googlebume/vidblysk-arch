import QtQuick

/**
 * A spring for things that are thrown: takes the speed of the release, which SpringAnimation cannot.
 * While dragging call `track(position)`, then `animateTo(place, velocity())`. `value` is the position.
 */
QtObject {
    id: root
    property real value: 0
    property real target: 0
    property real response: 0.4
    property real dampingFraction: 0.85
    property real speed: 0 // px/s, of the running movement
    readonly property bool running: clock.running
    property var history: []
    property real from
    property real push
    property real time
    signal settled

    function snap(v: real): void { clock.stop(); target = v; value = v; speed = 0; history = []; }
    function track(v: real): void {
        clock.stop();
        const now = Date.now();
        history = history.filter(p => now - p[0] < 90).concat([[now, v]]);
        value = v; target = v;
    }
    /** Speed of the last 90 ms. 0 when the pointer rested before the release */
    function velocity(): real {
        const h = history.filter(p => Date.now() - p[0] < 90);
        if (h.length < 2) return 0;
        const span = h[h.length - 1][0] - h[0][0];
        return span < 8 ? 0 : Math.max(-6000, Math.min(6000, (h[h.length - 1][1] - h[0][1]) / span * 1000));
    }
    /** Where the thing would stop by itself */
    function projected(): real { return value + velocity() / 1000 * 0.99 / (1 - 0.99); }
    function animateTo(v: real, startSpeed: var): void {
        const s = startSpeed ?? (clock.running ? speed : 0); // Redirected on the way: keeps its speed
        target = v; from = value - v; push = Theme.reduceMotion ? 0 : s; time = 0; history = [];
        if (Math.abs(from) < 0.05 && Math.abs(push) < 1) { value = v; clock.stop(); settled(); return; }
        clock.restart();
    }
    /** Soft resistance past an edge: `over` px of the pointer give less and less */
    function rubber(over: real, room: real): real { return over < 0 ? -rubber(-over, room) : over * room * 0.55 / (room + 0.55 * over); }

    property FrameAnimation clock: FrameAnimation {
        onTriggered: {
            root.time += Math.min(frameTime, 0.05) / Theme.slow;
            const t = root.time, z = Theme.reduceMotion ? 1 : Math.min(1, Theme.springDamping(root.dampingFraction));
            const w = 2 * Math.PI / (Theme.reduceMotion ? 0.12 : Math.max(0.01, root.response * Theme.springPace)), a = root.from, fade = Math.exp(-z * w * t);
            let y, v;
            if (z >= 0.999) {
                const b = root.push + w * a;
                y = fade * (a + b * t); v = fade * (b - w * (a + b * t));
            } else {
                const d = w * Math.sqrt(1 - z * z), b = (root.push + z * w * a) / d, c = Math.cos(d * t), s = Math.sin(d * t);
                y = fade * (a * c + b * s); v = fade * ((b * d - z * w * a) * c - (a * d + z * w * b) * s);
            }
            root.speed = v;
            if (Math.abs(y) < 0.1 && Math.abs(v) < 4) { root.value = root.target; root.speed = 0; stop(); root.settled(); }
            else root.value = root.target + y;
        }
    }
}
