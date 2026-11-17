import QtQuick

/** The shadow of a translucent surface without a picture below: it lies only around it. For SGlass and SSheet with Theme.glassFill. Fill the surface with it */
ShaderEffect {
    id: root
    property real radius: 0
    property real blur: 28
    property real drop: 8
    property color shade: Theme.shadow
    property SHullShape hull: null // Of a surface that is pulled by its buttons
    readonly property real pad: blur + drop + 40
    readonly property size size: Qt.size(width, height)
    readonly property vector4d bulgeA: hull?.bulgeA ?? Qt.vector4d(0, 0, 0, 0)
    readonly property vector4d bulgeB: hull?.bulgeB ?? Qt.vector4d(0, 0, 0, 0)
    readonly property vector4d bulgeInfo: hull?.bulgeInfo ?? Qt.vector4d(0, 0, 0, 0)
    anchors.fill: parent
    anchors.margins: -pad
    fragmentShader: Qt.resolvedUrl("../shaders/hullShade.frag.qsb")
}
