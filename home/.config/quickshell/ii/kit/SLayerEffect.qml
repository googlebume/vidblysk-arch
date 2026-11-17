import QtQuick

/**
 * .colorEffect, .distortionEffect, .layerEffect with a Shader. Ready ones: stripes, wave, ripple, pixellate, channels, loupe.
 * `shader`: an own .qsb with the uniform block of shaders/layerEffects.frag.
 */
Item {
    id: root
    default property alias content: holder.data
    property string effect: "wave"
    property url shader: Qt.resolvedUrl("../shaders/layerEffects.frag.qsb")
    property bool isEnabled: true
    property real amount: 0.5 // 0..1
    property real time: 0 // Seconds
    property point point: Qt.point(width / 2, height / 2)
    property color tint: Theme.accent
    readonly property list<string> kinds: ["stripes", "wave", "ripple", "pixellate", "channels", "loupe"]
    Item { id: holder; anchors.fill: parent }
    ShaderEffect {
        anchors.fill: parent
        visible: root.isEnabled
        readonly property var source: ShaderEffectSource { sourceItem: holder; hideSource: root.isEnabled }
        readonly property real kind: Math.max(0, root.kinds.indexOf(root.effect))
        readonly property real amount: root.amount
        readonly property real time: root.time
        readonly property size size: Qt.size(width, height)
        readonly property point point: root.point
        readonly property color tint: root.tint
        fragmentShader: root.shader
    }
}
