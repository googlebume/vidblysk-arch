import QtQuick

/** A soft shadow of a rounded rectangle. Not RectangularShadow of Qt 6.12: each of those leaves 3-4 KB behind when it is destroyed, also one that was never seen */
Item {
    id: root
    property real radius: 0
    property real blur: 10
    property point offset
    property color color: Theme.shadow
    readonly property bool liquidApart: true // It reaches further than its surface: a pressed button beside it would flow into nothing, see SLiquidBridge
    ShaderEffect {
        readonly property real radius: Math.min(root.radius, root.width / 2, root.height / 2)
        readonly property real blur: Math.max(0.01, root.blur)
        readonly property size size: Qt.size(width, height)
        readonly property color color: root.color
        x: root.offset.x - blur; y: root.offset.y - blur
        width: root.width + blur * 2; height: root.height + blur * 2
        fragmentShader: Qt.resolvedUrl("../shaders/shadow.frag.qsb")
    }
}
