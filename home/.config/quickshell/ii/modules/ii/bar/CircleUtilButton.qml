import QtQuick
import qs.kit

/** A round button of the bar with a symbol. */
BarButton {
    id: root
    property string icon
    property bool filled: false
    implicitWidth: 26
    implicitHeight: 26
    horizontalPadding: 0

    SIcon {
        anchors.fill: parent
        name: root.icon
        filled: root.filled
        size: 16
        color: root.ink
    }
}
