import QtQuick

/** LongPressGesture(minimumDuration:maximumDistance:). `progress` grows while it is held; moving away or an early release cancels. */
SGesture {
    id: root
    property real minimumDuration: 0.5
    property real maximumDistance: 10
    property real progress: 0
    readonly property bool pressing: stage === "began" && touching // onPressingChanged of onLongPressGesture
    signal held(point at) // .onEnded

    onBegan: { progress = 0; if (allowed) clock.start(); }
    onMoved: if (stage === "began" && Math.hypot(location.x - startLocation.x, location.y - startLocation.y) > maximumDistance) cancel()
    onStageChanged: if (stage === "failed" || stage === "possible") { clock.stop(); progress = 0; }
    onLifted: { if (stage === "began" && !waiting) cancel(); reset(); }
    FrameAnimation { // The progress of a finger that waits: real time, also with less motion
        id: clock
        onTriggered: {
            root.progress = Math.min(1, elapsedTime / root.minimumDuration);
            if (root.progress < 1) return;
            stop();
            const at = root.startLocation;
            root.claim(() => root.held(at));
        }
    }
}
