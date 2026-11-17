import QtQuick

/**
 * One drop of glass that flows out of a control, becomes a panel, and flows back into the control. For popovers, menus, alerts.
 * It draws only the glass. Put it below the content, in an item that covers the window or at least both places, with x = y = 0.
 *
 *   SGlassMorph {
 *       id: morph
 *       source: button              // or sourceRect: Qt.rect(…). Neither: grows out of the middle of the panel
 *       panel: Qt.rect(x, y, w, h)  // Where the panel is in the end. It may move: the drop goes with it
 *       radius: Theme.radius.popup
 *       backdrop: Theme.backdrop    // null: a plain body, see Theme.glassFill
 *       shown: menu.isOpen          // Turn it at any time: it goes on from its present shape and speed
 *   }
 *   Item {                          // The content, laid out at its final place and size
 *       x: morph.panel.x; y: morph.panel.y; width: morph.panel.width; height: morph.panel.height
 *       opacity: morph.contentOpacity; transform: morph.contentTransform
 *   }
 *
 * visible: true from the first frame until the drop is back in the control; bind the visibility of the popup to `active`.
 * body: the present outline of the panel. progress: 0 in the control, 1 open. settled(shown): it came to rest.
 * tint / sourceTint: colors of the glass. arrow: { x, y, dx, dy, length }, a tip on the panel, grows at the end.
 * Theme.liquidGlass false: the panel grows without necks and swings. Theme.reduceMotion: it only fades.
 * At rest it draws nothing new.
 */
