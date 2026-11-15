import QtQuick
import QtQuick.Layouts

/** A page of the gallery: title, lead and a column of SExample. Scrolls. `backdrop` can be used by glass inside popups. */
Flickable {
    id: root
    property string title
    property string lead
    default property alias examples: column.data
    // For things that never stop moving: they rest while they are scrolled away
    function onScreen(item: Item): bool { contentHeight; const y = item.mapToItem(contentItem, 0, 0).y; return visible && y < contentY + height && y + item.height > contentY; }
    contentWidth: width
    contentHeight: column.implicitHeight + 64
    boundsBehavior: Flickable.DragOverBounds
    clip: true
    SFormFocusScroller { flickable: root }
    Column {
        id: column
        x: Math.max(28, (root.width - width) / 2)
        y: 24
        width: Math.min(root.width - 56, 980)
        spacing: 22
        SText { text: root.title; style: "largeTitle"; emphasized: true }
        SText { visible: text !== ""; text: root.lead; level: "secondary"; width: parent.width; wrapMode: Text.WordWrap }
    }
}
