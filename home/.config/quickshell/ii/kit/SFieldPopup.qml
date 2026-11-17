import QtQuick
import QtQuick.Templates as T

/**
 * A list on glass under a field: choices of a combo box, search suggestions, the menu of the right button.
 * The focus stays in the text: the owner passes its keys to handleKey().
 * items: [{ title, detail, icon, checked, enabled, header: true, separator: true, … }]
 */
T.Popup {
    id: root
    property var items: []
    property int current: -1
    property string controlSize: "regular"
    property string emptyText // Shown when there is nothing to choose
    property real maxHeight: 300
    property bool fitContent: false // Menus are as wide as their text, lists as wide as the field
    property bool above: false
    property point at: Qt.point(0, 0) // For menus
    readonly property var m: Theme.metrics(controlSize)
    readonly property bool hasIcons: items.some(i => i.icon || i.checked !== undefined)
    property bool shown: false // false as soon as it starts to leave, while `visible` waits for the fade
    onAboutToShow: shown = true
    onAboutToHide: shown = false
    signal chosen(int index, var item)

    function selectable(i: int): bool { const it = items[i]; return !!it && !it.header && !it.separator && it.enabled !== false; }
    function move(step: int): void {
        for (let i = current < 0 && step < 0 ? items.length - 1 : current + step; i >= 0 && i < items.length; i += step)
            if (selectable(i)) { current = i; list.positionViewAtIndex(i, ListView.Contain); return; }
    }
    function choose(i: int): void { if (!selectable(i)) return; const item = items[i]; close(); chosen(i, item); }
    function handleKey(event): bool {
        if (!shown) return false;
        const plain = !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier | Qt.ShiftModifier));
        const enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
        if (event.key === Qt.Key_Down && plain) move(1);
        else if (event.key === Qt.Key_Up && plain) move(-1);
        else if (event.key === Qt.Key_PageDown) for (let i = 0; i < 8; i++) move(1);
        else if (event.key === Qt.Key_PageUp) for (let i = 0; i < 8; i++) move(-1);
        else if (enter && selectable(current)) choose(current);
        else if (event.key === Qt.Key_Escape) close();
        else return false;
        event.accepted = true;
        return true;
    }
    function show(): void {
        if (shown || !parent) return;
        current = -1;
        const window = parent.Window.window;
        const top = parent.mapToItem(null, 0, at.y).y, bottom = fitContent ? top : top + parent.height;
        const room = (window?.height ?? 10000) - bottom - 14;
        above = implicitHeight > room && top - 14 > room;
        list.limit = Math.max(80, Math.min(maxHeight, above ? top - 14 : room));
        open();
    }
    function rowHeight(item): real { return item.separator ? 11 : item.header ? Math.round(m.font * 2.1) : Math.round(m.height * 0.93); }

    FontMetrics { id: metrics; font.family: Theme.fontFamily; font.pixelSize: root.m.font }
    padding: 5
    focus: false
    x: at.x
    y: above ? at.y - height - (fitContent ? 0 : 5) : at.y + (fitContent ? 0 : parent.height + 5)
    margins: 6
    width: fitContent ? items.reduce((w, i) => Math.max(w, metrics.advanceWidth(i.title ?? "") + metrics.advanceWidth(i.detail ?? "")), 0) + (hasIcons ? 78 : 56) : parent?.width ?? 0
    implicitHeight: list.height + padding * 2
    closePolicy: fitContent ? T.Popup.CloseOnPressOutside : T.Popup.CloseOnPressOutsideParent
    transformOrigin: above ? T.Popup.Bottom : T.Popup.Top
    enter: Transition {
        SSpring { property: "scale"; from: Theme.reduceMotion ? 1 : 0.9; to: 1; response: 0.28; dampingFraction: 0.8; epsilon: 0.001 }
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.duration(120) }
    }
    exit: Transition { // Back into the field
        SSpring { property: "scale"; to: Theme.reduceMotion ? 1 : 0.94; response: 0.18; epsilon: 0.002 }
        NumberAnimation { property: "opacity"; to: 0; duration: Theme.duration(110) }
    }
    background: SGlass { radius: Theme.radius.popup; backdrop: Theme.backdrop; live: root.visible; opaque: true } // Always over the content of its own window

    contentItem: Item {
        ListView {
            id: list
            property real limit: root.maxHeight
            width: parent.width
            height: Math.min(limit, root.items.length ? root.items.reduce((h, i) => h + root.rowHeight(i), 0) : root.emptyText ? root.m.height * 1.4 : 0)
            clip: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            model: root.items
            Accessible.role: root.fitContent ? Accessible.PopupMenu : Accessible.List
            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool lit: root.current === index
                readonly property bool under: flow.flowing ? flow.coversY(y + height / 2) : lit
                readonly property color ink: under ? Theme.selectionInk : modelData.role === "destructive" ? Theme.destructive : Theme.label
                width: list.width
                height: root.rowHeight(modelData)
                opacity: modelData.enabled === false ? Theme.disabledOpacity : 1
                Accessible.role: root.fitContent ? Accessible.MenuItem : Accessible.ListItem
                Accessible.name: modelData.title ?? ""
                Accessible.selected: lit
                Accessible.onPressAction: root.choose(index)
                Rectangle { visible: !!row.modelData.separator; anchors.centerIn: parent; width: parent.width - 20; height: 1; color: Theme.separator }
                Rectangle {
                    anchors.fill: parent
                    visible: row.lit && !flow.flowing
                    radius: Theme.concentric(Theme.radius.popup, root.padding)
                    color: mouse.pressed ? Theme.mix(Theme.selection, "#000000", 0.18) : Theme.selection
                }
                SIcon {
                    x: 9; anchors.verticalCenter: parent.verticalCenter
                    visible: !row.modelData.header && name !== ""
                    name: row.modelData.checked ? "check" : row.modelData.icon ?? ""
                    size: root.m.icon
                    color: row.under ? row.ink : Theme.label2
                }
                SText {
                    id: titleText
                    x: root.hasIcons && !row.modelData.header ? 15 + root.m.icon : 10
                    width: parent.width - x - 10 - (detailText.visible ? detailText.width + 8 : 0)
                    anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: row.modelData.header ? 2 : 0 }
                    text: row.modelData.title ?? ""
                    elide: Text.ElideRight
                    font.pixelSize: row.modelData.header ? Math.round(root.m.font * 0.86) : root.m.font
                    font.weight: row.modelData.header ? 600 : 400
                    color: row.modelData.header ? Theme.label2 : row.ink
                }
                SText {
                    id: detailText
                    visible: text !== ""
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    width: Math.min(implicitWidth, row.width * 0.45)
                    text: row.modelData.detail ?? ""
                    elide: Text.ElideRight
                    font.pixelSize: root.m.font
                    color: row.under ? row.ink : Theme.label2
                }
            }
            // The choice flows from row to row, and never holds up a key or a click
            readonly property SFlowSelection drop: SFlowSelection { id: flow; parent: list.contentItem; z: -1; pace: 1.5; corner: Theme.concentric(Theme.radius.popup, root.padding); color: mouse.pressed ? Theme.mix(Theme.selection, "#000000", 0.18) : Theme.selection }
            property int last: -1
            Connections { target: root; function onCurrentChanged() {
                const from = list.itemAtIndex(list.last), to = root.current;
                list.last = to;
                if (!from || !root.shown || !list.itemAtIndex(to)) return flow.stop();
                flow.go(Qt.rect(0, from.y, list.width, from.height), () => { const row = list.itemAtIndex(root.current); return row ? Qt.rect(0, row.y, list.width, row.height) : null; });
            } }
            SFieldScroller { flickable: list }
        }
        SText { anchors.centerIn: parent; visible: root.items.length === 0; text: root.emptyText; level: "secondary"; font.pixelSize: root.m.font }
        // One area for the whole list: a press can slide from row to row, like in a menu, and be let go outside to cancel
        MouseArea {
            id: mouse
            cursorShape: root.current >= 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
            anchors { fill: parent; rightMargin: list.contentHeight > list.height ? 12 : 0 }
            hoverEnabled: true
            function pick(e): void { const i = containsMouse ? list.indexAt(e.x, e.y + list.contentY) : -1; root.current = root.selectable(i) ? i : -1; }
            onPressed: e => pick(e)
            // A list that opens under a resting pointer must not take the choice from the keyboard
            property var rest: null
            property bool leads: false
            onVisibleChanged: { rest = null; leads = false; }
            onPositionChanged: e => {
                const p = mapToItem(null, e.x, e.y), before = rest;
                rest = p;
                if (!pressed && (!before || Math.hypot(p.x - before.x, p.y - before.y) < 1)) return;
                leads = true;
                pick(e);
            }
            onExited: if (!pressed && leads) { root.current = -1; leads = false; }
            onReleased: e => { pick(e); root.choose(root.current); }
        }
    }
}
