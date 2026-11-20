pragma ComponentBehavior: Bound
import "periodic_table.js" as PTable
import QtQuick

Item {
    id: root
    readonly property var elements: PTable.elements
    readonly property var series: PTable.series
    property real spacing: 6
    property real side: 70
    implicitWidth: mainLayout.implicitWidth
    implicitHeight: mainLayout.implicitHeight

    component Rows: Column {
        id: rows
        required property var model
        spacing: root.spacing
        Repeater {
            model: rows.model
            Row {
                id: line
                required property var modelData
                spacing: root.spacing
                Repeater {
                    model: line.modelData
                    ElementTile {
                        required property var modelData
                        element: modelData
                        side: root.side
                    }
                }
            }
        }
    }
    Column {
        id: mainLayout
        anchors.centerIn: parent
        spacing: 32
        Rows { model: root.elements }
        Rows { model: root.series }
    }
}
