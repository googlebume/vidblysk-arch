import QtQuick

/**
 * The light of the pointer for a glass surface: `point` runs after the pointer with a delay, `glow` says how much of it is there.
 * Put it inside the surface, with the same size. Works only while the light moves.
 */
Item {
    id: root
    property bool flows: Theme.liquidGlass && visible && Math.min(width, height) >= 20
    property real margin: 30 // The light begins this far from the surface
    property real glow: 0
    property point point
    readonly property alias moving: clock.running
    onFlowsChanged: if (!flows) glow = 0

    readonly property Item everything: Window.contentItem ?? null
    HoverHandler { // On the whole window: a handler here would take the hover from what is under the glass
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
        return at.x > -margin && at.y > -margin && at.x < width + margin && at.y < height + margin ? at : null;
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
            const at = root.pointerAt(), to = at ?? root.point, goal = at ? 1 : 0, time = Math.min(frameTime, 0.05) / Theme.slow;
            const dx = to.x - root.point.x, dy = to.y - root.point.y, follow = 1 - Math.exp(-time * 9);
            root.point = Qt.point(root.point.x + dx * follow, root.point.y + dy * follow);
            root.glow += (goal - root.glow) * (1 - Math.exp(-time * (at ? 8 : 4)));
            if (Math.abs(dx) + Math.abs(dy) < 0.3 && Math.abs(goal - root.glow) < 0.004) {
                root.glow = goal;
                stop();
            }
        }
    }
}
