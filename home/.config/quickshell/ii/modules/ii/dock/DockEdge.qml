import QtQuick
import Quickshell

/**
 * A light line and a soft shadow around the icons when nothing is behind them: one is seen on a dark background, the other on a bright one.
 * What is behind is not measured, unlike under the widgets: windows can be there too. The icons are drawn here, `content` still takes its place.
 */
ShaderEffect {
    id: root
    required property Item content
    readonly property var ink: ShaderEffectSource { sourceItem: root.content; hideSource: true }
    readonly property size size: Qt.size(width, height)
    fragmentShader: Quickshell.shellPath("assets/shaders/dockEdge.frag.qsb")
}
