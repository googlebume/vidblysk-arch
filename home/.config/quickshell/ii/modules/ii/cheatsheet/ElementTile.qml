import qs.kit
import qs.services
import QtQuick

/** One element of the table. There are 180 of them, so no controls and no effects. */
Item {
    id: root
    required property var element
    property real side: 70
    readonly property bool filled: element.type !== "empty"
    implicitWidth: side
    implicitHeight: side
    Accessible.role: Accessible.StaticText
    Accessible.name: filled ? `${element.number} ${Translation.tr(element.name)}, ${element.symbol}, ${Number(element.weight).toLocaleString(Translation.locale, "f", element.weight % 1 ? 2 : 0)}` : ""
    Accessible.ignored: !filled

    Loader {
        anchors.fill: parent
        active: root.filled
        sourceComponent: Rectangle {
            radius: Theme.radius.control
            color: hover.hovered ? Theme.fillHover : Theme.fill
            border.width: Theme.increaseContrast ? 1 : 0
            border.color: Theme.controlBorder
            HoverHandler { id: hover }
            SText { x: 6; y: 5; style: "caption"; level: "secondary"; text: root.element.number }
            SText { anchors { right: parent.right; rightMargin: 6 } y: 5; style: "caption"; level: "secondary"; text: Number(root.element.weight).toLocaleString(Translation.locale, "f", root.element.weight % 1 ? 2 : 0) }
            SText { anchors.centerIn: parent; style: "title2"; text: root.element.symbol }
            SText {
                anchors { bottom: parent.bottom; bottomMargin: 5; horizontalCenter: parent.horizontalCenter }
                width: Math.min(implicitWidth, parent.width - 4)
                style: "caption"
                elide: Text.ElideRight
                text: Translation.tr(root.element.name)
            }
        }
    }
}
