import QtQuick

/** Light under the pointer. Put it into the shape it lights. */
ShaderEffect {
    property point at: Qt.point(width / 2, height / 2)
    property real radius: parent?.radius ?? 0
    property real amount: Theme.dark ? 0.5 : 0.6
    property real reach: 46
    readonly property size size: Qt.size(width, height)
    anchors.fill: parent
    visible: Theme.liquidGlass && opacity > 0
    fragmentShader: Qt.resolvedUrl("../shaders/menuLight.frag.qsb")
}
