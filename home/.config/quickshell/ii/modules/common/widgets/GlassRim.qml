import QtQuick
import Quickshell
import qs.modules.common

/**
 * Put inside a rounded rectangle to give it the edge light of Liquid Glass.
 */
ShaderEffect {
    property real radius: parent?.radius ?? 0
    property vector4d corners: Qt.vector4d(radius, radius, radius, radius) // top left, top right, bottom right, bottom left
    property real strength: Appearance.m3colors.darkmode ? 0.42 : 0.9
    readonly property size size: Qt.size(width, height)

    anchors.fill: parent
    anchors.margins: parent?.border?.width ?? 0
    z: 100
    visible: Appearance.apple && Appearance.appleOptions.specular && !Appearance.appleOptions.increaseContrast
    fragmentShader: Quickshell.shellPath("assets/shaders/glassRim.frag.qsb")
}
