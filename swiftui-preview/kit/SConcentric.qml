import QtQuick

/**
 * ConcentricRectangle: every corner has the center of the corner of the container. The nearer to the edge, the rounder; far from it `minimum` stays.
 * `container` is any item with `radius`, without it the nearest parent that has one.
 */
Rectangle {
    id: root
    property Item container: { let p = parent; while (p && !(p.radius > 0)) p = p.parent; return p; }
    property real minimum: 0 // .concentric(minimum:)
    property bool isUniform: false // All corners as the roundest one
    readonly property real outer: container?.radius ?? 0
    readonly property rect frame: { // Reads every parent, so a move anywhere is seen
        let px = 0, py = 0;
        for (let i = root; i && i !== container; i = i.parent) { px += i.x; py += i.y; }
        return Qt.rect(px, py, width, height);
    }
    readonly property real gapLeft: frame.x
    readonly property real gapTop: frame.y
    readonly property real gapRight: (container?.width ?? 0) - frame.x - width
    readonly property real gapBottom: (container?.height ?? 0) - frame.y - height
    function corner(a: real, b: real): real { return Math.min(Math.min(width, height) / 2, Math.max(minimum, outer - Math.max(0, a, b))); }
    readonly property real widest: Math.max(corner(gapLeft, gapTop), corner(gapRight, gapTop), corner(gapLeft, gapBottom), corner(gapRight, gapBottom))
    topLeftRadius: isUniform ? widest : corner(gapLeft, gapTop)
    topRightRadius: isUniform ? widest : corner(gapRight, gapTop)
    bottomLeftRadius: isUniform ? widest : corner(gapLeft, gapBottom)
    bottomRightRadius: isUniform ? widest : corner(gapRight, gapBottom)
}
