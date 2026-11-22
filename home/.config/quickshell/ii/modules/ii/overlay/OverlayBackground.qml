import QtQuick
import qs
import qs.modules.common
import qs.kit

Rectangle {
    id: contentItem
    anchors.fill: parent
    color: GlobalStates.overlayOpen ? Appearance.colors.colLayer1 : Appearance.glass.overlay.color // Pinned widgets lose their frame, so this becomes the glass
    Behavior on color { SFade {} }
}
