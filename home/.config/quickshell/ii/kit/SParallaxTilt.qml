import QtQuick

/**
 * A card that turns to the pointer, with a light that moves over it and layers at different heights, like the posters of tvOS.
 * Children read `shiftX(depth)` and `shiftY(depth)` for their own parallax: 1 is far over the card, -1 is behind it.
 */
Item {
    id: root
    default property alias content: face.data
    property real maximumAngle: 11
    property real radius: Theme.radius.card
    property real light: 1
    property real lift: 1.04 // Scale under the pointer
    readonly property bool active: hover.hovered && enabled
    readonly property real tiltX: tx.value // -1 to 1, where the pointer is
    readonly property real tiltY: ty.value
    readonly property bool moving: tx.running || ty.running || up.running
    function shiftX(depth: real): real { return Theme.reduceMotion ? 0 : tiltX * depth * 14; }
    function shiftY(depth: real): real { return Theme.reduceMotion ? 0 : tiltY * depth * 14; }
    function aim(x: real, y: real): void { tx.target = Math.max(-1, Math.min(1, x / width * 2 - 1)); ty.target = Math.max(-1, Math.min(1, y / height * 2 - 1)); }
    SSpringValue { id: tx; response: root.active ? 0.3 : 0.55; dampingFraction: root.active ? 0.75 : 0.5; epsilon: 0.002 }
    SSpringValue { id: ty; response: tx.response; dampingFraction: tx.dampingFraction; epsilon: 0.002 }
    SSpringValue { id: up; target: root.active ? 1 : 0; response: 0.38; dampingFraction: 0.62; epsilon: 0.002 }
    HoverHandler { // On the item that does not turn: the card must not run away from the pointer
        id: hover
        onPointChanged: if (hovered) root.aim(point.position.x, point.position.y)
        onHoveredChanged: if (!hovered) { tx.target = 0; ty.target = 0; }
    }
    Rectangle { // The shadow stays on the table and goes the other way
        z: -1
        width: root.width * 0.94; height: root.height * 0.94; radius: root.radius
        x: root.width * 0.03 - root.shiftX(0.7); y: root.height * 0.03 + 5 * Math.max(0, up.value) - root.shiftY(0.5)
        color: Theme.shadow
        opacity: 0.35 + 0.4 * Math.max(0, Math.min(1, up.value))
    }
    Item {
        id: face
        anchors.fill: parent
        scale: Theme.reduceMotion ? 1 : 1 + (root.lift - 1) * up.value
        transform: [
            Rotation { origin.x: root.width / 2; origin.y: root.height / 2; axis { x: 0; y: 1; z: 0 } angle: Theme.reduceMotion ? 0 : root.tiltX * root.maximumAngle },
            Rotation { origin.x: root.width / 2; origin.y: root.height / 2; axis { x: 1; y: 0; z: 0 } angle: Theme.reduceMotion ? 0 : -root.tiltY * root.maximumAngle }
        ]
        ShaderEffect {
            z: 1000
            anchors.fill: parent
            visible: amount > 0.004
            readonly property real amount: Math.max(0, up.value) * root.light * (Theme.dark ? 0.8 : 1)
            readonly property real radius: root.radius
            readonly property vector2d size: Qt.vector2d(width, height)
            readonly property vector2d point: Qt.vector2d((root.tiltX + 1) / 2 * width, (root.tiltY + 1) / 2 * height)
            fragmentShader: Qt.resolvedUrl("../shaders/tiltLight.frag.qsb")
        }
    }
}
