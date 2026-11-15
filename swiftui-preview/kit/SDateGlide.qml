import QtQuick

/**
 * A spring that can take over a drag with the speed of the release. SSpring cannot: Behavior always starts from rest.
 * grab() while the pointer holds it, then go(target, speed). A new go() redirects it and keeps the speed.
 */
QtObject {
    id: root
    property real value: 0
    property real target: 0
    property real speed: 0 // Units per second
    property real response: 0.38
    property real dampingFraction: 1
    property real epsilon: 0.001
    readonly property bool moving: ticker.running
    signal jumped // Reduce motion: the value changed at once, fade the content in

    function grab(): void { ticker.running = false; speed = 0; }
    function set(to: real): void { grab(); target = to; value = to; }
    function go(to: real, startSpeed: var): void {
        target = to;
        if (startSpeed !== undefined) speed = startSpeed;
        if (!Theme.reduceMotion) { ticker.running = true; return; }
        const far = Math.abs(value - to) > epsilon;
        set(to);
        if (far) jumped();
    }
    readonly property FrameAnimation ticker: FrameAnimation {
        onTriggered: {
            const time = Math.min(frameTime, 0.05) / Theme.slow, steps = Math.max(1, Math.ceil(time * 480)), dt = time / steps;
            const omega = 2 * Math.PI / Math.max(0.05, root.response * Theme.springPace), damping = Theme.springDamping(root.dampingFraction);
            let x = root.value - root.target, v = root.speed;
            for (let i = 0; i < steps; i++) { v += (-omega * omega * x - 2 * damping * omega * v) * dt; x += v * dt; }
            const rest = Math.abs(x) < root.epsilon && Math.abs(v) < root.epsilon * 20;
            root.speed = rest ? 0 : v;
            root.value = rest ? root.target : root.target + x;
            if (rest) running = false;
        }
    }
}
