import QtQuick

/** TapGesture(count:), SpatialTapGesture: `tapped(at)` after `count` taps in one place. The pointer may slip a little. */
SGesture {
    id: root
    property int count: 1
    property real slack: 10
    property int done: 0
    property point lastPlace
    readonly property int interval: Application.styleHints.mouseDoubleClickInterval
    signal tapped(point at)

    onBegan: {
        pause.stop();
        if (done > 0 && Math.hypot(startLocation.x - lastPlace.x, startLocation.y - lastPlace.y) > slack * 2) done = 0;
    }
    onMoved: if (stage === "began" && Math.hypot(location.x - startLocation.x, location.y - startLocation.y) > slack) { done = 0; fail(); }
    onLifted: {
        if (stage !== "began" || !allowed) { done = 0; if (stage !== "failed") fail(); reset(); return; }
        lastPlace = startLocation;
        if (++done < count) { pause.start(); return; } // Still possible: a rival waits for this moment
        done = 0;
        const at = lastPlace;
        claim(() => tapped(at));
        if (!waiting) reset();
    }
    onCancelled: { done = 0; pause.stop(); }
    Timer { id: pause; interval: root.interval; onTriggered: { root.done = 0; root.fail(); root.reset(); } }
}
