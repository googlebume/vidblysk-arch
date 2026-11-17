import QtQuick

/** One direction of a plain Flickable, ListView or GridView for SScrollBar. It has no physics of its own: the view moves by itself, this one only reads and places. */
QtObject {
    id: root
    property Flickable flick: null
    property bool vertical: true
    property bool held: false // By the bar
    property real goal: 0
    property real place: 0
    readonly property real view: flick ? (vertical ? flick.height : flick.width) : 0
    readonly property real origin: flick ? (vertical ? flick.originY : flick.originX) : 0 // A ListView moves it
    readonly property real minimum: flick ? -(vertical ? flick.topMargin : flick.leftMargin) : 0
    readonly property real maximum: flick ? Math.max(minimum, (vertical ? flick.contentHeight + flick.bottomMargin : flick.contentWidth + flick.rightMargin) - view) : 0
    readonly property bool scrollable: maximum - minimum > 0.5
    readonly property real offset: flick ? (vertical ? flick.contentY : flick.contentX) - origin : 0
    readonly property real over: offset < minimum ? offset - minimum : offset > maximum ? offset - maximum : 0
    readonly property bool moving: flick !== null && (vertical ? flick.movingVertically : flick.movingHorizontally)
    readonly property bool springing: run.running
    readonly property string phase: held || moving ? "interacting" : springing ? "animating" : "idle"

    function clamp(v: real): real { return Math.max(minimum, Math.min(maximum, v)); }
    function put(v: real): void { if (vertical) flick.contentY = origin + v; else flick.contentX = origin + v; }
    function hold(v: real): void { run.stop(); if (!held) flick.cancelFlick(); held = true; put(clamp(v)); }
    function release(speed: var): void { held = false; }
    function scrollTo(to: real, animated: bool): void {
        flick.cancelFlick();
        run.stop();
        goal = clamp(to);
        if (!animated || Theme.reduceMotion) return put(goal);
        run.from = offset; run.to = goal;
        run.start();
    }
    onPlaceChanged: if (run.running) put(place)
    onMovingChanged: if (moving) run.stop() // The hand wins
    readonly property NumberAnimation run: NumberAnimation { target: root; property: "place"; duration: Theme.duration(260); easing.type: Easing.OutCubic }
}
