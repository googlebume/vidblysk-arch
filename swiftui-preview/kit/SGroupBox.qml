import QtQuick

/** GroupBox("Label") { content }. macOS puts the title above the box. groupBoxStyle: automatic, inside (the title in the box, as on iPadOS) */
Column {
    id: root
    property string label
    property string icon
    property string footer // A note under the box
    property bool divided: false // Lines between the rows
    property Component labelView: null
    property string groupBoxStyle: "automatic"
    property real padding2: 12
    default property alias content: inner.data
    property alias spacing2: inner.spacing
    readonly property bool inside: groupBoxStyle === "inside"
    readonly property bool titled: label !== "" || labelView !== null
    width: parent?.width ?? 280
    spacing: 6
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    Accessible.role: Accessible.Grouping
    Accessible.name: label
    component Title: Row {
        spacing: 5
        SIcon { visible: root.icon !== ""; name: root.icon; size: 15 * Theme.textScale; color: Theme.label2; anchors.verticalCenter: parent.verticalCenter }
        SText { visible: root.label !== ""; text: root.label; style: root.inside ? "headline" : "subheadline"; emphasized: true; level: root.inside ? "primary" : "secondary"; anchors.verticalCenter: parent.verticalCenter }
        Loader { active: root.labelView !== null; sourceComponent: root.labelView; anchors.verticalCenter: parent.verticalCenter }
    }
    Title { visible: root.titled && !root.inside; x: 4 }
    Rectangle {
        width: parent.width
        height: column.implicitHeight + root.padding2 * 2
        radius: Theme.radius.control
        color: Theme.fill2
        border.width: 1
        border.color: Theme.increaseContrast ? Theme.controlBorder : Theme.separator
        Column {
            id: column
            x: root.padding2; y: root.padding2
            width: parent.width - root.padding2 * 2
            spacing: 8
            Title { visible: root.titled && root.inside }
            Column {
                id: inner
                width: parent.width
                spacing: root.divided ? 17 : 8
                readonly property var rows: Array.from(children).filter(c => c.visible && c.height > 0)
            }
        }
        Repeater {
            model: root.divided ? Math.max(0, inner.rows.length - 1) : 0
            Rectangle {
                required property int index
                readonly property Item row: inner.rows[index] ?? null
                x: root.padding2
                y: column.y + inner.y + (row ? row.y + row.height : 0) + Math.floor(inner.spacing / 2)
                width: parent.width - x // To the edge, as in a form
                height: 1
                color: Theme.separator
            }
        }
    }
    SText { visible: root.footer !== ""; x: 4; width: parent.width - 8; text: root.footer; style: "subheadline"; level: "secondary"; wrapMode: Text.WordWrap }
}
