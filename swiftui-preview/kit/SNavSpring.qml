import QtQuick

/**
 * A spring with its own clock, for movement that takes over the speed of the finger: `go(to, velocity)`.
 * Exact solution of the spring, so a slow frame does not shake it. Everything that only follows a state uses SSpring.
 */
QtObject {
    id: root
    property real value: 0
    property real target: value
    property real velocity: 0 // Units per second
    property real response: 0.4
    property real dampingFraction: 1
    property real epsilon: 0.001 // About 1/1000 of the range
    property real fade: 1 // With reduceMotion the value jumps and this runs from 0 to 1. Bind opacity to it
    readonly property bool running: clock.running
    signal settled

    function go(to: real, speed: var): void {
        target = to;
        if (speed !== undefined) velocity = speed;
        if (Theme.reduceMotion) {
            const moved = Math.abs(value - to) > epsilon;
            jump(to);
            if (moved) fader.restart();
            settled();
        } else if (Math.abs(value - to) > epsilon || Math.abs(velocity) > epsilon * 10) clock.start();
        else { jump(to); settled(); }
    }
    function jump(to: real): void { clock.stop(); velocity = 0; target = to; value = to; }
    function hold(): void { clock.stop(); velocity = 0; target = value; } // The finger caught it

    /** One step: [distance to the target, speed] after `dt` seconds */
    function solve(distance: real, speed: real, dt: real, response: real, damping: real): var {
        const w = 2 * Math.PI / Math.max(0.05, response);
        if (damping >= 1) {
            const c = speed + w * distance, e = Math.exp(-w * dt);
            return [(distance + c * dt) * e, (speed - w * c * dt) * e];
        }
        const d = w * Math.sqrt(1 - damping * damping), z = damping * w, e = Math.exp(-z * dt);
        const c = (speed + z * distance) / d, cos = Math.cos(d * dt), sin = Math.sin(d * dt);
        return [e * (distance * cos + c * sin), e * ((d * c - z * distance) * cos - (z * c + d * distance) * sin)];
    }
    readonly property FrameAnimation clock: FrameAnimation {
        onTriggered: {
            const [distance, speed] = root.solve(root.value - root.target, root.velocity, Math.min(frameTime, 0.05) / Theme.slow, root.response * Theme.springPace, Theme.springDamping(root.dampingFraction));
            root.velocity = speed;
            root.value = root.target + distance;
            if (Math.abs(distance) < root.epsilon && Math.abs(speed) < root.epsilon * 20) { root.jump(root.target); root.settled(); }
        }
    }
    readonly property NumberAnimation fader: NumberAnimation { target: root; property: "fade"; from: 0; to: 1; duration: Theme.duration(150) }
}
