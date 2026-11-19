import QtQuick
import QtQuick.Effects

/** One blurred copy of the wallpaper for all the widgets of a screen, a quarter of its size: a blur in each of them took three times more memory. */
Item {
    id: root
    required property Item backdrop
    required property real level // %
    readonly property Item copy: copy
    readonly property real scaleX: copy.width / Math.max(1, backdrop.width)
    readonly property real scaleY: copy.height / Math.max(1, backdrop.height)
    Item {
        id: copy
        width: Math.max(1, Math.ceil(root.backdrop.width / 4))
        height: Math.max(1, Math.ceil(root.backdrop.height / 4))
        visible: false // The layer is still drawn for the widgets
        layer { enabled: true; smooth: true }
        clip: true
        MultiEffect {
            anchors.fill: parent
            source: ShaderEffectSource { width: copy.width; height: copy.height; sourceItem: root.backdrop }
            autoPaddingEnabled: false
            blurEnabled: true
            blurMax: 16
            blur: root.level / 100 // 88 is as in SMaterial
            saturation: 0.5
        }
    }
}
