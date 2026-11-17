import QtQuick

/** Swipe back: a drag from the leading edge, or two fingers to the right on a touchpad. Tells the way and the speed, decides nothing. */
Item {
    id: root
    property real edge: 22
    property bool anywhere: false // A touch or a mouse may begin at any place, for pages
    property bool both: false // Also to the left
    readonly property bool active: drag.active || wheel.running
    signal began
    signal moved(real dx)
    signal ended(real dx, real velocity)
    Component.onDestruction: drag.parent = root // Back to its owner, or Qt keeps 2 KB of each
    DragHandler {
        id: drag
        parent: root.parent ?? root // Never null: without an owner the garbage collector takes it
        target: null
        enabled: root.enabled
        yAxis.enabled: false
        margin: 0
        dragThreshold: 6
        grabPermissions: PointerHandler.CanTakeOverFromAnything
        property bool mine: false
        onActiveChanged: {
            if (active) {
                mine = root.anywhere || centroid.pressPosition.x <= root.edge;
                if (mine) root.began();
            } else if (mine) { mine = false; root.ended(last, centroid.velocity.x); }
        }
        property real last: 0
        onActiveTranslationChanged: if (active && mine) { last = activeTranslation.x; root.moved(last); }
    }
    // Lies under the content of the page: only what the page did not take
    property real sum: 0
    property real speed: 0
    property real at: 0
    property bool refused: false
    function take(e: var): void {
        const dx = e.pixelDelta.x;
        e.accepted = false;
        if (!root.enabled || dx === 0) return;
        const now = Date.now(), fresh = now - at > 160;
        const seconds = Math.max(0.004, (now - at) / 1000);
        at = now;
        if (fresh) refused = Math.abs(e.pixelDelta.y) > Math.abs(dx) || (dx < 0 && !both);
        if (refused) return;
        e.accepted = true;
        if (!wheel.running) { sum = 0; speed = 0; root.began(); }
        sum += dx;
        if (!fresh) speed += (dx / seconds - speed) * 0.4;
        root.moved(sum);
        wheel.restart();
    }
    Timer { id: wheel; interval: 90; onTriggered: root.ended(root.sum, root.speed) }
}
