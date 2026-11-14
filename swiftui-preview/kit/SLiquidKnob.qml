import QtQuick
import "SLiquidTrack.js" as Liquid

/**
 * The thumb of a switch and of a slider: a white capsule that swells into a glass lens while held and stretches along its way.
 * One part for both: its proportions, growth and optics are counted from its own thickness, never from the track, see
 * shaders/liquidThumb.glsl. The size of the item is the size at rest: thickness and thickness × aspect. `upright`: the track goes up.
 * `pool` is the SLiquidTrack under it: its pool, neck and drop are drawn bent inside the lens.
 */
Item {
    id: root
    property bool held: false
    property real targetX: 0
    property bool upright: false
    property SLiquidTrack pool: null
    readonly property real aspect: 39 / 24 // Of the switch in the shell, as all the numbers below
    readonly property alias lensItem: lens
    readonly property real thickness: upright ? width : height
    readonly property real span: upright ? height : width // Along the track
    readonly property real unit: thickness / 24
    readonly property var optics: ({ aspect: span / thickness, body: lens.body / thickness, growX: growX / thickness, growY: growY / thickness, overhang: overhang / thickness })
    property bool follow: false // true: springs to targetX, false: is always there (a slider)
    property real trackHeight: height
    property real fillX: 1e4 // End of the filled part, from the center of the knob
    property color fillColor: Theme.accent
    property color trackColor: Theme.track
    property real growX: (flows ? 21 : 26) * unit
    property real growY: (flows ? 12 : 14) * unit
    readonly property bool liquid: Theme.liquid
    // With the full liquid glass the fill inside the lens flows. The simpler effects keep the still lens
    readonly property bool flows: Theme.liquidGlass
    property real place: x // Along the track, its near end
    property real trackLength: 0
    property real overhang: 11 * unit // px, how far the flowing lens may reach past the end of the track. There it stops, in full size
    property real pull: 0 // px, how far past its place the pointer drags the flowing lens: it leaves the end of the track and springs back
    property real over: 0
    property real overSpeed: 0
    // From the center of the knob to the center of the lens
    readonly property real drift: {
        if (!flows || trackLength <= 0) return over;
        const center = place + span / 2, first = Math.min(trackLength / 2, lens.along / 2 - lens.pad - overhang);
        return Math.max(first, Math.min(trackLength - first, center)) - center + over;
    }
    function rubber(distance: real): real {
        return Math.sign(distance) * 3 * (1 - Math.exp(-Math.abs(distance) / 25)); // Never more than 3 px
    }

    // A click is shorter than the lens takes to swell. It stays open until it is whole and nearly at the other end, and closes as it comes in
    property bool flipping: false
    readonly property bool open: held || flipping

    property real position: 0
    property real positionSpeed: 0
    property real glass: 0
    property real glassSpeed: 0
    property real stretch: 0 // px along x, taken from y
    property real stretchSpeed: 0
    property real lastX: 0
    property real rush: 0 // Speed, -1 to 1. A spring: it swings over when the knob stops or turns
    property real rushSpeed: 0
    property real slosh: 0 // px, the fill swings after the knob
    property real sloshSpeed: 0
    property real time: 0
    property real life: 0 // Of the play of light: wakes with a press or a move, fades while the knob is held still

    // While held it is lifted over the window: it may cover its neighbours and shows them through the lens
    readonly property bool lifted: flows && ground !== null
    property Item ground: null
    property Item scene: null // What is under the lens
    property point spot // Center, on the ground
    function lift(): void {
        let below = root, top = root;
        while (top.parent) {
            below = top;
            top = top.parent;
        }
        if (top === root) return;
        scene = below;
        ground = top;
        SLiquid.knobBridge.open(root.parent, root, null);
    }
    function track(): void {
        if (!ground) return;
        spot = root.mapToItem(ground, width / 2 + (upright ? 0 : drift), height / 2 - (upright ? drift : 0));
        const w = lens.width - lens.pad * 2, h = lens.height - lens.pad * 2;
        SLiquid.knobBridge.update(Qt.rect(spot.x - w / 2, spot.y - h / 2, w, h), Math.min(w, h) / 2, Qt.rgba(1, 1, 1, 0.16), spot, glass);
    }
    function land(): void {
        flipping = false;
        if (!ground) return;
        ground = null;
        scene = null;
        SLiquid.knobBridge.close();
    }
    onVisibleChanged: if (!visible) land()
    onFlowsChanged: if (!flows) land()
    Component.onDestruction: land()

    x: upright ? 0 : follow ? position : targetX
    onHeldChanged: {
        if (held && flows && !ground) lift();
        if (held) life = 1;
        track();
        clock.running = true;
    }
    onPlaceChanged: {
        if (!flows || !held) return;
        track();
        clock.running = true;
    }
    onPullChanged: if (flows && held) clock.running = true
    onTargetXChanged: {
        if (!visible) return settle();
        if (follow && lifted) flipping = true;
        clock.running = true;
    }
    Component.onCompleted: settle()
    function settle(): void {
        position = targetX;
        lastX = flows ? place : targetX;
        positionSpeed = 0;
    }

    FrameAnimation {
        id: clock
        running: false
        onTriggered: {
            const total = Math.min(frameTime, 0.05) / Theme.slow, steps = Math.max(1, Math.ceil(total / 0.006)), dt = total / steps;
            const still = Theme.reduceMotion;
            if (still) root.settle();
            if (root.flipping && root.glass > 0.9 && Math.abs(root.targetX - root.position) < root.span / 4) root.flipping = false;
            const goal = root.open ? 1 : 0;
            Liquid.feel(Theme.springPace, Theme.springBounce, Theme.springDamping);
            const as = (k, c) => ({ k: k, c: c }), way = (root.held ? as : Liquid.tuned)(380, 29), swelling = still ? as(goal ? 520 : 300, 46) : Liquid.tuned(goal ? 520 : 300, goal ? 30 : 20);
            const hurry = Liquid.tuned(340, 17), swing = Liquid.tuned(260, 14), beyond = root.held ? as(420, 30) : Liquid.tuned(420, goal ? 30 : 19), pulled = Liquid.tuned(420, 20); // The finger is never followed slower
            for (let s = 0; s < steps; s++) {
                root.positionSpeed += ((root.targetX - root.position) * way.k - root.positionSpeed * way.c) * dt;
                root.position += root.positionSpeed * dt;
                root.glassSpeed += ((goal - root.glass) * swelling.k - root.glassSpeed * swelling.c) * dt;
                root.glass += root.glassSpeed * dt;
            }
            const at = root.flows ? root.place : root.x;
            const velocity = frameTime > 0 ? (at - root.lastX) / Math.min(frameTime, 0.05) : 0, speed = Math.abs(velocity);
            root.lastX = at;
            if (root.flows) {
                root.life += speed > 4 ? (1 - root.life) * (1 - Math.exp(-total * 12)) : -root.life * (1 - Math.exp(-total * 1.7));
                root.time += total * root.life;
                // An everyday drag is 100 to 300 px/s: it has to show, and a fast one must not run out of range
                const force = Math.tanh(velocity / 240), lag = -root.rush * root.span * 0.4;
                for (let s = 0; s < steps; s++) {
                    root.rushSpeed += ((force - root.rush) * hurry.k - root.rushSpeed * hurry.c) * dt;
                    root.rush += root.rushSpeed * dt;
                    root.sloshSpeed += ((lag - root.slosh) * swing.k - root.sloshSpeed * swing.c) * dt;
                    root.slosh += root.sloshSpeed * dt;
                    root.overSpeed += (((root.open ? root.pull : 0) - root.over) * beyond.k - root.overSpeed * beyond.c) * dt;
                    root.over += root.overSpeed * dt;
                }
            }
            const wide = still || !root.liquid ? 0 : root.flows ? root.span * 0.5 * Math.tanh(speed / 300) : Math.min(root.span * 0.35, speed * 0.02);
            for (let s = 0; s < steps; s++) {
                root.stretchSpeed += ((wide - root.stretch) * pulled.k - root.stretchSpeed * pulled.c) * dt;
                root.stretch += root.stretchSpeed * dt;
            }
            if (!(root.flows && root.open && root.life > 0.02) && Math.abs(root.targetX - root.position) < 0.05 && Math.abs(root.positionSpeed) < 1 && Math.abs(goal - root.glass) < 0.004
                    && Math.abs(root.glassSpeed) < 0.05 && Math.abs(root.stretch) < 0.05 && wide < 0.05 && Math.abs((root.open ? root.pull : 0) - root.over) < 0.1 && Math.abs(root.rush) < 0.01 && Math.abs(root.rushSpeed) < 0.1 && Math.abs(root.slosh) < 0.1 && Math.abs(root.sloshSpeed) < 2 && Math.abs(root.overSpeed) < 2 && Math.abs(root.stretchSpeed) < 0.5) {
                root.settle();
                root.glass = goal;
                root.stretch = root.glassSpeed = root.stretchSpeed = 0;
                root.rush = root.rushSpeed = root.slosh = root.sloshSpeed = root.overSpeed = root.life = 0;
                root.over = root.open ? root.pull : 0;
                if (!root.open) root.land();
                running = false;
            }
            root.track();
        }
    }

    Component { id: pictures; ShaderEffectSource {
        parent: root.ground
        visible: false
        sourceItem: root.scene
        sourceRect: Qt.rect(root.spot.x - width / 2 - (root.scene?.x ?? 0), root.spot.y - height / 2 - (root.scene?.y ?? 0), width, height)
        width: Math.ceil(lens.width + 80 * Math.max(1, Theme.glassBend)) // A stronger lens looks further around
        height: Math.ceil(lens.height + 80 * Math.max(1, Theme.glassBend))
        smooth: true
    } }
    Loader { id: picture; active: root.lifted; sourceComponent: pictures } // Only the lens in the air looks through it
    ShaderEffect {
        id: lens
        parent: root.lifted ? root.ground : root
        z: root.lifted ? 9001 : 0
        readonly property real swell: Theme.reduceMotion || !root.liquid ? 0 : root.glass
        readonly property real pad: 8
        readonly property real glass: Math.max(0, Math.min(1, root.glass))
        readonly property real dark: Theme.dark ? 1 : 0
        readonly property real trackHeight: root.trackHeight
        readonly property real fillX: root.fillX
        readonly property real body: root.unit * 28 // Height of the track of a switch with this thumb
        readonly property real upright: root.upright ? 1 : 0
        readonly property vector4d pool: root.pool?.now?.pool ?? Qt.vector4d(-1e4, root.place + root.span / 2 + root.fillX, 1e4, 0)
        readonly property vector4d blob: root.pool?.now?.drop ?? Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d neckA: root.pool?.now?.neckA ?? Qt.vector4d(0, 0, 0, 0)
        readonly property vector4d neckB: root.pool?.now?.neckB ?? Qt.vector4d(0, 0, 0, 1)
        readonly property size size: Qt.size(width, height)
        readonly property color fillColor: root.fillColor
        readonly property color trackColor: root.trackColor
        readonly property color baseColor: Theme.groupedBg
        readonly property size seen: Qt.size(picture.item?.width ?? 1, picture.item?.height ?? 1)
        readonly property var under: picture.item
        readonly property vector4d scene: { // The part of the picture that has something in it: past the edge of the window it is empty
            const r = picture.item?.sourceRect ?? Qt.rect(0, 0, 1, 1), w = root.scene?.width ?? 0, h = root.scene?.height ?? 0;
            return Qt.vector4d((1.5 - r.x) / r.width, (1.5 - r.y) / r.height, (w - 1.5 - r.x) / r.width, (h - 1.5 - r.y) / r.height);
        }
        readonly property real wide: root.flows ? root.growX * 1.2 : root.growX
        readonly property real high: root.flows ? root.growY * 1.3 : root.growY
        readonly property real speed: root.rush
        readonly property real slosh: root.slosh
        readonly property real time: root.time
        readonly property real life: root.life
        readonly property real bending: Theme.glassBend
        readonly property real gleam: Theme.glassRim
        readonly property real place: root.place + root.drift + root.span / 2
        readonly property real trackLength: root.trackLength
        x: (root.lifted ? root.spot.x : root.width / 2) - width / 2
        y: (root.lifted ? root.spot.y : root.height / 2) - height / 2
        readonly property real along: root.span + wide * swell + root.stretch + pad * 2
        readonly property real across: root.thickness + high * swell - root.stretch * 0.3 + pad * 2
        width: root.upright ? across : along
        height: root.upright ? along : across
        fragmentShader: Qt.resolvedUrl(root.lifted ? "../shaders/liquidLensFlow.frag.qsb" : "../shaders/liquidLens.frag.qsb")
    }
}
