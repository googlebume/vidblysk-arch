import QtQuick
import "SLiquidTrack.js" as Liquid

/**
 * Movement of a knob that can be held: springs to `target`, follows it exactly while `grabbed`, goes on with the speed
 * of the release. `glass` is 0 at rest and 1 while held, `stretch` grows with speed. Stops by itself when all is still.
 * The lens stays open while the knob flies and closes as it comes in: one movement, it never stands there open.
 */
QtObject {
    id: root
    property real target: 0
    property real travel: 0 // Length of the way. When it changes, the target moves with the layout: the knob does not fly there
    property bool grabbed: false // The pointer moves the target
    property bool held: false // Pressed: a glass lens
    property real pull: 0 // px past the end of the track
    property real length: 20 // Of the knob, limits the stretch
    property bool visible: true
    property bool opens: false // Of a slider: a target that something else has moved opens the lens too
    readonly property real position: target + lag + over
    readonly property bool open: held || flying
    readonly property bool running: clock.running

    property real glass: 0
    property real stretch: 0
    property bool flying: false // A click is shorter than the lens takes to swell: it stays open until it is nearly there
    readonly property real leap: 3 // px. A shorter way is no flight: playback, a value that the model has rounded
    property bool own: false // The finger has moved it and it is not at rest yet: what the model answers is no news
    property real since: 0 // ms, when it came on the screen. The first values of a model come a moment later
    property real lag: 0 // From the target to the knob
    property real over: 0
    property real lagSpeed: 0
    property real glassSpeed: 0
    property real stretchSpeed: 0
    property real overSpeed: 0
    property real speed: 0
    property real lastPosition: 0
    property real lastTarget: 0
    property bool ready: false
    property bool laying: false

    function rubber(distance: real): real { return Math.sign(distance) * 6 * (1 - Math.exp(-Math.abs(distance) / 40)); }
    function fly(): void {
        if (Theme.reduceMotion || !visible) return;
        flying = true;
        clock.running = true;
    }
    function depart(): void { // Later than the change: a new size may have moved the target, then there is no way to go
        if (opens && !own && Math.abs(lag) >= leap && Date.now() - since > 300) fly();
    }
    function settle(): void { // At once, for a change of size
        lag = lagSpeed = over = overSpeed = stretch = stretchSpeed = speed = 0;
        lastTarget = target;
        lastPosition = position;
    }
    function laid(): void { laying = false; }
    onTravelChanged: { laying = true; settle(); Qt.callLater(laid); } // The target may come a moment before or after
    onTargetChanged: {
        const jump = target - lastTarget;
        lastTarget = target;
        if (!ready || laying || !visible || Theme.reduceMotion) return settle();
        if (!grabbed) lag -= jump; // Stays where it is, the spring brings it
        if (opens && Math.abs(jump) >= leap) Qt.callLater(depart); // Each step counts by itself: many small ones would add up
        clock.running = true;
    }
    onGrabbedChanged: {
        lagSpeed = grabbed ? 0 : Math.max(-1500, Math.min(1500, speed));
        clock.running = true;
    }
    onHeldChanged: {
        if (held) own = true;
        else if (Math.abs(lag) >= leap) fly(); // Let go on the way
        clock.running = true;
    }
    onPullChanged: clock.running = true
    onVisibleChanged: {
        since = Date.now();
        if (!visible) { flying = own = false; glass = glassSpeed = 0; settle(); clock.running = false; }
    }
    Component.onCompleted: { settle(); since = Date.now(); ready = true; }

    property FrameAnimation clock: FrameAnimation {
        running: false
        onTriggered: {
            const total = Math.min(frameTime, 0.05) / Theme.slow, steps = Math.max(1, Math.ceil(total / 0.004)), dt = total / steps;
            const still = Theme.reduceMotion, goal = root.open ? 1 : 0, past = root.held && !still ? root.pull : 0;
            if (total <= 0) return;
            if (still) root.settle();
            Liquid.feel(Theme.springPace, Theme.springBounce, Theme.springDamping);
            const as = (k, c) => ({ k: k, c: c }), way = (root.grabbed ? as : Liquid.tuned)(380, 31), swell = still ? as(goal ? 520 : 300, 46) : Liquid.tuned(goal ? 520 : 300, goal ? 30 : 22);
            const beyond = root.held ? as(420, 34) : Liquid.tuned(420, 22), pulled = Liquid.tuned(420, 24); // The finger is never followed slower
            const now = (root.position - root.lastPosition) / total;
            root.speed += (now - root.speed) * (1 - Math.exp(-total * 40));
            root.lastPosition = root.position;
            const wide = still ? 0 : root.length * 0.5 * Math.tanh(Math.abs(root.speed) / 700);
            for (let s = 0; s < steps; s++) {
                root.lagSpeed += (-root.lag * way.k - root.lagSpeed * way.c) * dt;
                root.lag += root.lagSpeed * dt;
                root.glassSpeed += ((goal - root.glass) * swell.k - root.glassSpeed * swell.c) * dt;
                root.glass += root.glassSpeed * dt;
                root.overSpeed += ((past - root.over) * beyond.k - root.overSpeed * beyond.c) * dt;
                root.over += root.overSpeed * dt;
                root.stretchSpeed += ((wide - root.stretch) * pulled.k - root.stretchSpeed * pulled.c) * dt;
                root.stretch += root.stretchSpeed * dt;
            }
            const arrived = Math.abs(root.lag) < 0.1 && Math.abs(root.lagSpeed) < 2;
            if (root.flying && root.glass > 0.9 && Math.abs(root.lag) < root.length / 4) root.flying = false;
            if (arrived && !root.flying && Math.abs(goal - root.glass) < 0.004 && Math.abs(root.glassSpeed) < 0.05 && Math.abs(root.stretch) < 0.05
                    && Math.abs(root.stretchSpeed) < 0.5 && Math.abs(past - root.over) < 0.05 && Math.abs(root.overSpeed) < 1 && Math.abs(root.speed) < 2) {
                root.settle();
                root.over = past;
                root.lastPosition = root.position;
                root.glass = goal;
                root.glassSpeed = 0;
                root.own = root.held;
                running = false;
            }
        }
    }
}
