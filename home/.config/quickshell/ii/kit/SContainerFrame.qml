import QtQuick

/** .containerRelativeFrame(axes, count:span:spacing:): the size is a part of the container, not of the parent. The container is an SScrollView or any item. */
Item {
    id: root
    property Item container
    property string axes: "horizontal" // horizontal, vertical, both
    property int count: 1
    property int span: 1
    property real spacing: 0
    readonly property bool scrolls: container instanceof SScrollView
    function part(whole: real): real { return Math.max(0, (whole - spacing * (count - 1)) / count * span + spacing * (span - 1)); }
    implicitWidth: axes === "vertical" ? childrenRect.width : part(scrolls ? container.viewWidth - container.horizontal.insetStart - container.horizontal.insetEnd : container?.width ?? 0)
    implicitHeight: axes === "horizontal" ? (parent?.height ?? 0) : part(scrolls ? container.viewHeight - container.topInset - container.bottomInset : container?.height ?? 0)
    width: implicitWidth
    height: implicitHeight
}
