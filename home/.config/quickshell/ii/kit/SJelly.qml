import QtQuick
import "SAnimMath.js" as Anim

/**
 * A card of jelly: while it moves, by a hand or by an animation, what is far from the held point stays behind, swings and calms down.
 * Move it by x and y in any way, or set `draggable`: then it flies on after a throw and stays inside of `bounds` (its parent).
 * A mesh bends the picture of the content. At rest the content is drawn as it is: no layer, no frames.
 */
Item {
    id: root
    default property alias content: body.data
    property bool draggable: false
    property Item bounds: parent
    property bool returns: false // Goes back to where it was taken from
    property real wobble: 1 // 0: a board
    property point grip: Qt.point(width / 2, height / 2)
    readonly property alias held: drag.active
    readonly property alias swinging: clock.running
    signal thrown(real vx, real vy)

    property var near: [0, 0, 0, 0] // The middle of the sheet: x, y, speed
    property var far: [0, 0, 0, 0] // Its corners follow the middle
    readonly property point nearLag: Qt.point(soft(near[0] - x), soft(near[1] - y))
    readonly property point farLag: Qt.point(soft(far[0] - x), soft(far[1] - y))
    readonly property real most: Math.min(width, height) * 0.42
    function soft(d: real): real { return most > 0 ? most * Math.tanh(d * wobble / most) : 0; }
    property bool ready: false
    Component.onCompleted: { rest(); ready = true; }
    function rest(): void { near = [x, y, 0, 0]; far = [x, y, 0, 0]; }
    function wake(): void { if (!ready) return; if (Theme.reduceMotion || !visible) rest(); else if (!clock.running) clock.start(); }
    onXChanged: wake()
    onYChanged: wake()
    // A place that moves with the layout of its parent is no movement of the card
    Connections { target: root.bounds; function onWidthChanged() { if (!drag.active) Qt.callLater(root.still); } function onHeightChanged() { if (!drag.active) Qt.callLater(root.still); } }
    function still(): void { if (!ready) return; clock.stop(); rest(); }
    /** Shakes it where it stands */
    function poke(vx: real, vy: real): void { if (Theme.reduceMotion) return; near = [near[0], near[1], near[2] + vx, near[3] + vy]; clock.start(); }

    FrameAnimation {
        id: clock
        onTriggered: {
            const t = Math.min(frameTime, 0.05) / Theme.slow / Math.max(0.1, Theme.springPace), n = root.near.slice(), f = root.far.slice(), to = [root.x, root.y];
            let energy = 0;
            for (const i of [0, 1]) {
                let s = Anim.springStep(n[i] - to[i], n[i + 2], t, 0.26, Theme.springDamping(0.36));
                n[i] = to[i] + s[0]; n[i + 2] = s[1];
                energy += Anim.springEnergy(s[0], s[1], 0.26);
                s = Anim.springStep(f[i] - n[i], f[i + 2], t, 0.32, Theme.springDamping(0.42));
                f[i] = n[i] + s[0]; f[i + 2] = s[1];
                energy += Anim.springEnergy(s[0], s[1], 0.32);
            }
            root.near = n; root.far = f;
            if (energy < 0.35) { stop(); root.rest(); }
        }
    }
    Item {
        id: body
        anchors.fill: parent
        layer.enabled: clock.running
        layer.smooth: true
        layer.effect: ShaderEffect {
            readonly property vector2d size: Qt.vector2d(width, height)
            readonly property vector2d grip: Qt.vector2d(root.grip.x, root.grip.y)
            readonly property real reach: Math.max(1, Math.hypot(Math.max(root.grip.x, width - root.grip.x), Math.max(root.grip.y, height - root.grip.y)))
            readonly property vector2d near: Qt.vector2d(root.nearLag.x, root.nearLag.y)
            readonly property vector2d far: Qt.vector2d(root.farLag.x, root.farLag.y)
            mesh: GridMesh { resolution: Qt.size(18, 14) }
            vertexShader: Qt.resolvedUrl("../shaders/jelly.vert.qsb")
            fragmentShader: Qt.resolvedUrl("../shaders/jelly.frag.qsb")
        }
    }
    SGestureInertia { id: mx; low: 0; high: Math.max(0, (root.bounds?.width ?? 0) - root.width); reach: root.bounds?.width ?? 100; onValueChanged: if (root.draggable && root.ready) root.x = value }
    SGestureInertia { id: my; low: 0; high: Math.max(0, (root.bounds?.height ?? 0) - root.height); reach: root.bounds?.height ?? 100; onValueChanged: if (root.draggable && root.ready) root.y = value }
    SDragGesture {
        id: drag
        property point from
        minimumDistance: 1
        enabled: root.draggable
        cursorShape: active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onBegan: { mx.stop(); my.stop(); from = Qt.point(root.x, root.y); root.grip = Qt.point(startLocation.x, startLocation.y); }
        onChanged: { mx.track(from.x + translation.x); my.track(from.y + translation.y); }
        onEnded: {
            if (root.returns) { mx.back.jump(mx.value); my.back.jump(my.value); mx.back.animateTo(from.x, velocity.x); my.back.animateTo(from.y, velocity.y); }
            else { mx.throwAt(velocity.x); my.throwAt(velocity.y); }
            root.thrown(velocity.x, velocity.y);
        }
        onLifted: { for (const m of [mx, my]) if (!m.running && (m.value < 0 || m.value > m.high)) m.throwAt(0); }
    }
}
