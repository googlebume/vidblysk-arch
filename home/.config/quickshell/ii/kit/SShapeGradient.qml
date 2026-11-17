import QtQuick

/**
 * A gradient as a fill: linear, radial, elliptical, angular (conic is an angular one that goes all the way round).
 * Points are UnitPoint: Qt.point(0..1, 0..1). `stops`: colors, or [location, color] pairs, 8 at most.
 */
QtObject {
    property string type: "linear"
    property var stops: [Theme.accent, Qt.alpha(Theme.accent, 0)]
    property point startPoint: Qt.point(0.5, 0)
    property point endPoint: Qt.point(0.5, 1)
    property point center: Qt.point(0.5, 0.5)
    property real startRadius: 0 // px, parts of the size for elliptical
    property real endRadius: 100
    property real startAngle: 0 // Degrees clockwise from the right, as in SwiftUI
    property real endAngle: 360
    function stop(i: int): var {
        const n = stops.length, s = stops[Math.min(i, n - 1)];
        return Array.isArray(s) ? { at: s[0], color: s[1] } : { at: n > 1 ? Math.min(i, n - 1) / (n - 1) : 0, color: s };
    }
    function flat(at: real): color { // Color at a place of the ramp
        let a = stop(0);
        for (let i = 1; i < stops.length; i++) { const b = stop(i); if (at <= b.at) return Theme.mix(a.color, b.color, b.at > a.at ? Math.max(0, (at - a.at) / (b.at - a.at)) : 1); a = b; }
        return a.color;
    }
}
