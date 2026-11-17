import QtQuick

/**
 * A collection: LazyVGrid(columns: [GridItem(.adaptive(minimum:))]) with selection, like icons in Finder. Only visible tiles exist.
 * items: [{ id, title, icon, tint, image, disabled }]. selectionMode: none, single, multiple.
 * A drag from an empty place draws a frame that selects, with Shift or Ctrl it adds. Arrows go in two dimensions, with Shift they extend,
 * Home and End, Ctrl+A, letters, Enter opens.
 */
FocusScope {
    id: root
    SKeep { id: kept; of: root; name: "selection"; root.selection: kept.next }
    property var items: []
    property string selectionMode: "multiple"
    property var selection: []
    property real minimumItemWidth: 96
    property real itemHeight: 104 + Math.round((Theme.textScale - 1) * 24)
    property real spacing: 8
    property real padding: 12
    property Component tileDelegate: null // Your own tile. Gets `tile`: tile.item, tile.selected, tile.strong
    property string label: ""
    signal activated(string id)
    signal deleteRequested(var ids)
    signal contextRequested(string id, real x, real y)
    readonly property int columns: Math.max(1, Math.floor((flick.width - padding * 2 + spacing) / (minimumItemWidth * Math.max(1, Theme.textScale * 0.85) + spacing)))
    readonly property real tileWidth: (flick.width - padding * 2 + spacing) / columns - spacing
    readonly property bool focused: activeFocus && Theme.windowActive
    readonly property alias flick: flick
    property var selectedMap: ({})
    property string currentKey: ""
    property string anchorKey: ""
    property string typed: ""
    property bool byKeyboard: false
    property bool ready: false
    readonly property alias cells: cells
    implicitWidth: 480
    implicitHeight: 280
    activeFocusOnTab: true
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    Accessible.role: Accessible.List
    Accessible.name: label
    onSelectionChanged: {
        const before = Object.keys(selectedMap), m = {};
        for (const k of selection) m[k] = true;
        selectedMap = m;
        const from = before.length === 1 ? before[0] : "", to = selection.length === 1 ? String(selection[0]) : "";
        if (from === to) return;
        // One tile to another: the plate flows there and the name lights up. A frame or many tiles only change
        if (from === "" || to === "" || tileDelegate || mouse.framing || !cells.cellOf(to) || !(cells.cellOf(from) || flow.flowing)) return flow.stop();
        flow.go(plateOf(from), () => root.plateOf(String(root.selection[0] ?? "")));
    }
    function plateOf(key: string): rect {
        const cell = cells.cellOf(key), tile = cell?.children[0], r = tile?.pictureRect;
        return r ? Qt.rect(cell.x + r.x, cell.y + r.y, r.width, r.height) : Qt.rect(0, 0, 0, 0);
    }
    onItemsChanged: layout(true)
    onColumnsChanged: layout(true)
    onTileWidthChanged: layout(false)
    onItemHeightChanged: layout(false)
    onActiveFocusChanged: if (!activeFocus) byKeyboard = false; else if (!mouse.pressed) byKeyboard = true
    Component.onCompleted: { ready = true; layout(false); }
    Component.onDestruction: ready = false
    property int laidColumns: 0
    function layout(animate: bool): void {
        if (!ready || flick.width <= 0) return;
        // A resize moves tiles at once, a new number of columns moves them with a spring
        const spring = animate || columns !== laidColumns && laidColumns > 0, n = columns, w = tileWidth, h = itemHeight;
        laidColumns = n;
        cells.show(items.map((item, i) => ({ key: String(item.id), x: padding + (i % n) * (w + spacing), y: padding + Math.floor(i / n) * (h + spacing), w: w, h: h, item: item })), spring);
    }
    function pick(key: string): void {
        currentKey = key; anchorKey = key;
        if (selectionMode !== "none") kept.take([key]);
    }
    function range(from: string, to: string): void {
        const a = cells.entryOf(from), b = cells.entryOf(to);
        if (!a || !b || selectionMode !== "multiple") return pick(to);
        const keys = [];
        for (let i = Math.min(a.i, b.i); i <= Math.max(a.i, b.i); i++) if (!items[i].disabled) keys.push(String(items[i].id));
        kept.take(keys);
        currentKey = to;
    }
    function toggle(key: string): void {
        currentKey = key; anchorKey = key;
        if (selectionMode === "none") return;
        kept.take(selectedMap[key] ? selection.filter(k => k !== key) : selectionMode === "multiple" ? selection.concat([key]) : [key]);
    }
    function reveal(key: string): void {
        const e = cells.entryOf(key);
        if (!e) return;
        if (e.y - padding < flick.contentY) flick.contentY = Math.max(0, e.y - padding);
        else if (e.y + e.h + padding > flick.contentY + flick.height) flick.contentY = e.y + e.h + padding - flick.height;
    }
    function step(delta: int, extend: bool): void {
        const now = cells.entryOf(currentKey), n = items.length;
        if (!n) return;
        let i = now ? now.i + delta : delta > 0 ? 0 : n - 1;
        // Down from the last full row goes to the last tile, like in Finder
        if (now && delta === columns && i >= n && Math.floor(now.i / columns) < Math.floor((n - 1) / columns)) i = n - 1;
        const one = delta > 0 ? 1 : -1;
        while (i >= 0 && i < n && items[i].disabled) i += one;
        to(i, extend);
    }
    function to(i: int, extend: bool): void {
        if (i < 0 || i >= items.length || items[i].disabled) return;
        const key = String(items[i].id);
        if (extend && anchorKey !== "") range(anchorKey, key); else pick(key);
        reveal(key);
    }
    Timer { id: typing; interval: 1000 }
    Keys.onPressed: event => {
        byKeyboard = true;
        event.accepted = true;
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0, ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        switch (event.key) {
        case Qt.Key_Left: step(-1, shift); break;
        case Qt.Key_Right: step(1, shift); break;
        case Qt.Key_Up: step(-columns, shift); break;
        case Qt.Key_Down: step(columns, shift); break;
        case Qt.Key_Home: to(items.findIndex(i => !i.disabled), shift); break;
        case Qt.Key_End: { let i = items.length - 1; while (i > 0 && items[i].disabled) i--; to(i, shift); break; }
        case Qt.Key_PageUp: flick.contentY = Math.max(0, flick.contentY - flick.height * 0.9); break;
        case Qt.Key_PageDown: flick.contentY = Math.min(Math.max(0, flick.contentHeight - flick.height), flick.contentY + flick.height * 0.9); break;
        case Qt.Key_Return: case Qt.Key_Enter: if (cells.entryOf(currentKey) && !event.isAutoRepeat) activated(currentKey); break;
        case Qt.Key_Delete: case Qt.Key_Backspace: if (selection.length) deleteRequested(selection); else event.accepted = false; break;
        case Qt.Key_Escape: if (mouse.framing) mouse.stop(true); else event.accepted = false; break;
        default:
            if (ctrl && event.key === Qt.Key_A) { if (selectionMode === "multiple") kept.take(items.filter(i => !i.disabled).map(i => String(i.id))); }
            else if (!ctrl && event.text.length === 1 && event.text > " ") {
                typed = (typing.running ? typed : "") + event.text.toLowerCase();
                typing.restart();
                const n = items.length, now = cells.entryOf(currentKey)?.i ?? -1, first = typed.length === 1 ? now + 1 : Math.max(0, now);
                for (let k = 0; k < n; k++) { const i = (first + k) % n; if (!items[i].disabled && items[i].title.toLowerCase().startsWith(typed)) { to(i, false); break; } }
            } else event.accepted = false;
        }
    }
    Rectangle { anchors.fill: parent; radius: Theme.radius.small; color: Theme.contentBg }
    Flickable {
        id: flick
        anchors.fill: parent; anchors.margins: 1
        clip: true
        acceptedButtons: Qt.NoButton
        boundsBehavior: Flickable.DragOverBounds
        contentWidth: width
        contentHeight: Math.ceil(root.items.length / root.columns) * (root.itemHeight + root.spacing) - root.spacing + root.padding * 2
        MouseArea {
            id: mouse
            property string hoverKey: ""
            cursorShape: hoverKey === "" ? Qt.ArrowCursor : root.items.find(i => String(i.id) === hoverKey)?.disabled ? Qt.ForbiddenCursor : Qt.PointingHandCursor
            property bool framing: false
            property bool late: false
            property string startKey: ""
            property point from // In the content
            property point at
            property var before: []
            property bool adds: false
            y: flick.contentY; width: flick.width; height: flick.height
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            function keyAt(x: real, y: real): string { // Gaps and margins belong to nobody: a frame starts there
                const c = Math.floor((x - root.padding) / (root.tileWidth + root.spacing)), r = Math.floor((y - root.padding) / (root.itemHeight + root.spacing));
                const lx = x - root.padding - c * (root.tileWidth + root.spacing), ly = y - root.padding - r * (root.itemHeight + root.spacing);
                const i = r * root.columns + c;
                if (c < 0 || r < 0 || c >= root.columns || lx > root.tileWidth || ly > root.itemHeight || i >= root.items.length) return "";
                const side = Math.max(0, (root.tileWidth - root.minimumItemWidth) / 2);
                return lx >= side && lx <= root.tileWidth - side ? String(root.items[i].id) : "";
            }
            function frame(): void {
                at = Qt.point(mouseX, mouseY + flick.contentY);
                const x1 = Math.min(from.x, at.x), x2 = Math.max(from.x, at.x), y1 = Math.min(from.y, at.y), y2 = Math.max(from.y, at.y);
                const n = root.columns, sx = root.tileWidth + root.spacing, sy = root.itemHeight + root.spacing, hit = [], map = {};
                const c1 = Math.max(0, Math.ceil((x1 - root.padding - root.tileWidth) / sx)), c2 = Math.min(n - 1, Math.floor((x2 - root.padding) / sx));
                const r1 = Math.max(0, Math.ceil((y1 - root.padding - root.itemHeight) / sy)), r2 = Math.floor((y2 - root.padding) / sy);
                for (let r = r1; r <= r2; r++) for (let c = c1; c <= c2; c++) { const item = root.items[r * n + c]; if (item && !item.disabled) { hit.push(String(item.id)); map[item.id] = true; } }
                // With Shift or Ctrl the frame inverts what it covers
                const had = root.toMap(before);
                const next = adds ? before.filter(k => !map[k]).concat(hit.filter(k => !had[k])) : hit;
                if (next.join() !== root.selection.join()) kept.take(next);
            }
            function stop(cancel: bool): void { if (cancel) kept.take(before); else if (root.selection.length) { root.currentKey = root.selection[root.selection.length - 1]; root.anchorKey = root.selection[0]; } framing = false; }
            onExited: hoverKey = ""
            onPressed: event => {
                preventStealing = event.source === Qt.MouseEventNotSynthesized;
                root.forceActiveFocus(Qt.MouseFocusReason);
                root.byKeyboard = false;
                const y = event.y + flick.contentY, key = keyAt(event.x, y), item = cells.entryOf(key)?.item;
                late = false; startKey = item?.disabled ? "" : key; from = Qt.point(event.x, y); before = root.selection;
                adds = (event.modifiers & (Qt.ShiftModifier | Qt.ControlModifier)) !== 0;
                if (event.button === Qt.RightButton) { if (key === "" || item.disabled) return; if (!root.selectedMap[key]) root.pick(key); const p = mapToItem(root, event.x, event.y); return root.contextRequested(key, p.x, p.y); }
                if (key === "") { if (!adds) kept.take([]); if (!adds) before = []; return; }
                if (item.disabled) return;
                if (event.modifiers & Qt.ControlModifier) root.toggle(key);
                else if (event.modifiers & Qt.ShiftModifier) root.range(root.anchorKey, key);
                else if (root.selectedMap[key]) late = true; else root.pick(key);
            }
            onPositionChanged: event => {
                if (!pressed) { hoverKey = keyAt(event.x, event.y + flick.contentY); return; }
                if (!framing && startKey === "" && preventStealing && root.selectionMode === "multiple" && (pressedButtons & Qt.LeftButton) && Math.abs(event.x - from.x) + Math.abs(event.y + flick.contentY - from.y) > 4) framing = true;
                if (framing) frame();
            }
            onReleased: { if (framing) stop(false); else if (late) root.pick(startKey); }
            onCanceled: if (framing) stop(true)
            onDoubleClicked: event => { const key = keyAt(event.x, event.y + flick.contentY); if (key !== "" && event.button === Qt.LeftButton && !cells.entryOf(key).item.disabled) root.activated(key); }
        }
        FrameAnimation {
            readonly property real edge: mouse.mouseY < 20 ? mouse.mouseY - 20 : mouse.mouseY > flick.height - 20 ? mouse.mouseY - flick.height + 20 : 0
            running: mouse.framing && edge !== 0 && flick.contentHeight > flick.height
            onTriggered: { flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, flick.contentY + edge * frameTime * 14)); mouse.frame(); }
        }
        SFlowSelection { id: flow; corner: Theme.radius.control; color: Theme.fillHover; reach: 1.7 }
        SListCells {
            id: cells
            width: flick.width
            growth: "scale"
            viewTop: flick.contentY
            viewSpan: flick.height
            delegate: Component {
                Item {
                    id: tile
                    required property var cell
                    readonly property var item: cell.entry?.item ?? ({})
                    readonly property string key: cell.entry?.key ?? ""
                    readonly property bool selected: root.selectedMap[key] === true
                    readonly property rect pictureRect: Qt.rect(picture.x, picture.y, picture.width, picture.height)
                    readonly property bool strong: selected && root.focused
                    readonly property bool hovered: mouse.hoverKey === key && key !== "" && !item.disabled
                    readonly property bool pressed: mouse.pressed && !mouse.framing && mouse.startKey === key && key !== ""
                    readonly property bool keyed: root.byKeyboard && root.focused && root.currentKey === key
                    anchors.fill: parent
                    opacity: item.disabled ? Theme.disabledOpacity : 1
                    Accessible.role: Accessible.ListItem
                    Accessible.name: item.title ?? ""
                    Accessible.selectable: true
                    Accessible.selected: selected
                    Accessible.ignored: cell.entry === null
                    Accessible.onPressAction: { root.pick(key); root.activated(key); }
                    Loader { id: own; active: root.tileDelegate !== null; anchors.fill: parent; sourceComponent: Item { id: slot; Component.onCompleted: root.tileDelegate.createObject(slot, { tile: tile }) } }
                    Rectangle {
                        id: picture
                        visible: !own.active
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 4
                        width: height; height: parent.height - name.height - 14
                        radius: Theme.radius.control
                        color: (tile.selected && !flow.flowing) || (tile.pressed && !tile.selected) ? Theme.fillHover : tile.hovered ? Theme.fill2 : "transparent"
                        SIcon { anchors.centerIn: parent; visible: !tile.item.image; name: tile.item.icon ?? "draft"; size: Math.min(48, parent.height * 0.72); filled: true; color: tile.item.tint ?? Theme.accent; opacity: tile.pressed ? 0.7 : 1; scale: tile.pressed && !Theme.reduceMotion ? 0.9 : 1; Behavior on scale { SSpring { response: 0.3; dampingFraction: 0.5; epsilon: 0.001 } } }
                        Image { anchors.fill: parent; anchors.margins: 5; visible: status === Image.Ready; source: tile.item.image ?? ""; asynchronous: true; fillMode: Image.PreserveAspectFit; sourceSize: Qt.size(256, 256) }
                        SFocusRing { shown: tile.keyed; gap: -2 }
                    }
                    Rectangle {
                        id: name
                        visible: !own.active
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: parent.height - height - 3
                        width: Math.min(parent.width, words.implicitWidth + 12); height: words.implicitHeight + 4
                        radius: Theme.radius.small - 1
                        color: tile.strong ? Theme.accent : tile.selected ? Theme.fillPressed : "transparent"
                        Behavior on color { SFade {} }
                        SText { id: words; anchors.centerIn: parent; width: Math.min(implicitWidth, tile.width - 12); text: tile.item.title ?? ""; elide: Text.ElideMiddle; style: "callout"; color: tile.strong ? Theme.accentInk : Theme.label }
                    }
                }
            }
        }
        Rectangle {
            visible: mouse.framing
            x: Math.min(mouse.from.x, mouse.at.x); y: Math.min(mouse.from.y, mouse.at.y)
            width: Math.abs(mouse.at.x - mouse.from.x); height: Math.abs(mouse.at.y - mouse.from.y)
            color: Theme.fill2
            border.width: 1; border.color: Theme.label3
        }
    }
    function toMap(keys: var): var { const m = {}; for (const k of keys) m[k] = true; return m; }
    SListScroller { flick: flick; anchors { right: parent.right; top: parent.top; bottom: parent.bottom } }
    Rectangle { anchors.fill: parent; radius: Theme.radius.small; color: "transparent"; border.width: 1; border.color: Theme.controlBorder
        SFocusRing { shown: root.focused && root.byKeyboard && !cells.entryOf(root.currentKey) } }
    SForbiddenArea {}
}
