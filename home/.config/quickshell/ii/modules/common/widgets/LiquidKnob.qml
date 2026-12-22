import QtQuick
import Quickshell
import qs.modules.common

/**
 * Knob of a slider or a switch in the Apple mode: a white capsule that swells into a glass lens while held
 * and stretches along its way. The size of the item is the size at rest.
 */
Item {
    id: root
    property bool held: false
    property real targetX: 0
    property bool follow: false // true: springs to targetX, false: is always there (a slider)
    property real trackHeight: height
    property real fillX: 1e4 // End of the filled part, from the center of the knob
    property color fillColor: Appearance.colors.colPrimary
    property color trackColor: Appearance.colors.colFillActive
    property real growX: 10
    property real growY: 10
    readonly property bool liquid: Appearance.appleOptions.motion.liquidPress
    // With the full liquid glass the fill inside the lens flows. The simpler effects keep the still lens
    readonly property bool flows: Appearance.liquidGlass
    property real place: x // Along the track. A slider moves the parent of the knob, so it sets this
    property real trackLength: 0
    property real pull: 0 // px, how far past its place the pointer drags the flowing lens: it leaves the end of the track and springs back
    property real over: 0
    property real overSpeed: 0
    function rubber(distance: real): real {
        return Math.sign(distance) * 5 * (1 - Math.exp(-Math.abs(distance) / 25)); // Never more than 5 px
    }

    property real position: 0
    property real positionSpeed: 0
    property real glass: 0
    property real glassSpeed: 0
    property real stretch: 0 // px along x, taken from y
    property real stretchSpeed: 0
    property real lastX: 0
    property real rush: 0 // Speed, -1 to 1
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
        Liquid.knobBridge.open(root.parent, root, null);
    }
    function track(): void {
        if (!ground) return;
        spot = root.mapToItem(ground, width / 2 + over, height / 2);
        const w = lens.width - lens.pad * 2, h = lens.height - lens.pad * 2;
        Liquid.knobBridge.update(Qt.rect(spot.x - w / 2, spot.y - h / 2, w, h), h / 2, Qt.rgba(1, 1, 1, 0.16), spot, glass);
    }
    function land(): void {
        if (!ground) return;
        ground = null;
        scene = null;
        Liquid.knobBridge.close();
    }
    onVisibleChanged: if (!visible) land()
    onFlowsChanged: if (!flows) land()
    Component.onDestruction: land()

    x: follow ? position : targetX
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
    onTargetXChanged: if (visible) clock.running = true; else settle()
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
            const total = Math.min(frameTime, 0.05) * Appearance.motionSpeed, steps = Math.max(1, Math.ceil(total / 0.006)), dt = total / steps;
            const still = Appearance.reduceMotion;
            if (still) root.settle();
            const goal = root.held ? 1 : 0;
            for (let s = 0; s < steps; s++) {
                root.positionSpeed += ((root.targetX - root.position) * 380 - root.positionSpeed * 29) * dt;
                root.position += root.positionSpeed * dt;
                root.glassSpeed += ((goal - root.glass) * (root.held ? 520 : 300) - root.glassSpeed * (still ? 46 : root.held ? 30 : 20)) * dt;
                root.glass += root.glassSpeed * dt;
            }
            const at = root.flows ? root.place : root.x;
            const velocity = frameTime > 0 ? (at - root.lastX) / Math.min(frameTime, 0.05) : 0, speed = Math.abs(velocity);
            root.lastX = at;
            if (root.flows) {
                root.life += speed > 4 ? (1 - root.life) * (1 - Math.exp(-total * 12)) : -root.life * (1 - Math.exp(-total * 1.7));
                root.time += total * root.life;
                root.rush += (Math.max(-1, Math.min(1, velocity / 420)) - root.rush) * (1 - Math.exp(-total * 14));
                const lag = -root.rush * root.width * 0.55;
                for (let s = 0; s < steps; s++) {
                    root.sloshSpeed += ((lag - root.slosh) * 260 - root.sloshSpeed * 8) * dt;
                    root.slosh += root.sloshSpeed * dt;
                    root.overSpeed += (((root.held ? root.pull : 0) - root.over) * 420 - root.overSpeed * (root.held ? 30 : 19)) * dt;
                    root.over += root.overSpeed * dt;
                }
            }
            const wide = still || !root.liquid ? 0 : Math.min(root.width * 0.35, speed * 0.02);
            for (let s = 0; s < steps; s++) {
                root.stretchSpeed += ((wide - root.stretch) * 420 - root.stretchSpeed * 20) * dt;
                root.stretch += root.stretchSpeed * dt;
            }
            if (!(root.flows && root.held && root.life > 0.02) && Math.abs(root.targetX - root.position) < 0.05 && Math.abs(root.positionSpeed) < 1 && Math.abs(goal - root.glass) < 0.004
                    && Math.abs(root.glassSpeed) < 0.05 && Math.abs(root.stretch) < 0.05 && wide < 0.05 && Math.abs((root.held ? root.pull : 0) - root.over) < 0.1 && Math.abs(root.slosh) < 0.1 && Math.abs(root.sloshSpeed) < 2 && Math.abs(root.overSpeed) < 2 && Math.abs(root.stretchSpeed) < 0.5) {
                root.settle();
                root.glass = goal;
                root.stretch = root.glassSpeed = root.stretchSpeed = 0;
                root.rush = root.slosh = root.sloshSpeed = root.overSpeed = root.life = 0;
                root.over = root.held ? root.pull : 0;
                if (!root.held) root.land();
                running = false;
            }
            root.track();
        }
    }

    ShaderEffectSource {
        id: picture
        parent: root.lifted ? root.ground : root
        visible: false
        sourceItem: root.lifted ? root.scene : null
        sourceRect: Qt.rect(root.spot.x - width / 2 - (root.scene?.x ?? 0), root.spot.y - height / 2 - (root.scene?.y ?? 0), width, height)
        width: Math.ceil(lens.width + 80)
        height: Math.ceil(lens.height + 80)
        smooth: true
    }
    ShaderEffect {
        id: lens
        parent: root.lifted ? root.ground : root
        z: root.lifted ? 9001 : 0
        readonly property real swell: Appearance.reduceMotion || !root.liquid ? 0 : root.glass
        readonly property real pad: 8
        readonly property real glass: Math.max(0, Math.min(1, root.glass))
        readonly property real dark: Appearance.m3colors.darkmode ? 1 : 0
        readonly property real trackHeight: root.trackHeight
        readonly property real fillX: root.fillX - (root.lifted && root.fillX < 1e3 ? root.over : 0)
        readonly property size size: Qt.size(width, height)
        readonly property color fillColor: root.fillColor
        readonly property color trackColor: root.trackColor
        readonly property color baseColor: Appearance.colors.colLayer1Base
        readonly property size seen: Qt.size(picture.width, picture.height)
        readonly property var under: picture
        readonly property real wide: root.flows ? root.growX * 1.2 : root.growX
        readonly property real high: root.flows ? root.growY * 1.3 : root.growY
        readonly property real speed: root.rush
        readonly property real slosh: root.slosh
        readonly property real time: root.time
        readonly property real life: root.life
        readonly property real place: root.place + root.over + root.width / 2
        readonly property real trackLength: root.trackLength
        x: (root.lifted ? root.spot.x : root.width / 2) - width / 2
        y: (root.lifted ? root.spot.y : root.height / 2) - height / 2
        width: root.width + wide * swell + root.stretch + pad * 2
        height: root.height + high * swell - root.stretch * 0.3 + pad * 2
        fragmentShader: Quickshell.shellPath(root.lifted ? "assets/shaders/liquidLensFlow.frag.qsb" : "assets/shaders/liquidLens.frag.qsb")
    }
}
