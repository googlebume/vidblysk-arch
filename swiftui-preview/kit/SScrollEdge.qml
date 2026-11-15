import QtQuick
import QtQuick.Effects

/** .scrollEdgeEffectStyle: keeps bars readable over the content that goes under them. soft: a growing blur, hard: an even plate with a line. */
Item {
    id: root
    property Item source // The clipped view, must not contain this item
    property string edge: "top" // top, bottom
    property string style: "soft" // soft, hard
    property color background: Theme.contentBg
    property real amount: 1 // 0 when nothing is under the bar
    readonly property bool atTop: edge === "top"
    readonly property bool solid: Theme.reduceTransparency || Theme.increaseContrast
    readonly property bool hard: style === "hard" || solid
    readonly property real spill: hard ? 0 : 14
    visible: amount > 0.01 && height > 1
    opacity: amount
    Item {
        id: mask
        width: root.width; height: root.height + root.spill
        visible: false
        layer.enabled: true // Always: MultiEffect does not notice a layer that is turned on later
        Rectangle {
            anchors.fill: parent
            rotation: root.atTop ? 0 : 180
            gradient: Gradient {
                GradientStop { position: 0; color: "white" }
                GradientStop { position: root.hard ? 1 : 0.6; color: "white" }
                GradientStop { position: 1; color: root.hard ? "white" : "transparent" }
            }
        }
    }
    MultiEffect {
        width: mask.width; height: mask.height
        y: root.atTop ? 0 : -root.spill
        visible: root.visible && !root.solid
        source: ShaderEffectSource {
            sourceItem: root.visible && !root.solid ? root.source : null
            sourceRect: Qt.rect(0, root.atTop ? 0 : (root.source?.height ?? 0) - mask.height, mask.width, mask.height)
        }
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 32
        blur: root.hard ? 0.9 : 0.45
        maskEnabled: true
        maskSource: mask
        maskSpreadAtMin: 1
        maskThresholdMin: 0.5
    }
    Rectangle {
        width: mask.width; height: mask.height
        y: root.atTop ? 0 : -root.spill
        rotation: root.atTop ? 0 : 180
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(root.background, root.solid ? 1 : root.hard ? 0.72 : 0.88) }
            GradientStop { position: root.hard ? 1 : 0.55; color: Qt.alpha(root.background, root.solid ? 1 : root.hard ? 0.72 : 0.6) }
            GradientStop { position: 1; color: Qt.alpha(root.background, root.solid ? 1 : root.hard ? 0.72 : 0) }
        }
    }
    Rectangle { visible: root.hard; width: parent.width; height: 1; y: root.atTop ? parent.height - 1 : 0; color: Theme.separator }
}
