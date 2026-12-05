import qs.kit
import QtQuick
import QtQuick.Layouts

/** A titled inset box for the switches and levels of a dialog. */
ColumnLayout {
    id: section
    property string title
    default property alias rows: rows.data
    Layout.fillWidth: true
    spacing: 6
    SText { visible: text !== ""; Layout.leftMargin: 10; text: section.title; style: "subheadline"; emphasized: true; level: "secondary" }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: rows.implicitHeight + 20
        radius: Theme.radius.card
        color: Theme.fill2
        border { width: Theme.increaseContrast ? 1 : 0; color: Theme.controlBorder }
        Column { id: rows; anchors { fill: parent; leftMargin: 12; rightMargin: 12; topMargin: 10 } spacing: 10 }
    }
}
