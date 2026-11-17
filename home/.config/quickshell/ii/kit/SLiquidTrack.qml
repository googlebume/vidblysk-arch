import QtQuick
import QtQuick.Effects
import "SLiquidTrack.js" as Liquid

/**
 * The body of a control of liquid glass: SToggle, SSlider, SProgressView, SGauge, SLevelIndicator, SStepper and the segmented
 * SPicker with `design: "glass"`. A tube of clear glass, a pool of color in it and a drop that is tied to the pool by a neck.
 * The item is the track, the drop may reach over it. `backdrop` is what the glass bends and must not contain this item; without
 * one the track is plain: flat colors, the same liquid. A switch and a slider put an SLiquidKnob over it, which shows it bent.
 * Draws no frames at rest. The movement is in SLiquidTrack.js, the look in shaders/liquidTrack.frag.
 */
Item {
    id: root
    property Item backdrop: null
    property string kind: "progress" // switch, slider, progress, picker, stepper, chase
    property bool upright: false
    property real ring: 0 // Radius of the middle line of a ring
    property real turn: 1 // How much of the ring there is. Less than 1 is an arc, open at the bottom
    readonly property real length: ring > 0 ? 2 * Math.PI * ring * turn : upright ? height : width
    property real half: Math.min(width, height) / 2 // Half width of the tube
    property real inset: 1.5 // From the wall of the tube to the pool
    property real margin: 3 // From the wall to the drop of a switch
    property bool tube: true
    property real corner: half
    property real leadX: 0 // Half size of the drop at rest
    property real leadY: 0
    property real leadCorner: leadY
    property real first: 0 // Of a switch: where the middle of the thumb is when it is off and on
    property real last: length
    readonly property bool plain: backdrop === null
    property color ground: Theme.track // Of a plain track
    property real fraction: 0
    property real target: fraction * length // Center of the drop, or the end of the pool, along the track
    property real neutral: inset
    property bool held: false
    property bool grabbed: false
    property bool hint: false // Of a switch that is off and pressed: a little of its color comes up under the thumb
    property real over: 0 // px past the end
    property real along: 0 // px the finger pulls the pressed part of a stepper, and across the track, also of a picker
    property real across: 0
    property bool covered: false // A lens lies over the drop and draws it itself: the real one would show at its edge
    property bool animateChanges: true // false: the pool is at a new place at once and nothing is drawn after it
    property bool calm: false // Stalled or failed: no drops, no waves
    property int cells: 0
    property int pressed: 0 // Of a stepper
    property var paints: [Theme.accent] // 4 at most, along the pool
    property var stops: [] // Their places, 0 to 1. Empty: evenly
    property bool hard: false // The paints do not blend
    property real strength: 0.82 // How much of the paint covers the picture
    property color milk: Qt.rgba(1, 1, 1, 0.94) // The drop at rest
    property bool milky: kind === "picker"
    property real clarity: 1 // How clear the drop gets while it is held
    property point light // Pointer, on this item
    property real glow: 0
    // For what stands on the glass
    property var now: null
    readonly property real leadPosition: now?.lead ?? target
    readonly property bool active: clock.running
    readonly property alias glassColor: glass.glassColor

    function spec(): var { return { kind: kind, length: length, half: half, inset: inset, margin: margin, leadX: leadX, leadY: leadY, fraction: fraction, target: target,
        neutral: neutral, held: held, hint: hint, grabbed: grabbed, over: over, along: along, across: across, calm: calm, cells: cells, pressed: pressed, first: first, last: last, ring: ring > 0 && turn === 1, live: true }; }
    property var fluid: null
    readonly property string build: [kind, length, half, leadX, leadY, leadCorner, corner, neutral, first, last, cells].join()
    function wake(): void { if (fluid && visible) clock.running = true; }
    function settle(): void {
        if (!fluid) return;
        Liquid.settle(fluid, spec());
        clock.running = kind === "chase" && visible;
        show();
    }
    // A new size moves the target too, a moment before or after. That is layout and must not stir the liquid
    property bool laying: false
    function laid(): void { laying = false; }
    onBuildChanged: if (fluid) { laying = true; settle(); Qt.callLater(laid); }
    property real lastTarget: 0
    onTargetChanged: {
        const before = lastTarget;
        lastTarget = target;
        if (!fluid || build !== built) return;
        if (!visible || laying || !animateChanges) return settle();
        Liquid.retarget(fluid, spec(), before);
        wake();
    }
    property string built: ""
    onHeldChanged: wake()
    onHintChanged: wake()
    onGrabbedChanged: wake()
    onOverChanged: wake()
    onAlongChanged: wake()
    onAcrossChanged: wake()
    onPressedChanged: wake()
    onCalmChanged: wake()
    onVisibleChanged: settle()
    onGlowChanged: show()
    Component.onCompleted: { fluid = Liquid.create(); lastTarget = target; settle(); if (held || hint || grabbed) wake(); } // It may be made in the moment of the press
    function show(): void {
        const s = fluid, v4 = (a, b, c, d) => Qt.vector4d(a, b, c, d), drops = kind === "stepper" || kind === "chase", c = Math.min(leadCorner, 1e3);
        if (!s) return;
        built = build;
        const from = Math.min(s.anchor, s.front.x), to = Math.max(s.anchor, s.front.x), hasLead = kind !== "stepper" && (kind !== "progress" || s.running);
        const grown = leadY > 0 ? Math.max(1, s.hy.x / leadY) : 1, pooled = !drops && s.wide.x > 0.3;
        const hugs = kind === "picker" || kind === "stepper", gap = kind === "picker" ? half - leadY : inset, side = s.aside.x;
        // How far a part with its gap reaches out of the tube
        const give = (x, hx, hy, y) => hugs ? Math.max(0, Math.min(9, 3 * Math.max(x + hx + gap - length, gap - x + hx, Math.abs(y) + hy + gap - half))) : 0;
        const tall = s.hy.x + Math.abs(side) / 2;
        now = {
            aside: v4(side / 2, s.A.y.x, s.B.y.x, hugs ? gap : 0),
            give: v4(give(s.lead.x, s.hx.x, tall, side / 2) * (kind === "picker"), give(s.A.x.x, s.A.hx.x, s.A.hy.x, s.A.y.x), give(s.B.x.x, s.B.hx.x, s.B.hy.x, s.B.y.x), plain ? 1 : 0),
            lead: s.lead.x,
            pool: v4(from, ring > 0 && turn === 1 && fraction >= 0.999 && to >= length - 0.6 ? length + 2 : to, pooled ? s.wide.x : 0, kind === "progress" ? s.bulge.x : 0),
            drop: hasLead ? v4(s.lead.x, s.hx.x, hugs ? tall : s.hy.x, kind === "progress" && cells ? corner : kind === "progress" || drops ? 1e3 : c * grown) : v4(0, 0, 0, 0),
            a: drops ? v4(s.A.x.x, s.A.hx.x, s.A.hy.x, kind === "stepper" ? c : 1e3) : v4(0, 0, 0, 0),
            b: drops ? v4(s.B.x.x, s.B.hx.x, s.B.hy.x, kind === "stepper" ? c : 1e3) : v4(0, 0, 0, 0),
            neckA: v4(s.start, pooled && hasLead ? s.horn0.x : 0, s.r0, pooled && hasLead ? s.waist : 0),
            neckB: v4(s.end, pooled && hasLead ? s.horn1.x : 0, s.r1, kind === "progress" ? 1 : s.side),
            wave: v4(calm ? 0 : Math.min(1, s.energy) * s.wide.x * (kind === "switch" ? 0.05 : plain ? 0.1 : 0.16), s.time, s.glint, Math.min(1, s.energy)),
            mingle: Math.max(0, Math.min(1, s.mingle.x)), clear: Math.max(0, Math.min(1, s.clear.x)) * clarity
        };
    }
    FrameAnimation {
        id: clock
        running: false
        onTriggered: {
            if (!root.visible) return stop();
            Liquid.feel(Theme.springPace, Theme.springBounce, Theme.springDamping);
            const more = Liquid.step(root.fluid, root.spec(), Math.min(frameTime, 0.05) / Theme.slow);
            root.show();
            if (!more) stop();
        }
    }

    // Where the glass is on the backdrop. Bindings on the way up, so nothing has to be looked for in every frame
    function above(item: Item): var { const list = []; for (let p = item; p; p = p.parent) list.push(p); return list; }
    readonly property point at: {
        if (!backdrop) return Qt.point(0, 0);
        const mine = above(root), theirs = above(backdrop), shared = mine.find(p => theirs.includes(p)) ?? null;
        let x = 0, y = 0;
        for (const p of mine) { if (p === shared) break; x += p.x; y += p.y; }
        for (const p of theirs) { if (p === shared) break; x -= p.x; y -= p.y; }
        return Qt.point(x, y);
    }
    Item {
        id: picture
        x: glass.x
        y: glass.y
        width: glass.width
        height: glass.height
        visible: false
        layer.enabled: !root.plain
        clip: true
        MultiEffect {
            visible: !root.plain
            anchors.fill: parent
            source: ShaderEffectSource {
                sourceItem: root.visible && !root.plain ? root.backdrop : null
                sourceRect: Qt.rect(root.at.x - glass.pad, root.at.y - glass.pad, glass.width, glass.height)
            }
            autoPaddingEnabled: false
            blurEnabled: true
            blurMax: 16
            blur: 0.16
            saturation: 0.2
        }
    }
    ShaderEffect {
        id: glass
        readonly property real pad: 18 // The drop, its shadow and the waves reach over the track
        function premultiplied(c: color): vector4d { return Qt.vector4d(c.r * c.a, c.g * c.a, c.b * c.a, c.a); }
        function paint(i: int): color { const c = Qt.color(root.paints[Math.min(i, root.paints.length - 1)]); return Qt.alpha(c, c.a * (root.plain ? 1 : root.strength)); }
        function paintNear(at: real): color { // The drop has the color of the place it goes over
            const n = root.paints.length, place = i => root.stops[i] ?? i / Math.max(1, n - 1);
            let i = 0;
            while (i < n - 1 && place(i + 1) <= at) i++;
            return root.hard || i === n - 1 ? paint(i) : Theme.mix(paint(i), paint(i + 1), Math.max(0, (at - place(i)) / Math.max(0.001, place(i + 1) - place(i))));
        }
        x: -pad
        y: -pad
        width: root.width + pad * 2
        height: root.height + pad * 2
        readonly property var under: root.plain ? null : picture
        readonly property real ring: root.ring
        readonly property real upright: root.upright ? 1 : 0
        readonly property real melt: root.kind === "stepper" ? 12 : root.half * 1.6
        readonly property real dark: Theme.dark ? 1 : 0
        readonly property real mingle: root.now?.mingle ?? 0
        readonly property real clear: root.now?.clear ?? 0
        readonly property real cells: root.cells
        readonly property real hard: root.hard ? 1 : 0
        readonly property real bending: Theme.glassBend
        readonly property real gleam: Theme.glassRim
        readonly property size size: Qt.size(width, height)
        readonly property point origin: root.ring > 0 ? Qt.point(width / 2, height / 2) : root.upright ? Qt.point(width / 2, height - pad) : Qt.point(pad, height / 2)
        readonly property vector4d tube: Qt.vector4d(0, root.length, root.tube ? root.half : 0, root.corner)
        readonly property vector4d pool: root.now?.pool ?? Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d lead: (root.covered ? null : root.now?.drop) ?? Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d aside: root.now?.aside ?? Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d give: root.now?.give ?? Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d dropA: root.now?.a ?? Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d dropB: root.now?.b ?? Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d neckA: root.now?.neckA ?? Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d neckB: root.now ? root.covered ? Qt.vector4d(root.now.neckB.x, 0, 0, root.now.neckB.w) : root.now.neckB : Qt.vector4d(0, 0, 0, 1)
        readonly property vector4d wave: root.now?.wave ?? Qt.vector4d(0, 0, 2, 0)
        readonly property vector4d pointer: Qt.vector4d(root.light.x + pad, root.light.y + pad, Math.max(20, root.half * 2.2), root.glow)
        readonly property color shade: Qt.alpha(Theme.shadow, Theme.dark ? 0.24 : 0.14)
        readonly property color glassColor: root.plain ? root.ground : Theme.dark ? Qt.rgba(0.08, 0.08, 0.1, 0.34) : Qt.rgba(1, 1, 1, 0.34)
        readonly property color leadColor: root.milky ? root.milk : paintNear(lead.x / Math.max(1, root.length))
        readonly property color dropColor: paint(0)
        readonly property matrix4x4 paints: {
            const c = [0, 1, 2, 3].map(i => premultiplied(paint(i)));
            return Qt.matrix4x4(c[0].x, c[1].x, c[2].x, c[3].x, c[0].y, c[1].y, c[2].y, c[3].y, c[0].z, c[1].z, c[2].z, c[3].z, c[0].w, c[1].w, c[2].w, c[3].w);
        }
        readonly property vector4d stops: {
            const n = Math.max(1, root.paints.length - 1), s = i => (root.stops[i] ?? (root.stops.length ? 2 : Math.min(1, i / n) + Math.max(0, i - n) * 0.001)) * root.length;
            return Qt.vector4d(s(0), s(1), s(2), s(3));
        }
        fragmentShader: Qt.resolvedUrl("../shaders/liquidTrack.frag.qsb")
    }
}
