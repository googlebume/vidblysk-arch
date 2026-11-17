import QtQuick

/**
 * Table(rows, selection:, sortOrder:) { TableColumn("Name", value: \.name) … }
 * columns: [{ id, title, width, minWidth, maxWidth, alignment: "leading|center|trailing", sortable, hideable, resizable, movable, hidden,
 *   flexible: takes the room the others leave, not less than minWidth,
 *   editable, validate: text => error, parse: text => value, text: row => string, compare: (a, b) => number, icon: row => name, image: row => source, mono }]
 * rows: [{ id, <column id>: value, children: [...] , disabled }]; `children` makes a DisclosureTableRow.
 * sortOrder: [{ column, order: "forward" | "reverse" }]. A click on a header sorts by it, Shift and a click adds one more key.
 * Header: drag moves a column, the divider changes its width, a double click on it fits, the right button opens the menu. By keyboard:
 * Space sorts, Alt+Left/Right changes the width, Ctrl+Left/Right moves, Menu or Shift+F10 opens the menu.
 * Cells: Right goes from the row to its cells, Left back, Enter or F2 or a double click edits, Tab goes to the next editable cell.
 * tableStyle: automatic/inset, bordered. `customization` is TableColumnCustomization: { order, hidden, widths }, can be saved as JSON.
 */
