import QtQuick
import qs.modules.common

/**
 * Keyboard focus ring of the Apple design mode. Put inside the shape it outlines.
 */
Loader {
    id: root
    required property bool shown
    property real gap: 1 // Keeps the ring visible around accent-colored shapes
    property real radius: parent?.radius ?? 0

    active: Appearance.apple && shown
    anchors.fill: parent
    anchors.margins: -(gap + 2)
    sourceComponent: Rectangle {
        color: "transparent"
        radius: root.radius + root.gap + 2
        border.width: 2
        border.color: Appearance.colors.colPrimary
    }
}
