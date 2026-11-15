import QtQuick
import "SAnimMath.js" as Anim

/**
 * "No": one shake of a spring, from a push. `SShake { id: no; target: field }`, then no.start(). `settle()` is the "yes": one soft bump.
 * It moves by a transform, so the layout does not know. A new start in flight adds to the speed.
 */
QtObject {
    id: root
    property Item target: null
    property real strength: 1
    readonly property alias running: clock.running
    property var push: [0, 0] // Offset, speed
    property var bump: [0, 0] // Scale over 1, speed
    function start(): void { kick(push = [push[0], push[1] + (push[1] < 0 ? -1 : 1) * 620 * strength]); }
    function settle(): void { kick(bump = [bump[0], bump[1] + 0.75 * strength]); }
    function kick(state: var): void {
        if (Theme.reduceMotion || !target) { push = [0, 0]; bump = [0, 0]; return; }
        if (target.transform.length === 0) target.transform = [grow, shift];
        clock.start();
    }
    readonly property Translate shift: Translate { x: root.push[0] }
    readonly property Scale grow: Scale { origin.x: (root.target?.width ?? 0) / 2; origin.y: (root.target?.height ?? 0) / 2; xScale: 1 + root.bump[0]; yScale: 1 + root.bump[0] }
    readonly property FrameAnimation clock_: FrameAnimation {
        id: clock
        onTriggered: {
            const t = Math.min(frameTime, 0.05) / Theme.slow / Math.max(0.1, Theme.springPace); // Time and not response: the push goes as far as before
            const p = Anim.springStep(root.push[0], root.push[1], t, 0.17, Theme.springDamping(0.2)), b = Anim.springStep(root.bump[0], root.bump[1], t, 0.32, Theme.springDamping(0.42));
            const over = Anim.springEnergy(p[0], p[1], 0.17) < 0.2 && Anim.springEnergy(b[0], b[1], 0.32) < 0.0008;
            root.push = over ? [0, 0] : p;
            root.bump = over ? [0, 0] : b;
            if (over) stop();
        }
    }
}
