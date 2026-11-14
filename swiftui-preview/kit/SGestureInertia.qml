import QtQuick
import "SAnimMath.js" as Anim

/**
 * A number that coasts after a throw, like a scroll view: `track(x)` during the drag, `throwAt(velocity)` at the end.
 * Past `low` or `high` it gives way softly, and the speed goes over into a spring that brings it back.
 */
QtObject {
    id: root
    property real value: 0 // Read only
    property real velocity: 0
    property real low: -Infinity
    property real high: Infinity
    property real decelerationRate: 0.998
    property real reach: 200 // Length of the container, for the resistance
    readonly property bool running: clock.running || back.running
    signal settled

    function jump(to: real): void { stop(); value = to; }
    function stop(): void { clock.stop(); back.hold(); velocity = 0; }
    function track(to: real): void { stop(); value = Anim.rubberClamp(to, low, high, reach); }
    function throwAt(speed: real): void {
        if (value < low || value > high) { rebound(speed); return; }
        if (Theme.reduceMotion || Math.abs(speed) < 5) { velocity = 0; settled(); return; }
        velocity = speed / Theme.slow;
        clock.start();
    }
    function rebound(speed: real): void {
        clock.stop();
        back.jump(value);
        back.animateTo(Anim.clamp(value, low, high), speed);
    }
    readonly property SSpringValue back: SSpringValue {
        response: 0.45
        onValueChanged: if (running) root.value = value
        onSettled: { root.value = value; root.velocity = 0; root.settled(); }
    }
    readonly property FrameAnimation clock: FrameAnimation {
        onTriggered: {
            const k = -1000 * Math.log(root.decelerationRate) / Theme.slow, fade = Math.exp(-k * Math.min(0.25, frameTime)); // Exact, for any frame rate
            root.value += root.velocity / k * (1 - fade);
            root.velocity *= fade;
            if (root.value < root.low || root.value > root.high) root.rebound(root.velocity * Theme.slow);
            else if (Math.abs(root.velocity) < 4) { root.velocity = 0; stop(); root.settled(); }
        }
    }
}
