import QtQuick
import "SAnimMath.js" as Anim

/**
 * KeyframeAnimator(initialValue:trigger:content:keyframes:). Every key of `initialValue` can have its own track.
 *   tracks: ({ scale: [Anim.springKeyframe(1.4, 0.2), Anim.cubicKeyframe(1, 0.4)], angle: [Anim.linearKeyframe(20, 0.1)] })
 * Read `value.scale`. A new start goes on from the present value. For a look at one moment: `at(seconds)`.
 */
QtObject {
    id: root
    property var initialValue: ({})
    property var tracks: ({})
    property var trigger: undefined
    property bool repeating: false
    property var value: initialValue
    property real time: 0
    readonly property real duration: Math.max(0, ...Object.values(timelines).map(t => t.duration))
    readonly property bool running: clock.running
    signal finished

    property var timelines: build(initialValue)
    property bool ready: false
    function build(start: var): var {
        const all = {};
        for (const key in tracks) all[key] = Anim.keyframeTrack(start[key], tracks[key]);
        return all;
    }
    function at(seconds: real): var {
        const now = Object.assign({}, initialValue);
        for (const key in timelines) now[key] = timelines[key].at(seconds);
        return now;
    }
    function play(): void {
        timelines = build(value);
        if (Theme.reduceMotion) { value = at(duration); finished(); return; }
        time = 0;
        clock.start();
    }
    function stop(): void { clock.stop(); }
    onTriggerChanged: if (ready) play()
    onRepeatingChanged: if (ready && repeating) play()
    onTracksChanged: if (ready && !clock.running) timelines = build(value)
    Component.onCompleted: { ready = true; if (repeating) play(); }
    readonly property FrameAnimation clock: FrameAnimation {
        onTriggered: {
            root.time += Math.min(0.25, frameTime) / Theme.slow;
            root.value = root.at(Math.min(root.time, root.duration));
            if (root.time < root.duration) return;
            stop();
            root.finished();
            if (root.repeating) root.play();
        }
    }
}
