import QtQuick

/**
 * A spring that takes the speed of the finger: `go(target, velocity)`. Behavior with SSpring cannot start with a speed,
 * so swipes and drops use this one. Reads and writes `value`; runs only while it moves.
 */
FrameAnimation {
    id: root
    property real value: 0
    property real target: 0
    property real velocity: 0 // px/s
    property real response: 0.35
    property real dampingFraction: 0.86
    property real epsilon: 0.3
    signal settled
    function go(to: real, speed: real): void {
        target = to;
        velocity = Theme.reduceMotion ? 0 : speed;
        running = true;
    }
    function hold(at: real): void { running = false; velocity = 0; value = at; target = at; }
    running: false
    onTriggered: {
        const w = 2 * Math.PI / (Theme.reduceMotion ? 0.12 : Math.max(0.05, response * Theme.springPace)), z = Theme.reduceMotion ? 1 : Theme.springDamping(dampingFraction);
        const steps = 8, dt = Math.min(frameTime, 0.034) / Theme.slow / steps;
        let x = value, v = velocity;
        for (let i = 0; i < steps; i++) {
            v += (w * w * (target - x) - 2 * z * w * v) * dt;
            x += v * dt;
        }
        velocity = v;
        if (Math.abs(target - x) < epsilon && Math.abs(v) < 8) {
            running = false;
            velocity = 0;
            value = target;
            settled();
        } else value = x;
    }
}
