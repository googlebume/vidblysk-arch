import QtQuick

/** Section of LazyVStack(pinnedViews: .sectionHeaders). The header sticks to the top of the scroll view until the next section pushes it away. */
Item {
    id: root
    property SScrollView scroll
    property string title
    property color background: Theme.contentBg
    default property alias content: body.data
    readonly property real passed: { root.y; root.parent?.y; return scroll ? scroll.contentOffsetY + scroll.topInset - scroll.placeOf(root).y : 0; }
    readonly property bool pinned: passed > 0 && passed < height
    width: parent?.width ?? 0
    implicitHeight: header.height + body.height
    Column { id: body; y: header.height; width: parent.width }
    Rectangle {
        id: header
        z: 2
        width: parent.width
        height: title_.implicitHeight + 12
        y: Math.max(0, Math.min(root.passed, root.height - height))
        color: Theme.mix(root.background, Theme.label, root.pinned ? 0.06 : 0)
        SText { id: title_; x: 12; anchors.verticalCenter: parent.verticalCenter; text: root.title; style: "subheadline"; emphasized: true; level: "secondary" }
        Rectangle { width: parent.width; height: 1; anchors.bottom: parent.bottom; color: Theme.separator; opacity: root.pinned ? 1 : 0 }
        Accessible.role: Accessible.Heading
        Accessible.name: root.title
    }
}
