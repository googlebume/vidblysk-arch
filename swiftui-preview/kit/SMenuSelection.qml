import QtQuick
import "SMenuMotion.js" as Motion

/**
 * The highlighted row of a menu as a drop: it flows to the next row, the leading edge first, and lights up under the pointer.
 * `shown` and `goal` say where it is wanted; choosing never waits for it.
 */
Item {
    id: root
    property var menu
    property Item panel
    property Item sheet
    property bool shown: false
    property rect goal
    property color tint: Theme.accent
    property bool danger: false
    readonly property bool deep: danger && !(Theme.dark && Theme.increaseContrast) // A color of an action under white text takes little light
    property Item hull: panel?.glass ?? null // The panel goes along with a pulled row
    property Item plate: body // SLiquid stretches it after a pressed pointer
    property real radius: body.radius

    property var now: null // left, top, right, bottom
    property var speed: [0, 0, 0, 0]
    x: now?.[0] ?? 0; y: now?.[1] ?? 0
    width: now ? Math.max(1, now[2] - now[0]) : 0; height: now ? Math.max(1, now[3] - now[1]) : 0
    opacity: shown ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.duration(root.shown ? 50 : 130) } }

    function forget(): void { clock.running = false; now = null; speed = [0, 0, 0, 0]; }
    function go(): void {
        if (!shown) return;
        const g = goal, edges = [g.x, g.y, g.x + g.width, g.y + g.height];
        if (g.width < 1) return;
        if (!Theme.liquidGlass) { now = edges; return; }
        if (!now || opacity < 0.05) { now = [edges[0] + 3, edges[1] + g.height * 0.22, edges[2] - 3, edges[3] - g.height * 0.22]; speed = [0, 0, 0, 0]; } // Swells out of the middle
        clock.running = true;
    }
    onGoalChanged: go()
    onShownChanged: go()
    FrameAnimation {
        id: clock
        running: false
        onTriggered: {
            const g = root.goal, n = root.now?.slice(), v = root.speed.slice();
            if (!n || g.width < 1) return stop(); // Closing: it fades where it is
            const k = Motion.lead([n[0], n[1], n[2] - n[0], n[3] - n[1]], [g.x, g.y, g.width, g.height], 1500, 560).map(s => s / Math.pow(Math.max(0.1, Theme.springPace), 2));
            const moving = Motion.run(n, v, [g.x, g.y, g.x + g.width, g.y + g.height], k, k.map(s => 2 * Math.sqrt(s) * Theme.springDamping(0.84)), Math.min(frameTime, 0.05) / Theme.slow);
            root.now = n; root.speed = v;
            running = moving;
        }
    }
    Rectangle { // The light of the press would wash out white text on red
        visible: root.deep && opacity > 0
        opacity: root.menu.pressing ? 0.34 : 0
        z: -0.4
        x: body.x; width: body.width; height: body.height; radius: body.radius
        color: Theme.onColor("#ffffff")
        Behavior on opacity { NumberAnimation { duration: Theme.duration(120) } }
    }
    Rectangle {
        id: body
        readonly property real thin: Math.min(5, Math.max(0, root.height - root.goal.height) * 0.16) // Stretched, it gets thinner
        z: -1
        x: thin; width: root.width - thin * 2; height: root.height
        radius: Math.min(Theme.concentric(Theme.radius.popup, root.panel?.pad ?? 5) + Math.max(0, root.height - root.goal.height) * 0.25, height / 2)
        color: root.menu.pressing && Theme.liquidGlass ? Theme.mix(root.tint, Theme.dark && !root.deep ? "#ffffff" : "#000000", root.deep ? 0.3 : 0.08) : root.tint
        border.width: Theme.increaseContrast ? 1 : 0
        border.color: Theme.label
        Behavior on color { SFade {} }
        SGlassRim { strength: 0.5 }
        SMenuLight {
            readonly property bool wanted: root.menu.byPointer && root.shown
            at: { const p = root.menu.pointer, o = root.panel.frame; return Qt.point(p.x - o.x - root.x, p.y - o.y + root.panel.scroll - root.y); }
            opacity: wanted ? 1 : 0
            amount: root.danger ? 0.14 : root.menu.flashed >= 0 ? 0.9 : Theme.dark ? 0.42 : 0.5
            Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } }
        }
    }
}
