import QtQuick
import QtQuick.Effects
import Quickshell
import qs.modules.common

RectangularShadow {
    id: root
    required property var target
    anchors.fill: target
    radius: target.radius
    blur: 0.9 * Appearance.sizes.elevationMargin
    offset: Qt.vector2d(0.0, 1.0)
    spread: 1
    color: Appearance.apple ? "transparent" : Appearance.colors.colShadow
    cached: !Appearance.apple // Transparent there, no texture needed

    Loader { // RectangularShadow also draws under the target, which would darken glass
        active: Appearance.apple && Appearance.shadowsEnabled
        anchors.fill: parent
        anchors.margins: -Appearance.sizes.elevationMargin
        sourceComponent: ShaderEffect {
            readonly property real radius: root.radius
            readonly property real spread: Appearance.sizes.elevationMargin
            readonly property size size: Qt.size(width, height)
            readonly property color color: Qt.rgba(0, 0, 0, (Appearance.m3colors.darkmode ? 0.33 : 0.2) * Appearance.shadowStrength)
            fragmentShader: Quickshell.shellPath("assets/shaders/glassShadow.frag.qsb")
        }
    }
}
