import QtQuick
import Quickshell
import qs.kit
import qs.modules.common

/** A shadow only around the shape: under it, it would darken the glass. */
Loader {
    id: root
    required property var target
    property real radius: target?.radius ?? 0
    property real depth: Theme.dark ? 0.33 : 0.2
    readonly property real spread: Appearance.sizes.elevationMargin
    readonly property bool liquidApart: true // It reaches further than its surface: a pressed button beside it would flow into nothing, see SLiquidBridge
    anchors.fill: target
    active: Appearance.shadowsEnabled
    sourceComponent: Item {
        ShaderEffect {
            anchors.fill: parent
            anchors.margins: -root.spread
            readonly property real radius: root.radius
            readonly property real spread: root.spread
            readonly property size size: Qt.size(width, height)
            readonly property color color: Qt.rgba(0, 0, 0, root.depth * Appearance.shadowStrength)
            fragmentShader: Quickshell.shellPath("assets/shaders/glassShadow.frag.qsb")
        }
    }
}
