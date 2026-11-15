import QtQuick

/** ViewThatFits(in:). Shows the first child whose natural size fits, or the last one. All of them exist, so their state and size are known. */
Item {
    id: root
    property string axes: "horizontal" // horizontal, vertical, both
    default property alias content: holder.data
    readonly property var options: Array.from(holder.children)
    readonly property int current: {
        const i = options.findIndex(c => (axes === "vertical" || c.implicitWidth <= width + 0.5) && (axes === "horizontal" || c.implicitHeight <= height + 0.5));
        return i < 0 ? options.length - 1 : i;
    }
    readonly property Item chosen: options[current] ?? null
    implicitHeight: chosen?.implicitHeight ?? 0
    onCurrentChanged: if (width > 0) fade.restart()
    Item { id: holder; anchors.fill: parent }
    Repeater { // opacity, not visible: positioners forget their size when they are not visible
        model: root.options
        Item {
            id: one
            required property var modelData
            required property int index
            Binding { target: one.modelData; property: "opacity"; value: one.index === root.current ? 1 : 0 }
            Binding { target: one.modelData; property: "enabled"; value: one.index === root.current }
        }
    }
    NumberAnimation { id: fade; target: root; property: "opacity"; from: 0.2; to: 1; duration: Theme.duration(160) }
}
