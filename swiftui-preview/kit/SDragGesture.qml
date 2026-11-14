import QtQuick
import "SAnimMath.js" as Anim

/**
 * DragGesture(minimumDistance:). Read translation, velocity, predictedEndTranslation while `active`.
 * The speed comes from the last 90 ms: a pointer that stopped before the release throws nothing.
 */
SGesture {
    id: root
    property real minimumDistance: 10
    property string axis: "" // "", x, y: a drag along the other axis fails and is left for the scroll view
    property real decelerationRate: 0.998
    property point translation
    property point velocity
    property date time
    readonly property point predictedEndTranslation: Qt.point(translation.x + Anim.project(velocity.x, decelerationRate), translation.y + Anim.project(velocity.y, decelerationRate))
    readonly property point predictedEndLocation: Qt.point(startLocation.x + predictedEndTranslation.x, startLocation.y + predictedEndTranslation.y)
    signal started
    signal changed
    signal ended

    property var samples: []
    property point origin // In the coordinates of the window: the view may move under the pointer
    readonly property bool mayStart: allowed && (!rival || rival.stage !== "began")
    function sample(): void {
        const now = Date.now(), p = mapToItem(null, location.x, location.y);
        samples = samples.filter(s => now - s[0] < 200);
        samples.push([now, p.x, p.y]);
        translation = Qt.point(p.x - origin.x, p.y - origin.y);
        time = new Date(now);
    }
    function measure(): void { const v = Anim.velocityOf(samples, Date.now()); velocity = Qt.point(v[0], v[1]); }
    onBegan: { samples = []; origin = mapToItem(null, startLocation.x, startLocation.y); velocity = Qt.point(0, 0); sample(); }
    onMoved: {
        sample();
        measure();
        if (stage === "began" && mayStart && Math.hypot(translation.x, translation.y) >= minimumDistance) {
            if (axis !== "" && (axis === "x") !== (Math.abs(translation.x) >= Math.abs(translation.y))) { fail(); return; }
            claim(started);
        }
        if (active) changed();
    }
    onLifted: {
        measure();
        if (active) ended();
        else if (!waiting) fail();
        reset();
        translation = Qt.point(0, 0);
    }
    DragHandler { // Takes the pointer from the scroll view under it
        target: null
        dragThreshold: root.mayStart && root.stage !== "failed" ? Math.min(root.minimumDistance, 7) : 30000 // The largest Qt takes
        xAxis.enabled: root.axis !== "y"
        yAxis.enabled: root.axis !== "x"
    }
}
