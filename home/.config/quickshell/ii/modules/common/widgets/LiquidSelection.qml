import QtQuick
import qs.modules.common

/**
 * The selected segment of a segmented Picker or a tab bar in the Apple mode. Flows to `target` (a rectangle in the
 * coordinates of the parent): the leading edge goes first and the trailing one catches up.
 */
Rectangle {
    id: root
    property rect target
    property bool held: false
    property real pace: 1 // Below 1 the flow is slower
    property alias rim: rim.visible

    property var now: null // left, right, y, height, swell
    property var speed: [0, 0, 0, 0, 0]
    readonly property real swell: now?.[4] ?? 0

    x: (now?.[0] ?? target.x) - swell
    y: (now?.[2] ?? target.y) - swell
    width: Math.max(0, now ? now[1] - now[0] : target.width) + swell * 2
    height: Math.max(0, (now?.[3] ?? target.height) - Math.max(0, now ? now[1] - now[0] - target.width : 0) * 0.06) + swell * 2
    radius: height / 2
    visible: target.width > 0
    color: Appearance.colors.colSegment
    border.width: 1
    border.color: Appearance.colors.colSeparator

    onHeldChanged: go()
    onTargetChanged: go()
    function go(): void {
        if (Appearance.reduceMotion || !visible || !now || now[1] - now[0] < 1) {
            snap();
        } else {
            clock.running = true;
        }
    }
    function snap(): void { // Jumps to the target without the flow
        now = [target.x, target.x + target.width, target.y, target.height, 0];
        speed = [0, 0, 0, 0, 0];
    }

    GlassRim { id: rim }
    FrameAnimation {
        id: clock
        running: false
        onTriggered: {
            const t = root.target, goal = [t.x, t.x + t.width, t.y, t.height, root.held ? 2 : 0];
            const right = goal[0] + goal[1] > root.now[0] + root.now[1];
            const stiffness = [right ? 230 : 520, right ? 520 : 230, 420, 420, 420], damping = [right ? 25 : 32, right ? 32 : 25, 32, 32, 18];
            const total = Math.min(frameTime, 0.05) * root.pace * Appearance.motionSpeed, steps = Math.max(1, Math.ceil(total / 0.006)), dt = total / steps;
            const now = root.now.slice(), speed = root.speed.slice();
            let moving = false;
            for (let i = 0; i < 5; i++) {
                for (let s = 0; s < steps; s++) {
                    speed[i] += ((goal[i] - now[i]) * stiffness[i] - speed[i] * damping[i]) * dt;
                    now[i] += speed[i] * dt;
                }
                if (Math.abs(goal[i] - now[i]) > 0.05 || Math.abs(speed[i]) > 1) moving = true;
            }
            root.now = moving ? now : goal;
            root.speed = moving ? speed : [0, 0, 0, 0, 0];
            running = moving;
        }
    }
}
