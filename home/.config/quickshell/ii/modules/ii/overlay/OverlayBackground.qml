import QtQuick
import qs
import qs.modules.common

Rectangle {
    id: contentItem
    anchors.fill: parent
    color: !Appearance.apple ? Appearance.m3colors.m3surfaceContainer :
        GlobalStates.overlayOpen ? Appearance.colors.colLayer1 : Appearance.glass.overlay.color // Pinned widgets lose their frame, so this becomes the glass
}
