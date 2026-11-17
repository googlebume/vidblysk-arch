import QtQuick

/** Physics of one direction of SScrollView: follows the finger, momentum, rubber band, snapping, springs to a target. */
QtObject {
    id: root
    property real view: 0
    property real content: 0
    property real insetStart: 0 // Bars and margins: the content can scroll out from under them
    property real insetEnd: 0
    property bool bounces: true
    property real anchor: 0 // .defaultScrollAnchor: 0 start, 0.5 center, 1 end
    property var snap: null // (projected end, start of the gesture) => target
    property var steps: null // () => places of the targets: a key or a notch goes to the next one
    property real glide: 0.5 // Seconds. 0.5 is .normal deceleration, 0.1 is .fast
    readonly property real minimum: -insetStart
    readonly property real maximum: Math.max(minimum, content + insetEnd - view)
    readonly property bool scrollable: maximum - minimum > 0.5
    readonly property real over: offset < minimum ? offset - minimum : offset > maximum ? offset - maximum : 0
    property real offset: 0
    property real velocity: 0
    property string phase: "idle" // idle, interacting, decelerating, animating
    property bool touched: false // Until the first scroll the content stays at its anchor
    property bool springing: false
    property real goal: 0
    property real response: 0.45
    property real raw: 0
    property real startedAt: 0
    signal settled

    function clamp(v: real): real { return Math.max(minimum, Math.min(maximum, v)); }
    // The further past the edge, the harder it goes
    function rubber(v: real): real {
        const edge = clamp(v), past = Math.abs(v - edge), size = Math.max(1, view);
        return edge + Math.sign(v - edge) * (1 - 1 / (past * 0.55 / size + 1)) * size * (bounces ? 1 : 0);
    }
    function unrubber(v: real): real {
        const edge = clamp(v), size = Math.max(1, view), part = Math.min(0.95, Math.abs(v - edge) / size);
        return edge + Math.sign(v - edge) * (1 / (1 - part) - 1) * size / 0.55;
    }
    function hold(v: real): void { touched = true; springing = false; velocity = 0; phase = "interacting"; offset = clamp(v); } // By the bar
    function begin(): void {
        touched = true; springing = false; velocity = 0;
        raw = unrubber(offset); startedAt = offset;
        phase = "interacting";
    }
    function drag(delta: real, seconds: real): void {
        raw += delta;
        offset = rubber(raw);
        if (seconds > 0) velocity += (delta / Math.max(0.004, seconds) - velocity) * 0.45;
    }
    function release(speed: var): void {
        if (speed !== undefined) velocity = speed;
        velocity = Math.max(-6000, Math.min(6000, velocity));
        if (over !== 0) return spring(clamp(offset), 0.45, "decelerating");
        if (snap) return spring(clamp(snap(clamp(offset + velocity * glide), startedAt)), 0.42, "decelerating");
        if (Math.abs(velocity) < 25) return stop();
        springing = false;
        phase = "decelerating";
    }
    function spring(to: real, response_: real, phase_: string): void {
        touched = true;
        // A notch of a wheel is the hand: the taste for slow springs must not hold it back
        goal = to; response = Math.max(0.05, response_ * (phase_ === "interacting" ? 1 : Theme.springPace)); springing = true; phase = phase_;
        if (Math.abs(offset - goal) < 0.3 && Math.abs(velocity) < 10) { offset = goal; stop(); }
    }
    function scrollTo(to: real, animated: bool): void {
        touched = true;
        if (animated && !Theme.reduceMotion) spring(clamp(to), 0.5, "animating");
        else { offset = clamp(to); stop(); }
    }
    // A notch of a wheel goes softly to its place, more notches move the place further
    function notch(delta: real): void {
        const from = springing && phase !== "idle" ? goal : offset;
        if (steps) {
            const list = steps().map(clamp), next = delta > 0 ? list.filter(t => t > from + 1) : list.filter(t => t < from - 1);
            spring(next.length ? (delta > 0 ? Math.min(...next) : Math.max(...next)) : delta > 0 ? maximum : minimum, 0.38, "decelerating");
        } else if (snap) { if (!springing) spring(clamp(snap(from + Math.sign(delta) * Math.max(Math.abs(delta), view * 0.55), from)), 0.42, "decelerating"); }
        else if (Theme.reduceMotion) { touched = true; offset = clamp(from + delta); stop(); }
        else spring(clamp(from + delta), 0.2, "interacting");
    }
    function stop(): void {
        const was = phase;
        velocity = 0; springing = false; phase = "idle";
        if (was !== "idle") settled();
    }
    function step(dt: real): void {
        if (springing) {
            const w = 2 * Math.PI / response, d = offset - goal, c = velocity + w * d, e = Math.exp(-w * dt);
            velocity = (velocity - w * c * dt) * e;
            offset = goal + (d + c * dt) * e;
            if (Math.abs(offset - goal) < 0.2 && Math.abs(velocity) < 4) { offset = goal; stop(); }
        } else if (phase === "decelerating") {
            const e = Math.exp(-dt / glide);
            offset += velocity * glide * (1 - e);
            velocity *= e;
            if (over !== 0) {
                if (bounces) spring(clamp(offset), 0.35, "decelerating");
                else { offset = clamp(offset); stop(); }
            } else if (Math.abs(velocity) < 6) stop();
        }
    }
    function resettle(): void {
        if (phase !== "idle") { if (springing) goal = clamp(goal); return; }
        if (touched && offset < minimum - 1 && atEnd === false) return spring(minimum, 0.4, "decelerating"); // The bar at the start went away
        offset = touched ? clamp(offset) : minimum + (maximum - minimum) * anchor;
    }
    property bool atEnd: false // Before the change of size. A chat stays at its last message
    onOffsetChanged: atEnd = offset >= maximum - 1
    onMaximumChanged: { if (touched && atEnd && anchor === 1 && phase === "idle") offset = maximum; else resettle(); atEnd = offset >= maximum - 1; }
    onMinimumChanged: resettle()
    onAnchorChanged: resettle()
    readonly property FrameAnimation clock: FrameAnimation {
        running: root.springing || root.phase === "decelerating"
        onTriggered: root.step(Math.min(frameTime, 0.05) / Theme.slow)
    }
}
