import QtQuick
import "SAnimMath.js" as Anim

/**
 * Animatable data of a view: a number that moves with any Animation.
 * `animation` is .animation(_:value:). Without it the value moves with Anim.withAnimation(…), and jumps outside of it.
 * Springs take over the speed. Curves cannot, so a new one is added on top of the old one, as in SwiftUI.
 */
QtObject {
    id: root
    property real target: 0
    property var animation: null // Anim.easeInOut(0.4).delay(0.1), or a name: "bouncy"
    property real value: 0 // Read only
    property real velocity: 0 // Read only
    readonly property bool running: clock.running
    signal completed // Not for the ones that repeat forever

    property bool ready: false
    property var parts: [] // { way, anim, age, transaction, told }

    function drop(part: var): void { if (!part.told) { part.told = true; Anim.leave(part.transaction); } }
    function start(before: real): void {
        const t = Anim.transaction();
        let a = t?.disablesAnimations ? null : Anim.resolve(root.animation) ?? t?.animation ?? null;
        if (!ready || !a) { jump(target); return; }
        if (Theme.reduceMotion) a = Anim.smooth(0.12);
        let way = target - before;
        const endless = parts.some(p => p.anim.total === Infinity);
        if (a.spring || endless) { // One spring instead of all: from here, with this speed
            way = target - value;
            const speed = velocity;
            parts.forEach(drop);
            parts = [];
            if (way === 0 && speed === 0) return;
            if (a.spring) a = { duration: a.duration, total: a.total * 1.5, spring: a.spring, speed: speed };
        }
        Anim.enter(t);
        parts.push({ way: way, anim: a, age: 0, transaction: t, told: false });
        clock.start();
    }
    /** Without animation, the target too */
    function set(to: real): void { ready = false; target = to; ready = true; previous = to; jump(to); }
    function jump(to: real): void {
        const old = parts;
        parts = [];
        clock.stop();
        value = to;
        velocity = 0;
        old.forEach(drop);
    }
    function advance(seconds: real): void {
        let left = 0, speed = 0;
        const done = [];
        parts = parts.filter(p => {
            p.age += seconds;
            const a = p.anim;
            const over = p.age >= a.total;
            if (!p.told && (over || (p.transaction?.criteria !== "removed" && p.age >= a.duration))) done.push(p);
            if (over) return false;
            if (a.spring) {
                const s = Anim.springStep(-p.way, a.speed ?? 0, p.age, a.spring[0], a.spring[1]);
                left += s[0]; speed += s[1];
            } else {
                left += p.way * (a.at(p.age) - 1);
                speed += p.way * (a.at(p.age + 0.0005) - a.at(p.age - 0.0005)) / 0.001;
            }
            return true;
        });
        velocity = speed;
        value = target + left;
        const last = parts.length === 0;
        if (last) clock.stop();
        done.forEach(drop); // May start the next animation, so it comes at the end
        if (last) completed();
    }
    property real previous: 0
    onTargetChanged: { const before = previous; previous = target; start(before); }
    Component.onCompleted: { previous = target; value = target; ready = true; }
    readonly property FrameAnimation clock: FrameAnimation { onTriggered: root.advance(Math.min(0.25, frameTime) / Theme.slow) }
}