Item {
    id: root
    property bool shown: false
    property Item source: null
    property rect sourceRect: Qt.rect(0, 0, 0, 0)
    property rect panel: Qt.rect(0, 0, 0, 0)
    property real radius: Theme.radius.popup
    property real sourceRadius: -1 // -1: taken from the source
    property color tint: "transparent"
    property color sourceTint: "transparent"
    property Item backdrop: Theme.backdrop
    property real blurRadius: 30
    property real solid: backdrop === null || Theme.reduceTransparency || Theme.increaseContrast ? 1 : 0 // Of the open panel. In between the glass gets thick on the way
    property color plain: Theme.raisedBg
    property bool opaque: false // Solid on purpose: Theme.glassFill does not count
    property real fill: -1 // Opacity of the plain body, for a panel with a transparency of its own. -1: see Theme.glassFill
    property real depth: 22
    property var arrow: null
    property real response: 0.36 // Of the slower edges
    property real dampingFraction: 0.76
    property bool together: false // The glass and the content come and go as one picture. For a panel that has no control to flow into
    property bool rides: false // The owner animates the size of the open panel itself, so the outline goes with it at once
    property bool pulses: true // The source wobbles when the drop is back

    property bool active: false
    readonly property alias running: clock.running
    readonly property rect body: Qt.rect(panel.x + off[0], panel.y + off[2], Math.max(1, panel.width + off[1] - off[0]), Math.max(1, panel.height + off[3] - off[2]))
    property real progress: 0
    readonly property real contentOpacity: together ? smooth(0, 0.65, progress) : smooth(calm ? 0.1 : 0.5, 0.95, progress)
    readonly property Matrix4x4 contentTransform: Matrix4x4 { // Even scale in the middle of the drop, so letters keep their shape
        readonly property real s: Theme.reduceMotion || root.panel.width < 1 || root.panel.height < 1 ? 1 : Math.max(0.05, Math.min(root.body.width / root.panel.width, root.body.height / root.panel.height))
        matrix: Qt.matrix4x4(s, 0, 0, root.body.x - root.panel.x + (root.body.width - root.panel.width * s) / 2, 0, s, 0, root.body.y - root.panel.y + (root.body.height - root.panel.height * s) / 2, 0, 0, 1, 0, 0, 0, 0, 1)
    }
    signal settled(bool open)

    readonly property bool calm: !Theme.liquidGlass
    property var off: [0, 0, 0, 0] // How far each edge is from its place: left, right, top, bottom
    property var speed: [0, 0, 0, 0]
    property real fade: 0
    property rect from: Qt.rect(0, 0, 0, 0)
    property real fromRadius: 0
    property bool rooted: false
    property real wave: 0 // Of the outline after the neck has torn
    property real waveSpeed: 0
    property bool torn: true
    function smooth(a: real, b: real, v: real): real { const t = Math.max(0, Math.min(1, (v - a) / (b - a))); return t * t * (3 - 2 * t); }

    function locate(): void {
        rooted = source !== null || sourceRect.width > 0;
        if (source) {
            const at = source.parent ?? source, x = source.parent ? source.x : 0, y = source.parent ? source.y : 0; // From its parent: the swing of the control itself does not matter
            const a = at.mapToItem(root, x, y), b = at.mapToItem(root, x + source.width, y + source.height);
            from = Qt.rect(a.x, a.y, b.x - a.x, b.y - a.y);
            const p = source.plate ?? source;
            fromRadius = sourceRadius >= 0 ? sourceRadius : Math.min(p.radius ?? 8, Math.min(from.width, from.height) / 2);
        } else if (sourceRect.width > 0) { from = sourceRect; fromRadius = Math.max(0, sourceRadius); }
        else { from = Qt.rect(panel.x + panel.width * 0.08, panel.y + panel.height * 0.08, panel.width * 0.84, panel.height * 0.84); fromRadius = radius; }
    }
    function away(): var { return [from.x - panel.x, from.x + from.width - panel.x - panel.width, from.y - panel.y, from.y + from.height - panel.y - panel.height]; }
    property rect was
    onPanelChanged: { // Gets its real size a frame later, or its content changes: the outline stays where it is and goes on from there
        if (clock.running && !(rides && shown && progress >= 0.95) && (was.width !== panel.width || was.height !== panel.height))
            off = [off[0], off[1] + was.width - panel.width + (was.x - panel.x), off[2], off[3] + was.height - panel.height + (was.y - panel.y)].map((v, i) => i === 0 ? v + was.x - panel.x : i === 2 ? v + was.y - panel.y : v);
        was = panel;
    }
    onShownChanged: {
        locate();
        if (shown && !active) { off = Theme.reduceMotion ? [0, 0, 0, 0] : away(); speed = [0, 0, 0, 0]; fade = 0; progress = 0; wave = 0; waveSpeed = 0; torn = false; }
        if (shown) active = true;
        if (active) clock.running = true;
    }
    Component.onCompleted: { was = panel; if (shown && !active) shownChanged(); }
    FrameAnimation {
        id: clock
        onTriggered: {
            root.locate();
            const total = Math.min(frameTime, 0.05) / Theme.slow, steps = Math.max(1, Math.ceil(total / 0.004)), dt = total / steps;
            const far = root.away(), goal = root.shown || Theme.reduceMotion ? [0, 0, 0, 0] : far, o = root.off.slice(), v = root.speed.slice();
            let moving = false;
            for (let i = 0; i < 4; i++) {
                // Edges that go outwards lead, the others are pulled along: the drop gets long on the way
                const out = (goal[i] - o[i]) * (i % 2 ? 1 : -1) > 0, response = root.response * Theme.springPace * (root.calm ? 0.9 : out ? 0.8 : 1.12);
                const w = 2 * Math.PI / response, z = root.calm ? 1 : Theme.springDamping(root.shown ? root.dampingFraction : 0.92);
                for (let s = 0; s < steps; s++) { v[i] += ((goal[i] - o[i]) * w * w - 2 * z * w * v[i]) * dt; o[i] += v[i] * dt; }
                if (Math.abs(goal[i] - o[i]) > 0.15 || Math.abs(v[i]) > 4) moving = true;
            }
            const way = Math.max(1, far.reduce((sum, a) => sum + Math.abs(a), 0)), left = o.reduce((sum, a) => sum + Math.abs(a), 0);
            const alpha = root.shown ? 1 : 0;
            root.fade += (alpha - root.fade) * (1 - Math.exp(-total * (Theme.reduceMotion ? 34 : root.shown ? 38 : 26)));
            if (Math.abs(alpha - root.fade) > 0.01 && (Theme.reduceMotion || root.shown)) moving = true; else if (Theme.reduceMotion || root.shown) root.fade = alpha;
            for (let s = 0; s < steps; s++) { root.waveSpeed += (-root.wave * 900 - root.waveSpeed * 9) * dt; root.wave += root.waveSpeed * dt; }
            if (Math.abs(root.wave) > 0.05 || Math.abs(root.waveSpeed) > 2) moving = true; else { root.wave = 0; root.waveSpeed = 0; }
            root.off = moving ? o : goal; root.speed = moving ? v : [0, 0, 0, 0];
            root.progress = !moving ? alpha : Theme.reduceMotion ? root.fade : Math.max(0, Math.min(1, 1 - left / way));
            if (root.rooted && !root.calm && !root.torn && root.gap > root.melt * 0.5) { root.torn = true; root.waveSpeed += 40 * Theme.springBounce * Math.min(1, 60 / Math.min(root.panel.width, root.panel.height)); } // The neck tears, both ends jump back
            if (root.torn && root.gap < root.melt * 0.4) root.torn = false;
            if (moving) return;
            stop();
            if (!root.shown) {
                root.active = false;
                if (root.source && root.pulses && root.rooted) SLiquid.pulse(root.source);
            }
            root.settled(root.shown);
        }
    }

    // The part that stays in the control and is drawn after the panel by the neck
    readonly property real gap: Math.hypot(Math.max(from.x - body.x - body.width, body.x - from.x - from.width, 0), Math.max(from.y - body.y - body.height, body.y - from.y - from.height, 0))
    readonly property real melt: calm || !rooted ? 0 : Math.max(18, Math.min(72, Math.min(from.width, from.height) * 1.5)) * (1 - 0.75 * smooth(0.55, 1, progress))
    readonly property real rest: calm || !rooted ? 0 : (1 - smooth(0.25, 0.92, progress)) * (1 - smooth(0.8, 1.4, gap * 2 / Math.max(1, melt))) // Nothing is left after the neck
    readonly property rect region: { // Of the picture under the glass. The same all the way, or its textures would be made anew every frame
        if (!clock.running && shown) return panel;
        const x = Math.min(from.x, panel.x), y = Math.min(from.y, panel.y);
        return Qt.rect(x, y, Math.max(from.x + from.width, panel.x + panel.width) - x, Math.max(from.y + from.height, panel.y + panel.height) - y);
    }
    SGlassField {
        x: root.region.x; y: root.region.y; width: root.region.width; height: root.region.height
        visible: root.active
        opacity: Theme.reduceMotion ? root.fade : root.together ? root.contentOpacity : root.shown ? root.fade : root.rooted ? root.smooth(0, 0.14, root.progress) : root.progress
        backdrop: root.backdrop
        blurRadius: root.blurRadius
        plain: root.plain
        opaque: root.opaque
        fill: root.fill >= 0 ? root.fill : root.backdrop === null && !root.opaque ? Theme.glassFillThick : 1
        solid: root.backdrop === null || Theme.reduceTransparency || Theme.increaseContrast ? 1 : root.solid * root.smooth(0.35, 0.9, root.progress)
        melt: root.melt
        depth: root.depth * (0.5 + 0.5 * root.progress)
        shadow: 0.5 + root.progress * 0.8
        body: Math.max(0.06, Math.min(1, (Math.min(root.body.width, root.body.height) - 60) / 140) * (Theme.dark ? 0.5 : 0.6))
        arrow: {
            const a = root.arrow, grown = a ? a.length * root.smooth(0.8, 1, root.progress) : 0;
            if (!a || grown < 0.5) return null;
            const ox = a.dx < 0 ? root.off[0] : a.dx > 0 ? root.off[1] : 0, oy = a.dy < 0 ? root.off[2] : a.dy > 0 ? root.off[3] : 0; // Stands on the edge that is moving
            return { x: a.x + root.panel.x - x + ox, y: a.y + root.panel.y - y + oy, dx: a.dx, dy: a.dy, length: grown };
        }
        pieces: {
            if (!root.active) return [];
            const b = root.body, p = root.progress, f = root.from, grown = Theme.reduceMotion ? 1 : root.smooth(0, 0.7, p);
            const half = Math.min(b.width, b.height) / 2, round = root.calm || !root.rooted ? 0 : Math.max(0, half - root.radius) * 0.62 * Math.sin(Math.PI * grown); // A drop on the way
            const list = [{ box: [b.x - x, b.y - y, b.x - x + b.width, b.y - y + b.height], radius: Math.min(root.fromRadius + (root.radius - root.fromRadius) * grown + round, half),
                tint: Theme.mix(root.rooted ? root.sourceTint : root.tint, root.tint, grown), flow: [0, 0, root.wave * 0.5, root.wave] }];
            if (root.rest > 0.02) {
                // Draws back to the edge from which the drop hangs, and lets the label of the control free
                const r = root.rest, cx = b.x + b.width / 2, cy = b.y + b.height / 2, dx = cx - f.x - f.width / 2, dy = cy - f.y - f.height / 2;
                const tall = Math.abs(dy) * (f.width + b.width) >= Math.abs(dx) * (f.height + b.height), w = f.width * (tall ? 0.35 + 0.65 * r : r), h = f.height * (tall ? r : 0.35 + 0.65 * r);
                const near = (from, size, own, at) => Math.max(from, Math.min(from + size - own, at - own / 2));
                const left = tall ? near(f.x, f.width, w, cx) : dx > 0 ? f.x + f.width - w : f.x, top = tall ? (dy > 0 ? f.y + f.height - h : f.y) : near(f.y, f.height, h, cy);
                list.push({ box: [left - x, top - y, left - x + w, top - y + h], radius: root.fromRadius, tint: root.sourceTint, flow: [0, 0, -root.wave, root.wave * 0.5] });
            }
            return list;
        }
    }
}
