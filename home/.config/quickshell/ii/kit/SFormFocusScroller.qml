import QtQuick

/** Brings the focused control into view, when Tab goes past the edge of a scrolled page */
Item {
    id: root
    property Flickable flickable
    property real room: 40
    Connections {
        target: root.Window.window
        function onActiveFocusItemChanged(): void {
            const item = root.Window.activeFocusItem, view = root.flickable;
            let p = item;
            while (p && p !== view.contentItem) p = p.parent;
            if (!p || view.moving) return;
            const y = item.mapToItem(view.contentItem, 0, 0).y, end = Math.max(0, view.contentHeight - view.height);
            if (item.height > view.height) return;
            if (y - root.room < view.contentY) go.to = Math.max(0, y - root.room);
            else if (y + item.height + root.room > view.contentY + view.height) go.to = Math.min(end, y + item.height + root.room - view.height);
            else return;
            go.restart();
        }
    }
    SSpring { id: go; target: root.flickable; property: "contentY"; response: 0.35; epsilon: 0.5 }
}
