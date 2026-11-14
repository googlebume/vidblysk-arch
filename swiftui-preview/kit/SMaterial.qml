import QtQuick

/**
 * .background(.regularMaterial, in: shape). Frosted, without the bending and the light of glass: for the content layer.
 * material: ultraThin, thin, regular, thick, ultraThick, bar. Put labels of SGlassVibrancy on it.
 */
Item {
    id: root
    property string material: "regular"
    property Item backdrop: null
    property real radius: Theme.radius.card
    property bool live: true // false over a still picture: the blur is made once
    readonly property bool solid: Theme.reduceTransparency || Theme.increaseContrast || backdrop === null
    readonly property real thickness: ({ ultraThin: 0.3, thin: 0.45, regular: 0.6, thick: 0.75, ultraThick: 0.88, bar: 0.7 })[material] ?? 0.6
    readonly property alias blurred: blurred // For vibrancy
    SGlassBackdrop {
        id: blurred
        anchors.fill: parent
        wanted: !root.solid && root.visible
        backdrop: root.backdrop
        live: root.live
        blurRadius: root.material === "bar" ? 40 : 56
        saturation: 0.5
    }
    ShaderEffect {
        anchors.fill: parent
        visible: !root.solid
        readonly property var under: blurred
        readonly property size size: Qt.size(width, height)
        readonly property real radius: root.radius
        readonly property real bend: 0
        readonly property real rim: 0
        readonly property color tint: Qt.alpha(Theme.dark ? "#28282b" : "#f6f6f8", root.thickness)
        fragmentShader: Qt.resolvedUrl("../shaders/glass.frag.qsb")
    }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.solid ? Theme.raisedBg : "transparent"
        border.width: root.material === "bar" && !Theme.increaseContrast ? 0 : 1
        border.color: Theme.increaseContrast ? Theme.controlBorder : Theme.separator
    }
}
