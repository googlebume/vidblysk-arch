import QtQuick

/**
 * Base of the gestures. Put it into a view: it covers the parent and does not block clicks under it.
 * Stages: possible (nothing yet), began (may still become something), recognized, failed. All gestures see the pointer from
 * the first moment, and `rival`, the one with priority, holds this one back until it fails. See SGestureComposition.
 */
Item {
    id: root
    property string stage: "possible"
    property bool allowed: true // A sequence opens the second gesture only after the first
    property SGesture rival: null
    property alias acceptedButtons: tracker.acceptedButtons
    property alias cursorShape: tracker.cursorShape
    readonly property bool touching: tracker.active
    readonly property bool active: stage === "recognized"
    property point startLocation // Written by hand: a binding would lag behind `began`
    property point location
    property int modifiers: 0
    property var waiting: null // What to do if the rival fails
    signal began // Pointer down
    signal moved
    signal lifted
    signal recognized
    signal cancelled
    anchors.fill: parent

    /** Runs `action` now, or later if the rival gives up, or never */
    function claim(action: var): void {
        if (stage === "failed" || stage === "recognized") return;
        const run = () => { stage = "recognized"; recognized(); action(); };
        if (!rival || !rival.enabled || rival.stage === "failed" || rival.stage === "possible") run();
        else if (rival.stage === "began") waiting = run;
        else fail();
    }
    function fail(): void { waiting = null; if (stage === "began" || stage === "recognized") stage = "failed"; }
    function cancel(): void { if (stage === "possible" || stage === "failed") return; fail(); cancelled(); }
    /** The pointer is up and nothing is pending */
    function reset(): void { if (!waiting) stage = "possible"; }

    Connections {
        target: root.rival
        function onStageChanged() {
            const s = root.rival.stage;
            if (s === "recognized") root.cancel();
            else if (root.waiting && (s === "failed" || s === "possible")) { const run = root.waiting; root.waiting = null; run(); if (!root.touching) root.reset(); }
        }
    }
    PointHandler {
        id: tracker
        target: null
        acceptedButtons: Qt.LeftButton
        function read(): void { root.startLocation = point.pressPosition; root.location = point.position; root.modifiers = point.modifiers; }
        onActiveChanged: {
            read();
            if (active) { root.waiting = null; root.stage = "began"; root.began(); }
            else root.lifted();
        }
        onPointChanged: if (active) { read(); root.moved(); }
    }
}
