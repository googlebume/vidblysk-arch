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

    property real position: 0
    property real positionSpeed: 0
    property real glass: 0
    property real glassSpeed: 0
    property real stretch: 0 // px along x, taken from y
    property real stretchSpeed: 0
    property real lastX: 0

    x: follow ? position : targetX
    onHeldChanged: clock.running = true
    onTargetXChanged: if (visible) clock.running = true; else settle()
    Component.onCompleted: settle()
    function settle(): void {
        position = lastX = targetX;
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
            const speed = frameTime > 0 ? Math.abs(root.x - root.lastX) / Math.min(frameTime, 0.05) : 0;
            root.lastX = root.x;
            const pull = still || !root.liquid ? 0 : Math.min(root.width * 0.35, speed * 0.02);
            for (let s = 0; s < steps; s++) {
                root.stretchSpeed += ((pull - root.stretch) * 420 - root.stretchSpeed * 20) * dt;
                root.stretch += root.stretchSpeed * dt;
            }
            if (Math.abs(root.targetX - root.position) < 0.05 && Math.abs(root.positionSpeed) < 1 && Math.abs(goal - root.glass) < 0.004
                    && Math.abs(root.glassSpeed) < 0.05 && Math.abs(root.stretch) < 0.05 && pull < 0.05 && Math.abs(root.stretchSpeed) < 0.5) {
                root.settle();
                root.glass = goal;
                root.stretch = root.glassSpeed = root.stretchSpeed = 0;
                running = false;
            }
        }
    }

    ShaderEffect {
        readonly property real swell: Appearance.reduceMotion || !root.liquid ? 0 : root.glass
        readonly property real pad: 8
        readonly property real glass: Math.max(0, Math.min(1, root.glass))
        readonly property real dark: Appearance.m3colors.darkmode ? 1 : 0
        readonly property real trackHeight: root.trackHeight
        readonly property real fillX: root.fillX
        readonly property size size: Qt.size(width, height)
        readonly property color fillColor: root.fillColor
        readonly property color trackColor: root.trackColor
        readonly property color baseColor: Appearance.colors.colLayer1Base
        anchors.centerIn: parent
        width: root.width + root.growX * swell + root.stretch + pad * 2
        height: root.height + root.growY * swell - root.stretch * 0.3 + pad * 2
        fragmentShader: Quickshell.shellPath("assets/shaders/liquidLens.frag.qsb")
    }
}
