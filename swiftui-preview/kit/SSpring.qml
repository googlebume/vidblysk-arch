import QtQuick

/**
 * Animation.spring(response:dampingFraction:). Keeps its speed when it is redirected.
 * Use as `Behavior on x { SSpring {} }`. Set epsilon to about 1/1000 of the range: 0.001 for scale and opacity.
 * .smooth: 0.5, 1   .snappy: 0.5, 0.85   .bouncy: 0.5, 0.7   .interactiveSpring: 0.15, 0.86
 */
SpringAnimation {
    property real response: 0.35
    property real dampingFraction: 1
    readonly property real pace: (Theme.reduceMotion ? 0.12 : Math.max(0.1, response * Theme.springPace)) * Theme.slow
    readonly property real omega: 2 * Math.PI / pace
    // Qt steps every 16 ms: velocity += spring * distance - damping * velocity. These two give the steps
    // the same decay and the same swing as the real spring has, so the overshoot is exact at any response
    readonly property real zeta: Theme.reduceMotion ? 1 : Math.min(1, Theme.springDamping(dampingFraction))
    readonly property real decay: Math.exp(-zeta * omega * 0.016)
    damping: 1 - decay * decay
    spring: (1 + decay * decay - 2 * decay * Math.cos(omega * 0.016 * Math.sqrt(1 - zeta * zeta))) / 0.016
    epsilon: 0.05
}
