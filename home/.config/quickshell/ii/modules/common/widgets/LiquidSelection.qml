import QtQuick
import Quickshell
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
    property Item labels: null // What lies over the segment. With the full liquid glass its edge bends them while it moves

    property var now: null // left, right, y, height, swell
    property var speed: [0, 0, 0, 0, 0]
    readonly property real swell: now?.[4] ?? 0
    property real rush: 0 // Speed, -1 to 1. A spring, as in LiquidKnob.qml
    property real rushSpeed: 0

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
        rush = rushSpeed = 0;
    }

    Binding {
        target: root.labels?.layer ?? null
        when: root.labels !== null
        property: "effect"
        value: bend
    }
    Binding {
        target: root.labels?.layer ?? null
        when: root.labels !== null
        property: "enabled"
        value: Appearance.liquidGlass && root.visible && (clock.running || root.held)
    }
    Component {
        id: bend
        ShaderEffect {
            readonly property real speed: root.rush
            readonly property real power: Math.min(1, Math.max(Math.abs(root.rush) * 1.6, root.swell / 2))
            readonly property size size: Qt.size(width, height)
            readonly property vector4d box: {
                const center = root.parent.mapToItem(root.labels, root.x + root.width / 2, root.y + root.height / 2);
                return Qt.vector4d(center.x, center.y, root.width / 2, root.height / 2);
            }
            fragmentShader: Quickshell.shellPath("assets/shaders/liquidGlide.frag.qsb")
        }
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
            if (Appearance.liquidGlass) {
                const force = Math.tanh((speed[0] + speed[1]) / 2 / 450);
                for (let s = 0; s < steps; s++) {
                    root.rushSpeed += ((force - root.rush) * 340 - root.rushSpeed * 17) * dt;
                    root.rush += root.rushSpeed * dt;
                }
                moving = Math.abs(root.rush) > 0.01 || Math.abs(root.rushSpeed) > 0.1;
            }
            for (let i = 0; i < 5; i++) {
                for (let s = 0; s < steps; s++) {
                    speed[i] += ((goal[i] - now[i]) * stiffness[i] - speed[i] * damping[i]) * dt;
                    now[i] += speed[i] * dt;
                }
                if (Math.abs(goal[i] - now[i]) > 0.05 || Math.abs(speed[i]) > 1) moving = true;
            }
            root.now = moving ? now : goal;
            root.speed = moving ? speed : [0, 0, 0, 0, 0];
            if (!moving) root.rush = root.rushSpeed = 0;
            running = moving;
        }
    }
}
