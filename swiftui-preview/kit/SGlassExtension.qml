import QtQuick
import QtQuick.Effects

/** .backgroundExtensionEffect(). Lies behind `picture` and continues it by blurred mirrored copies up to its own edges, for example under a sidebar. */
Item {
    id: root
    property Item picture: null
    property real blurRadius: 24
    readonly property bool ready: picture !== null && width > 0 && height > 0
    ShaderEffect {
        id: mirror
        anchors.fill: parent
        visible: false
        layer.enabled: root.ready
        readonly property var picture: ShaderEffectSource { sourceItem: root.picture }
        readonly property vector4d inner: root.ready ? Qt.vector4d((root.picture.x - root.x) / width, (root.picture.y - root.y) / height, root.picture.width / width, root.picture.height / height) : Qt.vector4d(0, 0, 1, 1)
        fragmentShader: Qt.resolvedUrl("../shaders/glassMirror.frag.qsb")
    }
    MultiEffect {
        anchors.fill: parent
        source: mirror
        visible: root.ready
        autoPaddingEnabled: false
        blurEnabled: true; blurMax: 48; blur: root.blurRadius / 48
    }
}
