import QtQuick
import qs.modules.common
import qs.kit

Row {
    id: root
    required property var icon
    required property var label
    spacing: 5

    SIcon {
        anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        size: Appearance.font.pixelSize.large
        color: Theme.label2
    }
    SText {
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        style: "title3"
        emphasized: true
    }
}
