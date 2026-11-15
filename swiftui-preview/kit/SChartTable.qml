import QtQuick

/** The numbers of a chart as a table. Same formats, same order. */
Item {
    id: root
    property var chart
    readonly property var model: chart.model
    readonly property bool cells: model?.mode === "element"
    readonly property list<string> names: !model || model.polar || cells ? [""] : model.series.length ? model.series.concat(model.stops.some(s => s.rows.some(r => r.name === "")) ? [""] : []) : [""]
    readonly property real cellWidth: Math.max(74, (width - first) / names.length)
    readonly property real first: Math.min(180, width * 0.4)
    readonly property real line: Math.round(24 * Math.max(1, Theme.textScale))
    function cell(stop: var, name: string): string { return stop.rows.filter(r => model.polar || cells || r.name === name).map(r => chart.valueText(r)).join(" · ") || "—"; }

    Accessible.role: Accessible.Table
    Accessible.name: chart.label
    Rectangle { anchors.fill: parent; radius: Theme.radius.small; color: Theme.contentBg; border.width: 1; border.color: Theme.separator }
    Row {
        id: head
        x: 1; height: root.line
        SText { width: root.first; height: parent.height; leftPadding: 10; verticalAlignment: Text.AlignVCenter; text: root.chart.xAxis.name ?? ""; style: "subheadline"; emphasized: true; level: "secondary" }
        Repeater {
            model: root.names
            SText {
                required property string modelData
                width: root.cellWidth; height: head.height; rightPadding: 12
                horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
                text: modelData || (root.chart.yAxis.name ?? Theme.tr("Значення")); style: "subheadline"; emphasized: true; level: "secondary"
            }
        }
    }
    Rectangle { y: root.line; width: parent.width; height: 1; color: Theme.separator }
    ListView {
        id: list
        anchors.fill: parent
        anchors.topMargin: root.line + 1
        anchors.margins: 1
        clip: true
        activeFocusOnTab: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.model?.stops ?? []
        SFocusRing { parent: root; shown: list.activeFocus; targetRadius: Theme.radius.small }
        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            width: list.width; height: root.line
            color: list.activeFocus && ListView.isCurrentItem ? Theme.fillHover : index % 2 ? Theme.alternateRow : "transparent"
            Accessible.role: Accessible.Row
            Accessible.name: root.chart.stopText(modelData)
            Row {
                SText { width: root.first; height: row.height; leftPadding: 10; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; text: root.chart.stopTitle(row.modelData, false); style: "callout" }
                Repeater {
                    model: root.names
                    SText {
                        required property string modelData
                        width: root.cellWidth; height: row.height; rightPadding: 12
                        horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
                        text: root.cell(row.modelData, modelData); style: "callout"; font.features: ({ tnum: 1 })
                    }
                }
            }
        }
    }
}
