import QtQuick

/** RotateGesture: two fingers around each other on a touch screen or a touchpad. A mouse has Shift and the wheel. `angle` is in degrees. */
Item {
    id: root
    property real minimumAngleDelta: 1
    readonly property bool active: (pinch.active && begun) || wheel.busy
    property real angle: 0
    property real velocity: 0
    property point startAnchor: Qt.point(0.5, 0.5)
    property bool begun: false
    property real last: 0
    signal started
    signal changed
    signal ended
    anchors.fill: parent

    function begin(at: point): void { angle = 0; velocity = 0; last = Date.now(); startAnchor = Qt.point(at.x / width, at.y / height); }
    function update(to: real): void {
        const now = Date.now(), dt = Math.max(8, now - last) / 1000;
        velocity = velocity * 0.5 + (to - angle) / dt * 0.5;
        angle = to;
        last = now;
        changed();
    }
    function finish(): void { if (Date.now() - last > 80) velocity = 0; ended(); angle = 0; velocity = 0; }
    PinchHandler {
        id: pinch
        target: null
        scaleAxis.enabled: false
        xAxis.enabled: false
        yAxis.enabled: false
        grabPermissions: PointerHandler.CanTakeOverFromAnything | PointerHandler.ApprovesTakeOverByAnything
        onActiveChanged: if (active) { root.begun = false; root.begin(centroid.position); } else if (root.begun) { root.begun = false; root.finish(); }
        onActiveRotationChanged: {
            if (!active) return;
            if (!root.begun && Math.abs(activeRotation) >= root.minimumAngleDelta) { root.begun = true; root.started(); }
            if (root.begun) root.update(activeRotation);
        }
    }
    WheelHandler {
        id: wheel
        property bool busy: false
        acceptedModifiers: Qt.ShiftModifier
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        target: null
        onWheel: event => {
            if (!busy) { root.begin(Qt.point(event.x, event.y)); busy = true; root.started(); }
            root.update(root.angle + (event.angleDelta.y || event.angleDelta.x) / 8);
            quiet.restart();
        }
    }
    Timer { id: quiet; interval: 180; onTriggered: { wheel.busy = false; root.finish(); } }
}
