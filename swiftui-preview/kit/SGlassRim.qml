import QtQuick

/**
 * Put inside a rounded rectangle to give it the edge light of Liquid Glass.
 * With the full liquid glass the light runs along the edge after the pointer. It repaints only while the light moves.
 */
ShaderEffect {
    id: root
    property real radius: parent?.radius ?? 0
    property vector4d corners: Qt.vector4d(radius, radius, radius, radius) // top left, top right, bottom right, bottom left
    property real strength: Theme.dark ? 0.42 : 0.9
    readonly property real gleam: strength * Theme.glassRim
    readonly property size size: Qt.size(width, height)

    property bool specular: true // The light that runs after the pointer
    readonly property bool flows: specular && Theme.liquidGlass && visible && Math.min(width, height) >= 24
    property real glow: 0 // How much of the light of the pointer is there
    property point point
    readonly property alias moving: clock.running
    property real joints: 0 // Set by LiquidBridge while a pressed neighbour flows into this one
    property matrix4x4 boxesA
    property matrix4x4 boxesB
    property matrix4x4 boxesC
    property matrix4x4 infosA
    property matrix4x4 infosB
    property matrix4x4 infosC
    onFlowsChanged: if (!flows) glow = 0

    readonly property Item everything: Window.contentItem ?? null
    HoverHandler { // On the whole window: a handler here would take the hover from what is under the rim
        id: hover
        parent: root.everything ?? root // Never null: without an owner the garbage collector takes it
        enabled: root.flows
        onHoveredChanged: root.look()
        onPointChanged: root.look()
    }
    Component.onDestruction: hover.parent = root // Back to its owner, or Qt keeps 2 KB of each
    function pointerAt(): var { // null: far from this surface
        if (!hover.hovered || !everything) return null;
        const at = mapFromItem(everything, hover.point.position);
        return at.x > -30 && at.y > -30 && at.x < width + 30 && at.y < height + 30 ? at : null;
    }
    function look(): void {
        if (!flows || clock.running) return;
        const at = pointerAt();
        if (!at && glow === 0) return;
        // Qt repeats the hover after every frame. Starting on that would draw for ever
        if (at && glow === 1 && Math.abs(at.x - point.x) + Math.abs(at.y - point.y) < 0.3) return;
        if (at && glow === 0) point = Qt.point(at.x, at.y);
        clock.running = true;
    }
    FrameAnimation {
        id: clock
        running: false
        onTriggered: {
            if (!root.flows) return stop();
            const at = root.pointerAt(), to = at ?? root.point, goal = at ? 1 : 0, time = Math.min(frameTime, 0.05);
            const dx = to.x - root.point.x, dy = to.y - root.point.y, follow = 1 - Math.exp(-time * 9);
            root.point = Qt.point(root.point.x + dx * follow, root.point.y + dy * follow);
            root.glow += (goal - root.glow) * (1 - Math.exp(-time * (at ? 8 : 4)));
            if (Math.abs(dx) + Math.abs(dy) < 0.3 && Math.abs(goal - root.glow) < 0.004) {
                root.glow = goal;
                stop();
            }
        }
    }

    anchors.fill: parent
    anchors.margins: parent?.border?.width ?? 0
    z: 100
    visible: !Theme.increaseContrast
    fragmentShader: Qt.resolvedUrl("../shaders/glassRim.frag.qsb")
}
