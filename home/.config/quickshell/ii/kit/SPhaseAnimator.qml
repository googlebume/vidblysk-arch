import QtQuick
import "SAnimMath.js" as Anim

/**
 * PhaseAnimator(phases, trigger:). Read `phase`; every SAnimatedValue that depends on it moves with `animation(phase)`.
 * Without `trigger` it repeats while `running`. With `trigger` it goes through all phases once and stops at the first one.
 */
QtObject {
    id: root
    property var phases: []
    property var trigger: undefined
    property var animation: phase => Anim.smooth(0.5)
    property bool running: trigger === undefined
    property int index: 0
    readonly property var phase: phases[index]
    readonly property bool active: clock.running
    signal finished

    property bool ready: false
    function go(i: int): void {
        const a = Anim.resolve(animation(phases[i]));
        Anim.withAnimation(a, () => index = i);
        clock.interval = Math.max(16, (a?.duration ?? 0) * 1000 * Theme.slow);
        clock.restart();
    }
    function play(): void { if (phases.length > 1) go(1); }
    onTriggerChanged: if (ready) play()
    onRunningChanged: if (ready && running && !clock.running && !Theme.reduceMotion) play()
    Component.onCompleted: { ready = true; if (running && !Theme.reduceMotion && phases.length > 1) go(1); }
    readonly property Timer clock: Timer {
        onTriggered: {
            if (root.index === 0 && (!root.running || Theme.reduceMotion)) root.finished(); // Loops rest with less motion
            else root.go((root.index + 1) % root.phases.length);
        }
    }
    readonly property Connections watch: Connections {
        target: Theme
        function onReduceMotionChanged() { if (!Theme.reduceMotion && root.running && !root.clock.running) root.play(); }
    }
}
