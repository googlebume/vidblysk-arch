import QtQuick
import qs.kit

/** Keyboard focus ring of the kit. Made only when it is needed: most controls never have the focus. */
Loader {
    id: root
    required property bool shown
    property real gap: 1 // Keeps the ring visible around accent-colored shapes
    property real radius: parent?.radius ?? 0
    property bool wanted: false
    onShownChanged: if (shown) wanted = true
    Component.onCompleted: if (shown) wanted = true

    active: wanted
    anchors.fill: parent
    sourceComponent: SFocusRing {
        shown: root.shown
        gap: root.gap
        targetRadius: root.radius
        onVisibleChanged: if (!visible && !root.shown) root.wanted = false
    }
}