FocusScope {
    id: root
    property var columns: []
    property var rows: []
    property var sortOrder: []
    property var selection: []
    property string selectionMode: "single"
    property string tableStyle: "automatic"
    property bool alternatingRowBackgrounds: true
    property bool columnHeadersVisible: true // .tableColumnHeaders(.hidden)
    property string controlSize: "regular"
    property var customization: ({ order: [], hidden: {}, widths: {} })
    property var expanded: []
    property var totals: null // { <column id>: text }: a footer row in the same columns
    property string footer: ""
    property Component placeholder: null
    property bool loading: false
    property string label: ""
    property bool animateChanges: true // false: rows and columns are at their new places at once, for data that comes every second
    property bool asynchronousImages: true // false: for icons of a theme, Qt reads those only in one thread
    signal activated(string id)
    signal edited(string id, string column, var value)
    signal deleteRequested(var ids)
    signal contextRequested(string id, real x, real y)

    readonly property alias list: list
    readonly property alias flick: wide
    readonly property alias headers: headers
    readonly property bool bordered: tableStyle === "bordered"
    readonly property real cellPadding: 8
    readonly property real sideInset: bordered ? 4 : 10
    readonly property int count: list.count
    property string cellColumn: "" // The cell under the keyboard, "" is the whole row
    property var editing: null // { key, column }

    implicitWidth: 520
    implicitHeight: 280
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    Accessible.role: Accessible.Table
    Accessible.name: label

    // ---- Columns
    readonly property var byId: { const m = {}; for (const c of columns) m[c.id] = c; return m; }
    readonly property var ids: columns.map(c => c.id)
    readonly property var fullOrder: { const known = (customization.order ?? []).filter(id => byId[id]); return known.concat(ids.filter(id => !known.includes(id))); }
    readonly property var hiddenColumns: Object.assign({}, columns.reduce((m, c) => { if (c.hidden) m[c.id] = true; return m; }, {}), customization.hidden ?? {})
    readonly property var visibleOrder: fullOrder.filter(id => !hiddenColumns[id])
    readonly property string firstColumn: visibleOrder[0] ?? ""
    property var dragged: null // { id, x, grab } while a header is moved
    function widthOf(id: string): real {
        const c = byId[id];
        return c ? flexes(c) ? limit(c, flexWidth) : ownWidth(c) : 0;
    }
    function flexes(c: var): bool { return c.flexible === true && customization.widths?.[c.id] === undefined; } // Until its width is set by hand
    function ownWidth(c: var): real { return limit(c, customization.widths?.[c.id] ?? (c.width ?? 120) * Math.max(1, Theme.textScale * 0.9)); }
    readonly property real flexWidth: {
        const list = visibleOrder.map(id => byId[id]), n = list.filter(flexes).length;
        return n ? Math.floor((wide.width - sideInset * 2 - list.reduce((sum, c) => sum + (flexes(c) ? 0 : ownWidth(c)), 0)) / n) : 0;
    }
    function limit(c: var, w: real): real { return Math.max(c.minWidth ?? 44, Math.min(c.maxWidth ?? 900, w)); }
    readonly property var places: { // id => x
        const m = {};
        let x = sideInset;
        for (const id of visibleOrder) { m[id] = x; x += widthOf(id); }
        m[""] = x + sideInset;
        return m;
    }
    readonly property real totalWidth: places[""]
    property bool glide: false // Columns spring only when their order changes, not while a width is dragged
    function customize(change: var): void { customization = Object.assign({}, customization, change); }
    function setColumnWidth(id: string, w: real): void { glide = false; customize({ widths: Object.assign({}, customization.widths, { [id]: Math.round(limit(byId[id], w)) }) }); }
    function setColumnHidden(id: string, hidden: bool): void {
        if (hidden && visibleOrder.length <= 1) return; // One column always stays
        glide = true;
        if (hidden && cellColumn === id) cellColumn = "";
        customize({ hidden: Object.assign({}, hiddenColumns, { [id]: hidden }) });
    }
    function moveColumn(id: string, to: int): void { // `to` counts visible columns
        const visible = visibleOrder.filter(v => v !== id), before = visible[to];
        const order = fullOrder.filter(v => v !== id);
        order.splice(before === undefined ? order.length : order.indexOf(before), 0, id);
        glide = true;
        if (order.join() !== fullOrder.join()) customize({ order: order });
    }
    function textOf(row: var, column: var): string {
        if (column.text) return column.text(row);
        const v = row[column.id];
        return v === undefined || v === null ? "" : String(v);
    }
    function fitColumn(id: string): void {
        const c = byId[id];
        let w = head.advanceWidth(c.title) + 24, n = 0;
        const icon = c.icon || c.image ? 23 : 0;
        const walk = (rows, depth) => { for (const r of rows) {
            if (++n > 5000) return;
            w = Math.max(w, (c.mono ? mono : body).advanceWidth(textOf(r, c)) + icon + (id === firstColumn ? depth * list.indentWidth + (list.outline ? list.chevronWidth : 0) : 0));
            if (r.children && list.expandedMap[r.id]) walk(r.children, depth + 1);
        } };
        walk(rows, 0);
        setColumnWidth(id, Math.ceil(w) + cellPadding * 2 + 2);
    }
    FontMetrics { id: body; font.family: Theme.fontFamily; font.pixelSize: Theme.textSize("body") }
    FontMetrics { id: mono; font.family: Theme.monoFamily; font.pixelSize: Theme.textSize("callout") }
    FontMetrics { id: head; font.family: Theme.fontFamily; font.pixelSize: Theme.textSize("subheadline"); font.weight: 600 }

    // ---- Order of rows
    readonly property var sortedRows: {
        const keys = sortOrder.filter(s => byId[s.column]);
        if (!keys.length) return rows;
        const plain = (a, b) => typeof a === "number" && typeof b === "number" ? a - b : a === b ? 0 : a === undefined || a === null ? 1 : b === undefined || b === null ? -1
            : typeof a === "string" && typeof b === "string" ? a.localeCompare(b) : a < b ? -1 : 1;
        const by = keys.map(s => { const c = byId[s.column], sign = s.order === "reverse" ? -1 : 1; return c.compare ? (a, b) => sign * c.compare(a, b) : (a, b) => sign * plain(a[c.id], b[c.id]); });
        const compare = (a, b) => { for (const f of by) { const v = f(a, b); if (v) return v; } return 0; };
        const sort = list => list.slice().sort(compare).map(r => r.children ? Object.assign({}, r, { children: sort(r.children) }) : r);
        return sort(rows);
    }
    function sortBy(id: string, add: bool): void {
        const c = byId[id];
        if (!c || c.sortable === false) return;
        const at = sortOrder.findIndex(s => s.column === id), first = c.firstOrder ?? "forward";
        const flip = o => o === "forward" ? "reverse" : "forward";
        if (add) sortOrder = at < 0 ? sortOrder.concat([{ column: id, order: first }]) : sortOrder.map((s, i) => i === at ? { column: id, order: flip(s.order) } : s);
        else sortOrder = [{ column: id, order: at === 0 ? flip(sortOrder[0].order) : first }];
    }

    // ---- Cells
    function editable(key: string, column: string): bool { const e = list.entryOf(key), c = byId[column]; return e !== undefined && !e.row.disabled && (typeof c?.editable === "function" ? c.editable(e.row) : c?.editable === true); }
    function startEdit(key: string, column: string): void {
        if (!editable(key, column)) return;
        cellColumn = column;
        revealColumn(column);
        editing = { key: key, column: column };
    }
    function endEdit(): void { editing = null; list.forceActiveFocus(Qt.MouseFocusReason); }
    function commit(key: string, column: string, text: string): void {
        const c = byId[column], value = c.parse ? c.parse(text) : typeof list.entryOf(key)?.row[column] === "number" ? Number(text.replace(",", ".")) : text;
        const change = rows => rows.map(r => String(r.id) === key ? Object.assign({}, r, { [column]: value }) : r.children ? Object.assign({}, r, { children: change(r.children) }) : r);
        rows = change(rows);
        edited(key, column, value);
        Qt.callLater(list.reveal, key); // Sorting may have moved the row
    }
    function errorOf(key: string, column: string, text: string): string {
        const c = byId[column];
        if (c.validate) return c.validate(text) ?? "";
        return typeof list.entryOf(key)?.row[column] === "number" && (text.trim() === "" || isNaN(Number(text.replace(",", ".")))) ? Theme.tr("Потрібне число") : "";
    }
    function stepEdit(key: string, column: string, direction: int): void { // Tab: the next editable cell, also in the next row
        let i = list.entryOf(key)?.i ?? -1, c = visibleOrder.indexOf(column);
        for (let n = 0; n < 2000 && i >= 0; n++) {
            c += direction;
            if (c < 0 || c >= visibleOrder.length) { i += direction; c = direction > 0 ? 0 : visibleOrder.length - 1; }
            const e = list.rowAt(i);
            if (!e) break;
            if (editable(e.key, visibleOrder[c])) { list.pick(e.key); list.reveal(e.key); return startEdit(e.key, visibleOrder[c]); }
        }
    }
    function revealColumn(id: string): void {
        const x = places[id], w = widthOf(id);
        if (x < wide.contentX) wide.contentX = Math.max(0, x - sideInset);
        else if (x + w > wide.contentX + wide.width) wide.contentX = Math.max(0, Math.min(x, x + w - wide.width + sideInset));
    }
    function columnAt(x: real): string { for (const id of visibleOrder) if (x >= places[id] && x < places[id] + widthOf(id)) return id; return ""; }
    function handleKey(event: var): bool {
        const key = list.currentKey, row = list.entryOf(key)?.row, i = visibleOrder.indexOf(cellColumn);
        if (event.key === Qt.Key_Right && row) {
            if (i < 0 && row.children && !list.expandedMap[key]) return false; // Opens the branch
            if (event.modifiers & Qt.AltModifier) return false;
            if (i < visibleOrder.length - 1) { cellColumn = visibleOrder[i + 1]; revealColumn(cellColumn); }
            return true;
        }
        if (event.key === Qt.Key_Left && row && i >= 0) { cellColumn = i > 0 ? visibleOrder[i - 1] : ""; if (cellColumn !== "") revealColumn(cellColumn); else wide.contentX = 0; return true; }
        if (event.key === Qt.Key_Escape && i >= 0) { cellColumn = ""; return true; }
        if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_F2) && row) {
            const c = i >= 0 ? cellColumn : event.key === Qt.Key_F2 ? visibleOrder.find(id => editable(key, id)) ?? "" : "";
            if (c !== "" && editable(key, c)) { if (!event.isAutoRepeat) startEdit(key, c); return true; }
        }
        if ((event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) && list.selection.length) { deleteRequested(list.selection); return true; }
        return false;
    }

    // ---- Menu of the header
    SListMenu { id: menu; label: Theme.tr("Колонки") }
    function headerItems(id: string): var {
        const c = byId[id], first = [];
        if (c && c.sortable !== false) first.push({ text: Theme.tr("За зростанням"), icon: "arrow_upward", action: () => root.sortOrder = [{ column: id, order: "forward" }] },
            { text: Theme.tr("За спаданням"), icon: "arrow_downward", action: () => root.sortOrder = [{ column: id, order: "reverse" }] }, "-");
        if (c) first.push({ text: Theme.tr("Ширина за вмістом"), icon: "fit_width", action: () => root.fitColumn(id) });
        first.push({ text: Theme.tr("Усі колонки за вмістом"), icon: "width_full", action: () => { for (const v of root.visibleOrder) root.fitColumn(v); } }, "-");
        return first.concat(fullOrder.map(v => ({ text: byId[v].title, checked: !hiddenColumns[v], enabled: byId[v].hideable !== false && (hiddenColumns[v] || visibleOrder.length > 1), action: () => root.setColumnHidden(v, !root.hiddenColumns[v]) })),
            ["-", { text: Theme.tr("Повернути як було"), action: () => { root.glide = true; root.customization = { order: [], hidden: {}, widths: {} }; } }]);
    }

    Rectangle { anchors.fill: parent; radius: Theme.radius.small; color: Theme.contentBg }
    Flickable { // Horizontal: the header and the rows go together, only the rows scroll vertically
        id: wide
        anchors.fill: parent
        anchors.margins: root.bordered ? 1 : 0
        anchors.bottomMargin: note.visible ? note.height : root.bordered ? 1 : 0
        clip: true
        acceptedButtons: Qt.NoButton
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: Math.max(width, root.totalWidth)
        contentHeight: height
        onContentWidthChanged: if (contentX > contentWidth - width) contentX = Math.max(0, contentWidth - width)
        Item {
            id: header
            visible: root.columnHeadersVisible
            width: wide.contentWidth
            height: visible ? Math.max(24, Math.round(Theme.textSize("subheadline") * 1.3) + 10) : 0
            z: 3
            Rectangle { anchors.fill: parent; color: Theme.windowBg }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.separator }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onClicked: event => menu.openAt(header, event.x, event.y, root.headerItems("")) }
            Repeater {
                id: headers
                model: root.ids
                SControl {
                    id: cell
                    required property string modelData
                    readonly property var column: root.byId[modelData] ?? ({ title: "" })
                    readonly property int rank: root.sortOrder.findIndex(s => s.column === modelData)
                    readonly property bool forward: rank >= 0 && root.sortOrder[rank].order !== "reverse"
                    readonly property bool moving: root.dragged?.id === modelData
                    property bool shift: false
                    property real startX: 0
                    visible: !root.hiddenColumns[modelData]
                    x: moving ? root.dragged.x : root.places[modelData] ?? 0
                    Behavior on x { enabled: root.glide && root.animateChanges && !cell.moving; SSpring { response: 0.3 } }
                    width: root.widthOf(modelData); height: header.height
                    z: moving ? 5 : 0
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    role: Accessible.ColumnHeader
                    label: column.title + (rank < 0 ? "" : forward ? Theme.tr(", за зростанням") : Theme.tr(", за спаданням"))
                    onRightClicked: (px, py) => menu.openAt(cell, px, py, root.headerItems(modelData))
                    onPressed: { startX = pressPoint.x; wasMoved = false; mousePressed = !keyDown; }
                    // A page that scrolls must not take the drag of a column away
                    Component.onCompleted: { for (const c of children) if (c instanceof MouseArea) c.preventStealing = true; }
                    onPressPointChanged: {
                        if (!mousePressed || column.movable === false) return;
                        if (!moving && Math.abs(pressPoint.x - startX) > 5 && root.visibleOrder.length > 1) root.dragged = { id: modelData, x: x, grab: startX };
                        if (moving) dragTo(mapToItem(header, pressPoint.x, 0).x);
                    }
                    property bool mousePressed: false
                    property bool wasMoved: false
                    function dragTo(px: real): void {
                        const w = width, nx = Math.max(-w * 0.3, Math.min(wide.contentWidth - w * 0.7, px - root.dragged.grab));
                        root.dragged = { id: modelData, x: nx, grab: root.dragged.grab };
                        // A neighbour gives way when the edge of the moved column passes its middle
                        const order = root.visibleOrder, at = order.indexOf(modelData);
                        let to = at;
                        while (to < order.length - 1 && nx + w > root.places[order[to + 1]] + root.widthOf(order[to + 1]) / 2) to++;
                        if (to === at && to > 0 && nx < root.places[order[to - 1]] + root.widthOf(order[to - 1]) / 2) to--;
                        if (to !== at && root.byId[order[to]].movable !== false) root.moveColumn(modelData, to);
                    }
                    onReleased: { mousePressed = false; wasMoved = moving; if (moving) { root.glide = true; root.dragged = null; } }
                    onClicked: { if (!wasMoved) root.sortBy(modelData, shift); wasMoved = false; }
                    Keys.priority: Keys.BeforeItem
                    Keys.onPressed: event => {
                        const way = event.key === Qt.Key_Right ? 1 : event.key === Qt.Key_Left ? -1 : 0;
                        event.accepted = true;
                        shift = (event.modifiers & Qt.ShiftModifier) !== 0;
                        if (way && event.modifiers & Qt.AltModifier) root.setColumnWidth(modelData, width + way * 10);
                        else if (way && event.modifiers & Qt.ControlModifier) { const to = root.visibleOrder.indexOf(modelData) + way; if (to >= 0 && to < root.visibleOrder.length) root.moveColumn(modelData, to); }
                        else if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && shift)) menu.open(cell, root.headerItems(modelData), "below");
                        else if (event.key === Qt.Key_Down) list.forceActiveFocus(Qt.TabFocusReason);
                        else event.accepted = false;
                    }
                    SListPointer { onPressedChanged: { if (pressed) cell.shift = (modifiers & Qt.ShiftModifier) !== 0; } }
                    plate: bed
                    cursorShape: cell.column.sortable !== false ? Qt.PointingHandCursor : Qt.ArrowCursor
                    Rectangle {
                        id: bed
                        anchors.fill: parent; anchors.bottomMargin: 1
                        color: cell.moving ? Theme.raisedBg : cell.down && cell.column.sortable !== false ? Theme.fillPressed : cell.hovered && cell.column.sortable !== false ? Theme.fill2 : "transparent"
                        border.width: cell.moving ? 1 : 0; border.color: Theme.separator
                        SFocusRing { shown: cell.focusVisible; gap: -3; targetRadius: 4 }
                    }
                    SText {
                        id: title
                        anchors.verticalCenter: parent.verticalCenter
                        x: root.cellPadding
                        width: parent.width - root.cellPadding * 2 - (cell.rank >= 0 ? sign.width + 2 : 0)
                        text: cell.column.title
                        elide: Text.ElideRight
                        style: "subheadline"
                        weight: cell.rank === 0 ? 700 : 500
                        level: cell.rank === 0 ? "primary" : "secondary"
                        horizontalAlignment: cell.column.alignment === "trailing" ? Text.AlignRight : cell.column.alignment === "center" ? Text.AlignHCenter : Text.AlignLeft
                    }
                    Row {
                        id: sign
                        visible: cell.rank >= 0
                        anchors { right: parent.right; rightMargin: root.cellPadding - 3; verticalCenter: parent.verticalCenter }
                        SText { visible: root.sortOrder.length > 1; text: cell.rank + 1; style: "caption2"; level: "secondary"; anchors.verticalCenter: parent.verticalCenter }
                        SIcon { name: "keyboard_arrow_up"; size: 14 * Theme.textScale; weight: 600; color: Theme.label2; rotation: cell.forward ? 0 : 180; Behavior on rotation { SSpring { response: 0.35; dampingFraction: 0.7 } } }
                    }
                    Rectangle { anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 1; height: parent.height - 10; color: Theme.separator }
                }
            }
            Repeater { // Dividers lie over two headers, so they are apart from them
                model: root.ids
                MouseArea {
                    id: divider
                    required property string modelData
                    property real grab: 0
                    property bool own: root.byId[modelData]?.resizable !== false
                    objectName: "divider-" + modelData
                    visible: own && !root.hiddenColumns[modelData] && root.dragged === null
                    x: (root.places[modelData] ?? 0) + root.widthOf(modelData) - 5
                    z: 6
                    width: 10; height: header.height
                    hoverEnabled: true
                    preventStealing: true
                    cursorShape: Qt.SplitHCursor
                    onPressed: event => grab = root.widthOf(modelData) - mapToItem(header, event.x, 0).x
                    onPositionChanged: event => { if (pressed) root.setColumnWidth(modelData, mapToItem(header, event.x, 0).x + grab); }
                    onDoubleClicked: root.fitColumn(modelData)
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 2; height: parent.height; color: Theme.accent; visible: divider.containsMouse || divider.pressed }
                }
            }
        }
        SList {
            id: list
            function rowAt(i: int): var { return i >= 0 && i < count ? entryAt(i) : undefined; }
            focus: true
            y: header.height
            width: wide.contentWidth; height: wide.height - y - sums.height
            listStyle: "plain"
            label: root.label
            controlSize: root.controlSize
            animateChanges: root.animateChanges
            insetLeft: root.sideInset + root.cellPadding; insetRight: root.sideInset
            rowSeparator: root.alternatingRowBackgrounds ? "hidden" : "visible"
            alternatingRowBackgrounds: root.alternatingRowBackgrounds
            selectionMode: root.selectionMode
            rows: root.sortedRows
            selection: root.selection
            expanded: root.expanded
            showsScroller: false
            keyFilter: event => root.handleKey(event)
            onSelectionChanged: if (root.ready && root.selection !== selection) kept.take(selection)
            onExpandedChanged: if (root.ready && root.expanded !== expanded) keptOpen.take(expanded)
            onContextRequested: (id, x, y) => { const p = mapToItem(root, x, y); root.contextRequested(id, p.x, p.y); }
            onActivated: id => { if (root.pressedColumn !== "" && root.editable(id, root.pressedColumn)) root.startEdit(id, root.pressedColumn); else root.activated(id); }
            onCurrentKeyChanged: if (!byKeyboard) root.cellColumn = ""
            typeText: row => { const c = root.byId[root.sortOrder[0]?.column] ?? root.byId[root.firstColumn]; return c ? root.textOf(row, c) : ""; }
            rowDelegate: Component {
                Item {
                    id: strip
                    required property var line
                    anchors.fill: parent
                    Repeater {
                        model: root.ids
                        Item {
                            id: box
                            required property string modelData
                            readonly property var column: root.byId[modelData] ?? ({})
                            readonly property bool moving: root.dragged?.id === modelData
                            readonly property bool isFirst: root.firstColumn === modelData
                            readonly property bool editing: root.editing !== null && !strip.line.leaving && root.editing.key === strip.line.key && root.editing.column === modelData
                            readonly property real lead: isFirst ? strip.line.lead - strip.line.list.insetLeft : 0
                            readonly property string glyph: column.icon && strip.line.entry ? column.icon(strip.line.row) ?? "" : ""
                            readonly property string photo: column.image && strip.line.entry ? column.image(strip.line.row) ?? "" : "" // Instead of the symbol
                            visible: !root.hiddenColumns[modelData]
                            x: moving ? root.dragged.x : root.places[modelData] ?? 0
                            Behavior on x { enabled: root.glide && root.animateChanges && !box.moving; SSpring { response: 0.3 } }
                            width: root.widthOf(modelData); height: strip.height
                            opacity: moving ? 0.75 : 1
                            Accessible.role: Accessible.Cell
                            Accessible.name: words.text
                            Rectangle { // The cell under the keyboard
                                anchors.fill: parent; anchors.margins: 1
                                visible: root.cellColumn === box.modelData && strip.line.list.currentKey === strip.line.key && strip.line.key !== "" && list.focused && !box.editing
                                radius: 4; color: "transparent"
                                border.width: 2; border.color: strip.line.strong ? strip.line.ink : Theme.focusRing
                            }
                            SIcon { id: mark; visible: box.glyph !== "" && box.photo === ""; x: root.cellPadding + box.lead; anchors.verticalCenter: parent.verticalCenter; name: box.glyph; size: 16 * Theme.textScale; filled: true; color: strip.line.strong ? strip.line.ink : strip.line.itemTint }
                            Image {
                                id: photo
                                visible: box.photo !== ""
                                x: root.cellPadding + box.lead
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.round(18 * Theme.textScale); height: width
                                sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
                                source: box.photo
                                asynchronous: root.asynchronousImages
                                fillMode: Image.PreserveAspectFit
                            }
                            SText {
                                id: words
                                x: root.cellPadding + box.lead + (photo.visible ? photo.width + 6 : mark.visible ? mark.width + 6 : 0)
                                width: Math.max(0, parent.width - x - root.cellPadding)
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !box.editing
                                text: strip.line.entry ? root.textOf(strip.line.row, box.column) : ""
                                elide: box.isFirst ? Text.ElideMiddle : Text.ElideRight
                                color: box.isFirst || strip.line.strong ? strip.line.ink : strip.line.ink2
                                font.family: box.column.mono ? Theme.monoFamily : Theme.fontFamily
                                font.pixelSize: Theme.textSize(box.column.mono ? "callout" : "body")
                                font.features: ({ tnum: 1 })
                                horizontalAlignment: box.column.alignment === "trailing" ? Text.AlignRight : box.column.alignment === "center" ? Text.AlignHCenter : Text.AlignLeft
                            }
                            Loader {
                                active: box.editing
                                x: words.x - 6; width: words.width + 12
                                anchors.verticalCenter: parent.verticalCenter
                                sourceComponent: SListField {
                                    align: words.horizontalAlignment
                                    font.family: words.font.family
                                    error: root.errorOf(strip.line.key, box.modelData, inputItem.text)
                                    onCommit: text => { const key = strip.line.key; root.endEdit(); root.commit(key, box.modelData, text); }
                                    onCancel: root.endEdit()
                                    onStep: way => Qt.callLater(root.stepEdit, strip.line.key, box.modelData, way)
                                }
                                onLoaded: item.start(words.text) // Now, not later: the next key belongs to it
                            }
                        }
                    }
                }
            }
            placeholder: root.placeholder
            loading: root.loading
        }
        HoverHandler { id: over; onPointChanged: root.pressedColumn = root.columnAt(point.position.x) }
        Item { // Totals
            id: sums
            visible: root.totals !== null
            y: wide.height - height
            width: wide.contentWidth; height: visible ? Math.max(24, Theme.textSize("body") + 12) : 0
            Rectangle { anchors.fill: parent; color: Theme.windowBg }
            Rectangle { width: parent.width; height: 1; color: Theme.separator }
            Repeater {
                model: sums.visible ? root.ids : []
                SText {
                    required property string modelData
                    visible: !root.hiddenColumns[modelData]
                    x: (root.places[modelData] ?? 0) + root.cellPadding
                    width: root.widthOf(modelData) - root.cellPadding * 2
                    height: sums.height; verticalAlignment: Text.AlignVCenter
                    text: root.totals?.[modelData] ?? ""
                    elide: Text.ElideRight; emphasized: true
                    font.features: ({ tnum: 1 })
                    horizontalAlignment: root.byId[modelData]?.alignment === "trailing" ? Text.AlignRight : root.byId[modelData]?.alignment === "center" ? Text.AlignHCenter : Text.AlignLeft
                }
            }
        }
    }
    SKeep { id: kept; of: root; name: "selection"; root.selection: kept.next }
    SKeep { id: keptOpen; of: root; name: "expanded"; root.expanded: keptOpen.next }
    property bool ready: false
    Component.onCompleted: ready = true
    property string pressedColumn: ""
    onSelectionChanged: if (list.selection !== selection) list.selection = selection
    onExpandedChanged: if (list.expanded !== expanded) list.expanded = expanded
    Item {
        id: note
        visible: root.footer !== ""
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: visible ? Math.max(24, words2.implicitHeight + 10) : 0
        Rectangle { width: parent.width; height: 1; color: Theme.separator }
        SText { id: words2; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 24); text: root.footer; style: "subheadline"; level: "secondary"; elide: Text.ElideRight }
    }
    SListScroller { flick: list.flick; anchors { right: parent.right; top: parent.top; topMargin: header.height; bottom: parent.bottom; bottomMargin: sums.height + note.height } }
    SListScroller { flick: wide; vertical: false; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: note.height + sums.height } }
    Rectangle { anchors.fill: parent; visible: root.bordered; radius: Theme.radius.small; color: "transparent"; border.width: 1; border.color: Theme.controlBorder }
}
