import QtQuick
import "SAnimMath.js" as Anim

/**
 * The selection of a list, a grid or a sidebar while it flows from one place to another: the leading edges go first, the trailing ones
 * catch up, and what gets longer gets thinner. At rest the row draws its own plate and this item is hidden: no frames, no doubles.
 *   flow.go(rect, () => rect)   from where, and where it is wanted now: asked in every frame, so a row that moves is followed
 * A new `go` in flight keeps the place and the speed.
 */
Rectangle {
    id: root
    property real pace: 1 // Above 1 is faster
    property real reach: 2.4 // Longest stretch, in lengths of the target
    readonly property alias flowing: clock.running
    property var goal: null
    property var now: [0, 0, 0, 0] // left, right, top, bottom
    property var speed: [0, 0, 0, 0]
    property real corner: 0 // Of the resting plate
    visible: flowing
    z: 0
    radius: Math.min(corner + thin * 1.5, width / 2, height / 2)
    color: Theme.accent
    // Over the length of the target. The area stays about the same
    property real longX: 0
    property real longY: 0
    readonly property real thin: Math.min(5, Math.max(longX, longY) * 0.1)
    readonly property real thinX: longY > longX ? Math.min(thin, (now[1] - now[0]) * 0.2) : 0
    readonly property real thinY: longX > longY ? Math.min(thin, (now[3] - now[2]) * 0.2) : 0
    x: now[0] + thinX
    y: now[2] + thinY
    width: Math.max(0, now[1] - now[0] - thinX * 2)
    height: Math.max(0, now[3] - now[2] - thinY * 2)

    function edges(r: rect): var { return [r.x, r.x + r.width, r.y, r.y + r.height]; }
    /** Is this point under the drop? The ink of a row turns when it passes */
    function covers(px: real, py: real): bool { return flowing && px >= now[0] && px <= now[1] && py >= now[2] && py <= now[3]; }
    function coversY(py: real): bool { return flowing && py >= now[2] && py <= now[3]; }
    function go(from: rect, wanted: var): void {
        if (Theme.reduceMotion || from.width < 1 || from.height < 1) return stop();
        goal = wanted;
        if (clock.running) return;
        now = edges(from);
        speed = [0, 0, 0, 0];
        clock.start();
    }
    function stop(): void { clock.stop(); goal = null; longX = longY = 0; }

    FrameAnimation {
        id: clock
        onTriggered: {
            const r = root.goal?.() ?? null;
            if (!r || r.width < 1) return root.stop();
            const to = root.edges(r), n = root.now.slice(), v = root.speed.slice(), t = Math.min(frameTime, 0.05) * root.pace / Theme.slow / Math.max(0.1, Theme.springPace);
            let moving = false;
            for (const a of [0, 2]) {
                const way = to[a] + to[a + 1] - n[a] - n[a + 1], size = to[a + 1] - to[a];
                for (const i of [a, a + 1]) {
                    const leads = Math.abs(way) < 1 || (way > 0) === (i > a);
                    const next = Anim.springStep(n[i] - to[i], v[i], t, leads ? 0.24 : 0.36, Theme.springDamping(leads ? 0.86 : 0.84));
                    n[i] = to[i] + next[0];
                    v[i] = next[1];
                    if (Math.abs(next[0]) > 0.15 || Math.abs(next[1]) > 6) moving = true;
                }
                // Far away the tail is pulled along: a drop, not a bar over half of the list
                const most = size * (a ? root.reach : Math.max(1.35, root.reach * 0.6));
                if (n[a + 1] - n[a] > most) { const tail = way > 0 ? a : a + 1, head = way > 0 ? a + 1 : a; n[tail] = n[head] + (way > 0 ? -most : most); v[tail] = v[head]; }
                // Never inside out
                if (n[a + 1] - n[a] < size * 0.6) { const mid = (n[a] + n[a + 1]) / 2; n[a] = mid - size * 0.3; n[a + 1] = mid + size * 0.3; }
            }
            root.now = n;
            root.speed = v;
            root.longX = Math.max(0, n[1] - n[0] - r.width);
            root.longY = Math.max(0, n[3] - n[2] - r.height);
            if (!moving) root.stop();
        }
    }
}
