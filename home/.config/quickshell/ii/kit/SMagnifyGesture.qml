import QtQuick

/**
 * MagnifyGesture: pinch on a touch screen or a touchpad. A mouse has Ctrl and the wheel.
 * `magnification` is 1 at the start. `startAnchor` is where the fingers are, from 0 to 1.
 */
Item {
    id: root
    property real minimumScaleDelta: 0.01
    readonly property bool active: (pinch.active && begun) || wheel.busy
    property real magnification: 1
    property real velocity: 0
    property point startAnchor: Qt.point(0.5, 0.5)
    property bool begun: false
    property real last: 0
    signal started
    signal changed
    signal ended
    anchors.fill: parent

    function begin(at: point): void { magnification = 1; velocity = 0; last = Date.now(); startAnchor = Qt.point(at.x / width, at.y / height); }
    function update(to: real): void {
        const now = Date.now(), dt = Math.max(8, now - last) / 1000;
        velocity = velocity * 0.5 + (to - magnification) / dt * 0.5;
        magnification = to;
        last = now;
        changed();
    }
    function finish(): void { if (Date.now() - last > 80) velocity = 0; ended(); magnification = 1; velocity = 0; }
    PinchHandler {
        id: pinch
        target: null
        rotationAxis.enabled: false
        xAxis.enabled: false
        yAxis.enabled: false
        onActiveChanged: if (active) { root.begun = false; root.begin(centroid.position); } else if (root.begun) { root.begun = false; root.finish(); }
        onActiveScaleChanged: {
            if (!active) return;
            if (!root.begun && Math.abs(activeScale - 1) >= root.minimumScaleDelta) { root.begun = true; root.started(); }
            if (root.begun) root.update(activeScale);
        }
    }
    WheelHandler {
        id: wheel
        property bool busy: false
        acceptedModifiers: Qt.ControlModifier
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        target: null
        onWheel: event => {
            if (!busy) { root.begin(Qt.point(event.x, event.y)); busy = true; root.started(); }
            root.update(root.magnification * Math.pow(1.0014, event.angleDelta.y || event.angleDelta.x));
            quiet.restart();
        }
    }
    Timer { id: quiet; interval: 180; onTriggered: { wheel.busy = false; root.finish(); } } // A wheel does not say when it ends
}
