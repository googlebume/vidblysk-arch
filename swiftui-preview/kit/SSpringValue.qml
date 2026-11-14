import QtQuick
import "SAnimMath.js" as Anim

/**
 * A number on an exact spring. Set `target` and read `value`; a new target keeps the speed, whatever the frame rate.
 * Pace: `response` and `dampingFraction`, or `duration` and `bounce`, or `preset`: smooth, snappy, bouncy, interactiveSpring.
 * During a drag call `track(x)`, at the end `animateTo(target, velocity)`. Sleeps at rest.
 */
QtObject {
    id: root
    property real target: 0
    property real value: 0 // Read only
    property real velocity: 0 // Per second. Read only
    property string preset: "smooth"
    property real duration: ({ interactiveSpring: 0.15 })[preset] ?? 0.5
    property real bounce: ({ snappy: 0.15, bouncy: 0.3, interactiveSpring: 0.14 })[preset] ?? 0 // -1 flat, 0 smooth, 1 never stops
    property real response: duration
    property real dampingFraction: Anim.dampingFor(bounce)
    property real epsilon: 0 // What cannot be seen. 0: from the length of the way
    readonly property bool running: clock.running
    readonly property real pace: (Theme.reduceMotion ? Math.min(0.12, response) : Math.max(0.01, response * Theme.springPace)) * Theme.slow
    readonly property real damping: Theme.reduceMotion ? Math.max(1, dampingFraction) : Theme.springDamping(dampingFraction)
    signal completed // .logicallyComplete: the pace has passed, it looks done
    signal settled // .removed: it stands still

    property bool ready: false
    property real limit: 0.05
    property real age: 0
    property bool told: true

    function start(): void {
        if (!ready) { value = target; return; }
        const way = Anim.springEnergy(value - target, velocity, pace);
        limit = epsilon > 0 ? epsilon : Math.min(0.05, way * 0.001);
        age = 0;
        told = false;
        if (way > 0) clock.start(); else finish();
    }
    function animateTo(goal: real, speed: real): void {
        if (!isNaN(speed)) velocity = speed / Theme.slow; // In slow motion the hand is slow too
        if (target === goal) start(); else target = goal;
    }
    /** Straight to the target, which may be a binding: `jump` and `track` replace it */
    function skip(): void { value = target; velocity = 0; told = true; clock.stop(); }
    /** Without animation */
    function jump(to: real): void { track(to); velocity = 0; }
    /** Follows a finger: no spring in between */
    function track(to: real): void {
        ready = false; target = to; value = to; ready = true;
        told = true;
        clock.stop();
    }
    /** Grabbed in flight: stays where it is */
    function hold(): void { jump(value); }
    function advance(seconds: real): void {
        const next = Anim.springStep(value - target, velocity, seconds, pace, damping);
        velocity = next[1];
        age += seconds;
        const rest = Anim.springEnergy(next[0], next[1], pace) < limit;
        value = rest ? target : target + next[0];
        if (rest) finish(); else if (!told && age >= pace) { told = true; completed(); }
    }
    function finish(): void {
        clock.stop();
        value = target;
        velocity = 0;
        const late = !told;
        told = true;
        if (late) completed();
        settled();
    }
    onTargetChanged: start()
    Component.onCompleted: { value = target; ready = true; }
    readonly property FrameAnimation clock: FrameAnimation { onTriggered: root.advance(Math.min(0.25, frameTime)) }
}
