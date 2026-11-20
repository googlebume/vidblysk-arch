import QtQuick
import QtQuick.Layouts
import qs.kit

Rectangle {
    id: root
    property alias title: title.text
    property alias value: value.text
    property alias symbol: symbol.name
    radius: Theme.concentric(Theme.radius.popup, 4)
    color: Theme.fill
    border.width: Theme.increaseContrast ? 1 : 0
    border.color: Theme.controlBorder
    implicitWidth: column.implicitWidth + 14 * 2
    implicitHeight: column.implicitHeight + 9 * 2
    Layout.fillWidth: parent
    Accessible.role: Accessible.StaticText
    Accessible.name: `${title.text}: ${value.text}`

    Column {
        id: column
        anchors.centerIn: parent
        spacing: 2
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 4
            SIcon { id: symbol; anchors.verticalCenter: parent.verticalCenter; color: Theme.label2 }
            SText { id: title; anchors.verticalCenter: parent.verticalCenter; style: "callout"; level: "secondary" }
        }
        SText { id: value; anchors.horizontalCenter: parent.horizontalCenter; emphasized: true }
    }
}
