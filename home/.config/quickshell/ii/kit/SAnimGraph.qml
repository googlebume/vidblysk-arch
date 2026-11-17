import QtQuick
import QtQuick.Shapes

/** Lines over time for the pages about motion. lines: [{ points: [[seconds, value]], color, name, thin }], cursor: the present moment */
Item {
    id: root
    property var lines: []
    property real span: 1
    property real low: -0.1
    property real high: 1.2
    property var marks: [0, 1]
    property real cursor: -1
    property real cursorValue: 0
    implicitHeight: 200
    readonly property real chartHeight: height - legend.height - 22
    function px(t: real): real { return t / span * width; }
    function py(v: real): real { return (high - v) / (high - low) * chartHeight; }
    Rectangle { width: parent.width; height: root.chartHeight; radius: Theme.radius.control; color: Theme.fill2 }
    Repeater {
        model: root.marks
        Rectangle { required property real modelData; y: root.py(modelData); width: root.width; height: 1; color: Theme.separator
            SText { x: 6; y: 1; text: String(parent.modelData); style: "caption"; level: "secondary" } }
    }
    Item {
        width: parent.width; height: root.chartHeight; clip: true
        Repeater {
            model: root.lines
            Shape {
                id: line
                required property var modelData
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: line.modelData.color; strokeWidth: line.modelData.thin ? 1.5 : 2.5; fillColor: "transparent"
                    joinStyle: ShapePath.RoundJoin; capStyle: ShapePath.RoundCap
                    PathPolyline { path: line.modelData.points.map(p => Qt.point(root.px(p[0]), root.py(p[1]))) }
                }
            }
        }
    }
    Rectangle { visible: root.cursor >= 0; x: root.px(Math.min(root.cursor, root.span)); width: 1; height: root.chartHeight; color: Theme.label3 }
    Rectangle { visible: root.cursor >= 0; x: root.px(Math.min(root.cursor, root.span)) - 5; y: root.py(root.cursorValue) - 5; width: 10; height: 10; radius: 5; color: Theme.accent; border.width: 2; border.color: Theme.groupedBg }
    Row {
        y: root.chartHeight + 3; width: parent.width
        SText { text: Theme.tr("0 с"); style: "caption"; level: "secondary"; width: parent.width / 2 }
        SText { text: root.span.toFixed(1).replace(".", ",") + Theme.tr(" с"); style: "caption"; level: "secondary"; width: parent.width / 2; horizontalAlignment: Text.AlignRight }
    }
    Flow {
        id: legend
        anchors.bottom: parent.bottom
        width: parent.width; spacing: 14
        Repeater {
            model: root.lines
            Row { id: entry; required property var modelData; spacing: 5
                Rectangle { width: 14; height: 3; radius: 2; color: entry.modelData.color; anchors.verticalCenter: parent.verticalCenter }
                SText { text: entry.modelData.name; style: "caption"; level: "secondary" } }
        }
    }
}
