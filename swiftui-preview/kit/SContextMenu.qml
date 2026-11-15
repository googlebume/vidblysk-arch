import QtQuick

/**
 * .contextMenu { … } around its children. Right click, Control-click as on a Mac (Meta here), the Menu key or Shift+F10.
 *
 *   SContextMenu { items: [ … ]; preview: Component { … }; Rectangle { … } }
 *
 * Items as in SMenu. Hide what does not apply (`hidden`), do not dim it. `preview` lifts a card over the dimmed window.
 * `items` may be a function(point): the menu is then made for the place of the click.
 */
Item {
    id: root
    property bool opaque: false // Of the menu, see SMenu
    property var items: []
    property alias preview: menu.preview
    property alias tint: menu.tint
    property real targetRadius: 8
    property bool highlightsTarget: true // The outline of what the commands are for
    default property alias content: holder.data
    readonly property alias menu: menu
    readonly property bool isOpen: menu.isOpen
    signal chosen(var item)
    signal previewClicked // primaryAction

    implicitWidth: holder.childrenRect.width
    implicitHeight: holder.childrenRect.height
    function show(x: real, y: real): void {
        menu.items = typeof items === "function" ? items(Qt.point(x, y)) : items;
        if (!menu.items.length) return;
        if (menu.preview) menu.open(root, "below"); else menu.openAt(root, x, y);
    }
    onItemsChanged: if (menu.isOpen && typeof items !== "function") menu.items = items
    Keys.onPressed: event => {
        if (event.key !== Qt.Key_Menu && !(event.key === Qt.Key_F10 && event.modifiers & Qt.ShiftModifier)) return;
        event.accepted = true;
        const at = root.Window.window?.activeFocusItem, p = at ? at.mapToItem(root, 0, at.height) : Qt.point(0, height);
        show(p.x, p.y);
        if (menu.isOpen) menu.go(1);
    }
    Item { id: holder; anchors.fill: parent }
    MouseArea { // Above the children: a right click must not reach them, a left one must
        id: mouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: undefined // Without this every MouseArea sets an arrow over what is below
        onPressed: event => {
            const second = event.button === Qt.RightButton || event.modifiers & Qt.MetaModifier;
            event.accepted = second;
            if (!second) return;
            from = Qt.point(event.x, event.y);
            since = Date.now();
            root.show(event.x, event.y);
        }
        property point from
        property real since
        property bool moved: false
        onPositionChanged: event => {
            if (!moved && Math.hypot(event.x - from.x, event.y - from.y) < 5) return;
            moved = true;
            menu.follow(mapToItem(null, event.x, event.y));
        }
        onReleased: event => {
            if (moved && Date.now() - since > 200 && menu.hit(mapToItem(null, event.x, event.y))) menu.release(mapToItem(null, event.x, event.y));
            moved = false;
        }
    }
    Rectangle {
        anchors.fill: parent; anchors.margins: -2
        visible: opacity > 0
        opacity: root.highlightsTarget && menu.isOpen && !menu.preview ? 1 : 0
        color: "transparent"; radius: root.targetRadius + 2
        border.width: 2; border.color: menu.tint
        Behavior on opacity { NumberAnimation { duration: Theme.duration(100) } }
    }
    SMenu { id: menu; opaque: root.opaque; label: Theme.tr("Контекстне меню"); onChosen: item => root.chosen(item); onPreviewClicked: root.previewClicked() }
}
