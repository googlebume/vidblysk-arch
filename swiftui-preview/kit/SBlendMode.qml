import QtQuick

/** .blendMode(…): `above` is mixed into `below`. Both are drawn here instead of their own place. */
Item {
    id: root
    property Item below
    property Item above
    property string mode: "normal"
    readonly property list<string> modes: ["normal", "multiply", "screen", "overlay", "darken", "lighten", "colorDodge", "colorBurn", "softLight", "hardLight", "difference", "exclusion",
        "hue", "saturation", "color", "luminosity", "sourceAtop", "destinationOver", "destinationOut", "plusDarker", "plusLighter"]
    ShaderEffect {
        anchors.fill: parent
        readonly property var below: ShaderEffectSource { sourceItem: root.below; hideSource: true }
        readonly property var above: ShaderEffectSource { sourceItem: root.above; hideSource: true }
        readonly property real mode: Math.max(0, root.modes.indexOf(root.mode))
        fragmentShader: Qt.resolvedUrl("../shaders/blendMode.frag.qsb")
    }
}
