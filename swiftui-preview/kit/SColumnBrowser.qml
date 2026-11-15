import QtQuick

/**
 * NSBrowser, the column view of Finder. items: [{ id, title, icon, children }] ; `selectionPath` holds the ids from the root down.
 * Up and Down move in a column, Right goes into a branch, Left goes back, letters select. A divider changes the width of its column,
 * with Alt the width of all, a double click fits the names. `preview` is shown after a leaf and gets `item`.
 */
FocusScope {
    id: root
    property var items: []
    property var selectionPath: []
    property real columnWidth: 180
    property real minColumnWidth: 90
    property real maxColumnWidth: 420
    property var widths: ({}) // Column number => width
    property Component preview: null
    property string label: ""
    signal activated(var item)
    implicitWidth: 560
    implicitHeight: 260
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    Accessible.role: Accessible.List
    Accessible.name: label

    readonly property var levels: { // [{ rows, selected }]
        const list = [{ rows: items, selected: "" }];
        for (const id of selectionPath) {
            const level = list[list.length - 1], item = level.rows.find(r => String(r.id) === id);
            if (!item) break;
            level.selected = id;
            if (item.children) list.push({ rows: item.children, selected: "" }); else break;
        }
        return list;
    }
    readonly property var selectedItem: { let rows = items, item = null; for (const id of selectionPath) { const next = rows.find(r => String(r.id) === id); if (!next) break; item = next; rows = next.children ?? []; } return item; }
    readonly property bool leaf: selectedItem !== null && !selectedItem.children
    property int activeColumn: 0
    function widthOf(i: int): real { return widths[i] ?? columnWidth; }
    function setWidth(i: int, w: real, all: bool): void {
        const v = Math.max(minColumnWidth, Math.min(maxColumnWidth, w));
        if (all) { widths = {}; columnWidth = v; }
        else widths = Object.assign({}, widths, { [i]: v });
    }
    function fit(i: int): void {
        let w = 0;
        for (const r of levels[i].rows.slice(0, 1000)) w = Math.max(w, metrics.advanceWidth(r.title));
        setWidth(i, w + 78 * Math.max(1, Theme.textScale * 0.8), false);
    }
    function choose(column: int, id: string): void {
        const next = selectionPath.slice(0, column).concat(id === "" ? [] : [id]);
        if (next.join("/") !== selectionPath.join("/")) selectionPath = next;
        activeColumn = column;
    }
    function enter(column: int): void { // The keyboard goes to this column
        const list = columns.itemAt(column)?.list;
        if (!list) return;
        activeColumn = column;
        list.forceActiveFocus(Qt.TabFocusReason);
        if (!list.selection.length) { const first = levels[column].rows.find(r => !r.disabled); if (first) choose(column, String(first.id)); }
        list.byKeyboard = true;
        Qt.callLater(reveal);
    }
    property bool closing: false
    property bool settled: false
    Component.onCompleted: Qt.callLater(() => settled = true)
    Component.onDestruction: closing = true
    function reveal(): void {
        if (closing) return;
        let right = 0;
        for (let i = 0; i < levels.length; i++) right += widthOf(i);
        flick.contentX = right > flick.width || leaf ? Math.max(0, flick.contentWidth - flick.width) : 0;
    }
    // A number as the model would create all columns again and lose the focus
    ListModel { id: places }
    onLevelsChanged: {
        while (places.count > levels.length) places.remove(places.count - 1);
        while (places.count < levels.length) places.append({});
        Qt.callLater(reveal);
    }
    onActiveFocusChanged: if (activeFocus) Qt.callLater(() => { if (root.activeFocus && !columns.itemAt(root.activeColumn)?.list.activeFocus) root.enter(Math.min(root.activeColumn, root.levels.length - 1)); })
    activeFocusOnTab: true
    FontMetrics { id: metrics; font.family: Theme.fontFamily; font.pixelSize: Theme.textSize("body") }

    Rectangle { anchors.fill: parent; radius: Theme.radius.small; color: Theme.contentBg }
    Flickable {
        id: flick
        anchors.fill: parent; anchors.margins: 1
        clip: true
        acceptedButtons: Qt.NoButton
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: Math.max(width, row.width)
        onWidthChanged: Qt.callLater(root.reveal)
        onContentWidthChanged: if (!sizing.busy) Qt.callLater(root.reveal)
        contentHeight: height
        Behavior on contentX { enabled: !flick.dragging && !flick.flicking && !sizing.busy; SSpring { response: 0.35 } }
        QtObject { id: sizing; property bool busy: false }
        Row {
            id: row
            height: flick.height
            Repeater {
                id: columns
                model: places
                Item {
                    id: column
                    required property int index
                    readonly property alias list: list
                    readonly property var level: root.levels[index] ?? ({ rows: [], selected: "" })
                    width: root.widthOf(index); height: row.height
                    // A new column comes out from under the one it belongs to
                    transform: Translate { x: slide.value }
                    z: -index
                    opacity: 1 - Math.min(1, Math.abs(slide.value) / 60)
                    SSpringValue { id: slide; response: 0.34; dampingFraction: 0.86 }
                    Component.onCompleted: if (index > 0 && root.settled && !Theme.reduceMotion) { slide.track(-46); slide.animateTo(0, 0); }
                    SList {
                        id: list
                        anchors.fill: parent; anchors.rightMargin: 1
                        listStyle: "plain"
                        rowSeparator: "hidden"
                        animateChanges: false
                        activeFocusOnTab: false
                        label: root.label
                        insetLeft: 10; insetRight: 8
                        property var source: column.level.rows
                        // `children` would make an outline of the row: here they only mean the arrow
                        rows: source.map(r => ({ id: r.id, title: r.title, icon: r.icon, tint: r.tint, badge: r.badge, disabled: r.disabled, link: r.children !== undefined, elideMiddle: true }))
                        selection: column.level.selected !== "" ? [column.level.selected] : []
                        // The own clicks of the list break the binding, so it is told again
                        Connections { target: column; function onLevelChanged() { const want = column.level.selected; if ((list.selection[0] ?? "") !== want) { list.selection = want !== "" ? [want] : []; } if (want !== "" && list.currentKey !== want) list.pick(want); } }
                        onSelectionChanged: if (activeFocus && (selection[0] ?? "") !== column.level.selected) root.choose(column.index, selection[0] ?? "")
                        onActiveFocusChanged: if (activeFocus) root.activeColumn = column.index
                        onActivated: root.activated(root.selectedItem)
                        keyFilter: event => {
                            if (event.key === Qt.Key_Right) { if (root.levels.length > column.index + 1) root.enter(column.index + 1); return true; }
                            if (event.key === Qt.Key_Left) { if (column.index > 0) { root.enter(column.index - 1); root.choose(column.index - 1, root.selectionPath[column.index - 1]); } return true; }
                            return false;
                        }
                    }
                    SText { visible: column.level.rows.length === 0; anchors.centerIn: parent; text: Theme.tr("Порожньо"); level: "tertiary" }
                    Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: grip.containsMouse || grip.pressed ? Theme.controlBorder : Theme.separator }
                    MouseArea {
                        id: grip
                        property real grab: 0
                        anchors.right: parent.right; anchors.rightMargin: -3
                        width: 9; height: parent.height
                        z: 5
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: Qt.SplitHCursor
                        onPressed: event => { sizing.busy = true; grab = column.width - mapToItem(column, event.x, 0).x; }
                        onPositionChanged: event => { if (pressed) root.setWidth(column.index, mapToItem(column, event.x, 0).x + grab, (event.modifiers & Qt.AltModifier) !== 0); }
                        onReleased: sizing.busy = false
                        onCanceled: sizing.busy = false
                        onDoubleClicked: root.fit(column.index)
                    }
                }
            }
            Loader {
                active: root.preview !== null && root.leaf
                visible: active
                width: Math.max(180, flick.width - x); height: row.height
                sourceComponent: Item { id: slot; Component.onCompleted: root.preview.createObject(slot, { browser: root }) }
            }
        }
    }
    SListScroller { flick: flick; vertical: false; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } }
    Rectangle { anchors.fill: parent; radius: Theme.radius.small; color: "transparent"; border.width: 1; border.color: Theme.controlBorder }
}
