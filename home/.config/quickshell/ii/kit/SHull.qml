import QtQuick

/**
 * A surface that several buttons lie on: a capsule of a toolbar, a group of controls. A pulled button never leaves it:
 * the outline goes along with the button, only there, and springs back with it. This one is a plain fill, SGlass does the same
 * for glass.
 *
 *   SHull { id: bed; anchors.fill: parent; radius: height / 2; color: Theme.fill }
 *   SControl { hull: bed; plate: … }     // All that a button has to do
 *
 * SLiquid writes `pulls` on every frame of a press: any item with `property var pulls: [null, null]` may be a hull.
 */
Item {
    id: root
    property real radius: 8
    property color color: Theme.fill
    property color borderColor: "transparent"
    property real borderWidth: 0
    property real rim: 0 // Strength of the edge light
    property var pulls: [null, null] // The pressed plates with their gap: { box: rect, radius }
    readonly property alias bulges: shape.bulges // Of these, what sticks out
    readonly property alias pulled: shape.pulled
    /** The same as writing `pulls`: slot 0 or 1, an empty box lets go */
    function pull(slot: int, box: rect, radius: real): void { const all = pulls.slice(); all[slot] = box.width > 0 ? { box: box, radius: radius } : null; pulls = all; }
    /** Distance from a point to the outline, < 0 inside. Without the soft corners, which only add */
    function outlineAt(x: real, y: real): real { return shape.outlineAt(x, y); }
    Rectangle {
        anchors.fill: parent
        visible: !root.pulled
        radius: root.radius; color: root.color
        border { width: root.borderWidth; color: root.borderColor }
        SGlassRim { visible: root.rim > 0 && !Theme.increaseContrast; radius: root.radius; strength: root.rim }
    }
    SHullShape { id: shape; pulls: root.pulls; radius: root.radius }
    ShaderEffect {
        anchors.fill: parent
        anchors.margins: -pad
        visible: root.pulled
        readonly property real pad: shape.pad
        readonly property real radius: root.radius
        readonly property real edge: root.borderWidth
        readonly property real light: Theme.increaseContrast ? 0 : root.rim
        readonly property size size: Qt.size(width, height)
        readonly property color fill: root.color
        readonly property color border: root.borderColor
        readonly property vector4d bulgeA: shape.bulgeA
        readonly property vector4d bulgeB: shape.bulgeB
        readonly property vector4d bulgeInfo: shape.bulgeInfo
        fragmentShader: Qt.resolvedUrl("../shaders/hullFill.frag.qsb")
    }
}
