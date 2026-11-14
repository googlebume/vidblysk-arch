import QtQuick
import QtQuick.Effects

/** .mask { … }, .clipShape(…): children are seen where `mask` is opaque. `inverted` cuts the mask out. */
Item {
    id: root
    default property alias content: holder.data
    property Component mask
    property bool inverted: false
    Item { id: holder; anchors.fill: parent; layer.enabled: true; visible: false }
    Loader { id: cover; anchors.fill: parent; sourceComponent: root.mask; layer.enabled: true; visible: false }
    MultiEffect {
        anchors.fill: parent
        source: holder
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: cover
        maskInverted: root.inverted
        maskThresholdMin: 0.5; maskSpreadAtMin: 1 // Half-transparent parts stay half-transparent
    }
}
