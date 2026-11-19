import QtQuick
import qs.services
import qs.kit

/** Bottom bar over a frozen screen: `content` in a capsule of glass and a round button that closes. */
Item {
    id: root
    property Item backdrop: null // The frozen screen, seen through the glass
    property var action
    property var selectionMode
    signal modePicked(var mode)
    signal dismiss()

    implicitWidth: bar.implicitWidth
    implicitHeight: bar.implicitHeight

    GlassBar {
        id: bar
        backdrop: root.backdrop
        onDismiss: root.dismiss()

        SPicker {
            anchors.verticalCenter: parent.verticalCenter
            pickerStyle: "segmented"
            controlSize: "extraLarge"
            text: Translation.tr("Selection shape")
            labelsHidden: true
            options: [
                { tag: RegionSelection.SelectionMode.RectCorners, icon: "activity_zone", text: Translation.tr("Rect") },
                { tag: RegionSelection.SelectionMode.Circle, icon: "gesture", text: Translation.tr("Circle") }
            ]
            selection: root.selectionMode
            onPicked: mode => {
                root.modePicked(mode);
                selection = Qt.binding(() => root.selectionMode);
            }
        }
    }
}
