import QtQuick

/**
 * .toolbar of macOS 26. Children are SToolbarItem and SToolbarSpacer. Neighbours share one glass; a spacer, a text button and a prominent
 * button stand alone. Items that do not fit go to the overflow menu, the least important first. `customizing` opens the palette.
 */
Item {
    id: root
    default property list<SToolbarItem> items
    property string title // .navigationTitle
    property string subtitle
    property string proxyIcon // .navigationDocument
    property var titleMenu: null // .toolbarTitleMenu
    property bool renamable: false // .navigationTitle($title) with a RenameButton
    property string titleDisplayMode: "automatic" // automatic (two lines), inline (subtitle in the same line), large, hidden (.toolbar(removing: .title))
    property string titleAlignment: "leading" // leading, center
    property string toolbarLabelStyle: "iconOnly" // iconOnly, titleOnly, titleAndIcon
    property bool backgroundVisible: false // .toolbarBackground: an opaque plate instead of glass over the content
    property color backgroundColor: Theme.windowBg
    property bool customizable: false // .toolbar(id:)
    property bool customizing: false
    property bool minimized: false // .toolbarMinimizationBehavior: only the title is left
    property bool active: true
    property real leadingInset: 12 // The window buttons
    property Item backdrop: null
    property Item paletteParent: parent
    property var order: [] // Ids in the order of the person. [] is the default. Keep it to restore the toolbar
    signal renamed(string title)

    readonly property bool tall: toolbarLabelStyle === "titleAndIcon"
    readonly property real cellHeight: 36
    readonly property real rowHeight: Math.max(52, Math.round((Theme.textSize("body") + Theme.textSize("subheadline")) * 1.28 + 8))
    readonly property real gap: 8
    implicitHeight: rowHeight + (tall ? Math.round(Theme.textSize("caption") * 1.3) : 0)
    height: implicitHeight
    Accessible.role: Accessible.ToolBar
    Accessible.name: title

    // Spare spacers for customization. Made at once: a new delegate would restart all of them
    readonly property var spares: {
        const list = [];
        for (let i = 0; i < 3; i++) { list.push(spare.createObject(root, { itemId: "fixed#" + i, sizing: "fixed" })); list.push(spare.createObject(root, { itemId: "flexible#" + i, sizing: "flexible" })); }
        return list;
    }
    Component { id: spare; SToolbarSpacer {} }
    property var pool: []
    Component.onCompleted: { pool = [...items].concat(spares); ready.start(); }
    Timer { id: ready; property bool done: false; interval: 60; onTriggered: done = true } // The first layout does not fly

    function idOf(item: SToolbarItem): string { return item.spacer !== "" && !item.itemId.includes("#") ? "space@" + [...items].indexOf(item) : item.itemId; }
    readonly property var defaultOrder: [...items].filter(i => i.shownByDefault).map(idOf)
    readonly property var current: dragged.plan ?? (order.length ? order : defaultOrder)
    readonly property var shown: { const byId = {}; for (const i of pool) byId[idOf(i)] = i; return current.map(id => byId[id]).filter(i => i && (!i.hidden || customizing)); }

    // Sections: navigation | title | … principal … | everything else | confirmation
    readonly property var plan: arrange()
    readonly property var overflow: plan.overflow
    function rank(i: SToolbarItem): int { return i.placement === "search" ? 1 : i.placement === "cancellationAction" ? 2 : i.placement === "destructiveAction" ? 3 : i.placement === "confirmationAction" ? 4 : 0; }
    function arrange(): var {
        const wide = i => cells.itemAt(pool.indexOf(i))?.implicitWidth ?? 0, out = { x: {}, groups: [], overflow: [], titleX: 0, titleWidth: 0 };
        cells.count; revision.n;
        const lead = shown.filter(i => i.placement === "navigation"), middle = shown.filter(i => i.placement === "principal");
        const rest = shown.map((i, n) => ({ i, n })).filter(e => e.i.placement !== "navigation" && e.i.placement !== "principal").sort((a, b) => rank(a.i) - rank(b.i) || a.n - b.n).map(e => e.i);
        const alone = i => i.prominent || i.icon === "" || !i.sharedBackground || i.placement === "search" || toolbarLabelStyle === "titleOnly" || (i.custom !== null);
        // Runs of items that share a glass
        const runs = list => {
            const r = [];
            let open = null;
            for (const i of list) {
                if (i.spacer !== "") { open = null; r.push({ spacer: i, w: customizing ? (i.spacer === "flexible" ? 44 : 28) : i.spacer === "flexible" ? 0 : 10, items: [i] }); continue; }
                if (!open || alone(i) || open.alone || open.group !== i.group || open.section !== rank(i)) { open = { items: [], w: 0, group: i.group, alone: alone(i), section: rank(i) }; r.push(open); }
                open.items.push(i); open.w += wide(i);
            }
            return r;
        };
        const total = r => r.reduce((sum, e, n) => sum + e.w + (n ? gap : 0), 0);
        const put = (r, x) => {
            for (const e of r) {
                if (!e.spacer) out.groups.push({ x, w: e.w, item: e.items[0], shared: e.items[0].sharedBackground });
                let at = x;
                for (const i of e.items) { out.x[idOf(i)] = at; at += e.spacer ? e.w : wide(i); }
                x += e.w + gap;
            }
            return x;
        };
        let x = put(runs(lead), leadingInset);
        out.titleX = x + (lead.length ? 4 : 0);
        const end = width - 8, titled = titleDisplayMode !== "hidden" && title !== "";
        const least = titled && titleAlignment === "leading" ? Math.min(titleBox.wanted, 90) : 0;
        let trailing = rest, center = middle;
        const need = () => total(runs(trailing)) + (center.length ? total(runs(center)) + gap : 0) + (out.overflow.length ? cellHeight + 2 + gap : 0);
        const order = { low: 0, automatic: 1, high: 2 };
        while (need() > end - out.titleX - least - gap) {
            const list = trailing.concat(center).filter(i => i.spacer === "" && rank(i) === 0);
            if (!list.length) break;
            // From the least important, and among equal ones from the right
            const worst = list.reduce((a, b) => (order[b.visibilityPriority] - (b.placement === "secondaryAction" ? 0.5 : 0)) <= (order[a.visibilityPriority] - (a.placement === "secondaryAction" ? 0.5 : 0)) ? b : a);
            out.overflow.push(worst);
            trailing = trailing.filter(i => i !== worst); center = center.filter(i => i !== worst);
            while (trailing.length && trailing[0].spacer === "fixed" && !customizing) trailing = trailing.slice(1);
        }
        out.overflow = shown.filter(i => out.overflow.includes(i));
        const tail = runs(trailing), more = out.overflow.length ? cellHeight + 2 + gap : 0;
        const fixed = total(tail) + more, middleWidth = center.length ? total(runs(center)) : 0;
        const flexible = tail.filter(e => e.spacer?.spacer === "flexible");
        const free = end - out.titleX - (titled && titleAlignment === "leading" ? Math.min(titleBox.wanted, 220) + gap * 2 : 0) - fixed - (middleWidth ? middleWidth + gap * 2 : 0);
        if (flexible.length && free > 0) for (const e of flexible) e.w += free / flexible.length;
        const start = end - total(tail) - more;
        out.moreX = out.titleX;
        put(tail, start);
        out.moreX = end - cellHeight - 2;
        let limit = start - gap;
        if (center.length) {
            const low = out.titleX + (titled ? Math.min(titleBox.wanted, 220) + gap : 0);
            const at = Math.max(low, Math.min((width - middleWidth) / 2, limit - middleWidth));
            put(runs(center), at);
            limit = at - gap;
        }
        out.titleWidth = Math.max(0, limit - out.titleX);
        return out;
    }
    QtObject { id: revision; property int n: 0 } // Delegates tell that their size is new

    Rectangle { anchors.fill: parent; visible: root.backgroundVisible; color: root.backgroundColor; Rectangle { width: parent.width; height: 1; anchors.bottom: parent.bottom; color: Theme.separator } }
    TapHandler { acceptedButtons: Qt.RightButton; enabled: !root.customizing; onTapped: e => options.openAt(root, e.position.x, e.position.y) }
    SMenu {
        id: options
        label: Theme.tr("Панель інструментів")
        readonly property var styles: [["titleAndIcon", Theme.tr("Іконка й текст")], ["iconOnly", Theme.tr("Лише іконка")], ["titleOnly", Theme.tr("Лише текст")]]
        items: styles.map(s => ({ text: s[1], checked: root.toolbarLabelStyle === s[0], action: () => root.toolbarLabelStyle = s[0] }))
            .concat(root.customizable ? ["-", { text: Theme.tr("Налаштувати панель…"), action: () => root.customizing = true }] : [])
    }

    // Title
    Item {
        id: titleBox
        readonly property real wanted: Math.max(heading.implicitWidth, second.visible ? second.implicitWidth : 0) + (proxy.visible ? 21 : 0) + (root.titleMenu ? 18 : 0) + 6
        readonly property bool inlined: root.titleDisplayMode === "inline"
        visible: root.titleDisplayMode !== "hidden" && root.title !== ""
        x: root.titleAlignment === "center" ? Math.max(root.plan.titleX, Math.min((root.width - width) / 2, root.plan.titleX + root.plan.titleWidth - width)) : root.plan.titleX
        width: Math.min(wanted + (inlined && second.text !== "" ? second.implicitWidth + 8 : 0), root.plan.titleWidth)
        height: root.rowHeight
        opacity: width < 24 ? 0 : root.active ? 1 : 0.55
        clip: true
        Behavior on x { enabled: ready.done && !Theme.reduceMotion; SSpring { response: 0.38 } }
        SIcon { id: proxy; visible: root.proxyIcon !== ""; name: root.proxyIcon; size: 17; filled: true; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
        Grid {
            x: proxy.visible ? 21 : 0
            anchors.verticalCenter: parent.verticalCenter
            columns: titleBox.inlined ? 2 : 1
            columnSpacing: 8
            verticalItemAlignment: Grid.AlignVCenter
            SText {
                id: heading
                visible: !rename.visible
                text: root.title
                style: root.titleDisplayMode === "large" ? "title" : root.subtitle !== "" && !titleBox.inlined ? "body" : "title3"
                emphasized: true
                elide: Text.ElideRight
                width: Math.min(implicitWidth, titleBox.width - (proxy.visible ? 21 : 0) - (root.titleMenu ? 18 : 0))
                Accessible.role: Accessible.Heading
            }
            TextInput {
                id: rename
                visible: false
                width: Math.max(60, contentWidth + 6)
                font: heading.font; color: Theme.label; selectionColor: Theme.textSelection; selectedTextColor: Theme.label
                selectByMouse: true
                Accessible.name: Theme.tr("Назва документа")
                function start(): void { text = root.title; visible = true; forceActiveFocus(); selectAll(); }
                function end(keep: bool): void { if (!visible) return; visible = false; if (keep && text.trim() !== "" && text !== root.title) root.renamed(text.trim()); }
                onAccepted: end(true)
                onActiveFocusChanged: if (!activeFocus) end(true)
                Keys.onEscapePressed: end(false)
                Rectangle { anchors.fill: parent; anchors.margins: -3; z: -1; radius: 5; color: Theme.controlBg; SFocusRing { shown: true; gap: -2 } }
            }
            SText { id: second; visible: text !== ""; text: root.subtitle; style: "subheadline"; level: "secondary"; elide: Text.ElideRight; width: Math.min(implicitWidth, Math.max(0, titleBox.width - parent.x - (titleBox.inlined ? heading.width + 8 : 0))) }
        }
        SControl {
            id: chevron
            visible: root.titleMenu !== null && !rename.visible
            x: Math.min(parent.width - width, (proxy.visible ? 21 : 0) + heading.width + 1); width: 18; height: 22
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: second.visible && !titleBox.inlined ? -7 : 0
            label: Theme.tr("Меню документа")
            onPressed: titleMenu_.press(chevron)
            plate: chevronBed
            Rectangle { id: chevronBed; anchors.fill: parent; radius: 6; color: chevron.down ? Theme.fill : "transparent" }
            SIcon { anchors.centerIn: parent; name: "keyboard_arrow_down"; size: 15; weight: 600; color: chevron.hovered ? Theme.label : Theme.label2 }
            SFocusRing { shown: chevron.focusVisible; targetRadius: 6 }
        }
        SMenu { id: titleMenu_; items: root.titleMenu ?? []; label: root.title }
        TapHandler { enabled: root.renamable; onTapped: root.startRename() }
    }
    function startRename(): void { rename.start(); }

    function bedOf(id: string): Item { // The glass below a button: a pulled button takes its outline along
        const x = plan.x[id], i = x === undefined ? -1 : plan.groups.findIndex(g => g.shared && x > g.x - 1 && x < g.x + g.w);
        return i < 0 || beds.made <= i ? null : beds.itemAt(i)?.bed ?? null;
    }
    // Glass under the runs
    Item {
        id: bar
        anchors.fill: parent
        opacity: root.minimized ? 0 : 1
        visible: opacity > 0
        transform: Translate { y: root.minimized && !Theme.reduceMotion ? -14 : 0; Behavior on y { SSpring { response: 0.35 } } }
        Behavior on opacity { NumberAnimation { duration: Theme.duration(180) } }
        Repeater {
            id: beds
            property int made: 0
            onItemAdded: made++
            model: root.pool.length
            Item {
                id: glass
                readonly property alias bed: bed
                required property int index
                readonly property var group: root.plan.groups[index] ?? null
                readonly property bool there: group !== null && group.shared
                property real shown: there ? 1 : 0 // A run of buttons grows out of its middle and shrinks back
                Behavior on shown { enabled: ready.done && !stretch.running; SSpring { response: 0.34; dampingFraction: glass.there ? 0.7 : 1; epsilon: 0.004 } }
                visible: shown > 0.01
                opacity: Math.min(1, shown)
                scale: Theme.reduceMotion ? 1 : 0.6 + 0.4 * shown
                x: group?.x ?? x; y: (root.rowHeight - height) / 2
                width: group?.w ?? width; height: root.cellHeight
                Behavior on x { enabled: ready.done && glass.visible && !Theme.reduceMotion && !stretch.running; SSpring { response: 0.38; dampingFraction: 0.85 } }
                Behavior on width { enabled: ready.done && glass.visible && !Theme.reduceMotion && !stretch.running; SSpring { response: 0.38; dampingFraction: 0.85 } }
                SGlass {
                    id: bed
                    anchors.fill: parent
                    radius: height / 2
                    backdrop: root.backgroundVisible ? null : root.backdrop
                    blurRadius: 14
                    tint: glass.group?.item.prominent && glass.group.item.enabled ? glass.group.item.tint : "transparent"
                    opacity: root.active ? 1 : 0.7
                }
            }
        }
        Repeater {
            id: cells
            model: root.pool
            onItemAdded: revision.n++
            Item {
                id: cell
                required property var modelData
                readonly property string itemId: root.idOf(modelData)
                readonly property bool placed: root.plan.x[itemId] !== undefined
                readonly property bool movable: modelData.customizationBehavior !== "disabled"
                implicitWidth: modelData.spacer !== "" ? 28 : view.item?.implicitWidth ?? 0
                width: modelData.spacer !== "" ? 28 : implicitWidth
                height: root.height - y
                x: root.plan.x[itemId] ?? x
                y: (root.rowHeight - root.cellHeight) / 2
                readonly property bool there: placed && (modelData.spacer === "" || root.customizing)
                property real shown: there ? 1 : 0
                Behavior on shown { enabled: ready.done && !stretch.running; SSpring { response: 0.34; dampingFraction: cell.there ? 0.66 : 1; epsilon: 0.004 } }
                scale: Theme.reduceMotion ? 1 : 0.6 + 0.4 * shown
                visible: shown > 0.01 || dragged.item === modelData // A hidden item would lose the pointer
                opacity: Math.min(1, shown > 0.01 ? shown : 1) * (!root.active ? 0.5 : dragged.item === modelData ? (placed ? 0.25 : 0) : 1)
                Behavior on x { enabled: ready.done && cell.visible && !Theme.reduceMotion && !stretch.running; SSpring { response: 0.38; dampingFraction: 0.85 } }
                Loader {
                    id: view
                    enabled: !root.customizing
                    sourceComponent: cell.modelData.spacer !== "" ? null : cell.modelData.custom ?? (cell.modelData.placement === "search" ? search : button)
                    Binding { target: view.item; when: cell.modelData.custom !== null && view.item !== null; property: "y"; value: (root.cellHeight - (view.item?.height ?? 0)) / 2 }
                    Component { id: button; SToolbarButton { hull: root.bedOf(cell.itemId); item: cell.modelData; labelStyle: root.toolbarLabelStyle; size: root.cellHeight } }
                    Component { id: search; SToolbarSearch { hull: root.bedOf(cell.itemId); item: cell.modelData; minimized: cell.modelData.searchMinimized || root.width < 460; fieldWidth: Math.max(110, Math.min(190, root.width * 0.28)); implicitHeight: root.cellHeight } }
                }
                Rectangle { // A spacer shows itself only while customizing
                    visible: cell.modelData.spacer !== "" && root.customizing
                    width: 28; height: root.cellHeight; radius: 8
                    color: "transparent"; border.width: 1; border.color: Theme.controlBorder
                    SIcon { anchors.centerIn: parent; name: cell.modelData.spacer === "flexible" ? "arrow_range" : "space_bar"; size: 14; color: Theme.label2 }
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: root.customizing && cell.movable
                    visible: root.customizing
                    preventStealing: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: e => root.dragStart(cell.modelData, mapToItem(root, e.x, e.y), false)
                    onPositionChanged: e => { if (pressed) root.dragMove(mapToItem(root, e.x, e.y)); }
                    onReleased: root.dragEnd()
                    onCanceled: root.dragCancel()
                }
                Keys.onRightPressed: root.walk(cell.modelData, 1)
                Keys.onLeftPressed: root.walk(cell.modelData, -1)
                function take(): void { (view.item as SControl)?.forceActiveFocus(Qt.TabFocusReason); if (view.item && !view.item.activeFocus) view.item.forceActiveFocus(Qt.TabFocusReason); }
            }
        }
        Item { // Overflow
            x: root.plan.moreX ?? 0; y: (root.rowHeight - height) / 2
            width: root.cellHeight; height: root.cellHeight
            visible: root.overflow.length > 0
            SGlass { id: moreHull; anchors.fill: parent; radius: height / 2; backdrop: root.backgroundVisible ? null : root.backdrop; blurRadius: 14 }
            SControl {
                id: more
                hull: moreHull
                anchors.fill: parent
                label: Theme.tr("Ще кнопки")
                onPressed: moreMenu.press(more)
                plate: moreBed
                Rectangle { id: moreBed; anchors.fill: parent; anchors.margins: 3; radius: height / 2; color: more.down || moreMenu.isOpen ? Theme.fillPressed : more.hovered ? Theme.fill : "transparent"; SFocusRing { shown: more.focusVisible; gap: -2 } }
                SIcon { anchors.centerIn: parent; name: "keyboard_double_arrow_right"; size: 18 }
            }
            SMenu {
                id: moreMenu
                label: Theme.tr("Ще кнопки")
                items: root.overflow.map(i => ({ text: i.text, icon: i.icon, enabled: i.enabled, badge: i.badge || undefined, checked: i.toggled ? true : undefined, items: i.menu ?? undefined, action: () => i.triggered() }))
            }
        }
    }
    // While the window is being resized the items stand at their places, they do not trail behind the edge
    Timer { id: stretch; interval: 120 }
    onWidthChanged: stretch.restart()
    onImplicitHeightChanged: revision.n++

    function walk(from: SToolbarItem, step: int): void { // Arrows go along the bar
        const list = pool.filter(i => i.spacer === "" && i.enabled && plan.x[idOf(i)] !== undefined).sort((a, b) => plan.x[idOf(a)] - plan.x[idOf(b)]);
        const next = list[list.indexOf(from) + step];
        if (next) cells.itemAt(pool.indexOf(next)).take();
    }

    // Customization
    QtObject {
        id: dragged
        property var item: null
        property var before: []
        property var plan: null
        property point at
        property bool fromPalette: false
    }
    function spareSpacer(kind: string): SToolbarItem { return spares.find(i => i.spacer === kind && !current.includes(i.itemId)) ?? null; }
    readonly property alias draggedItem: dragged.item
    function dragStart(item: SToolbarItem, p: point, fromPalette: bool): void { dragged.before = current; dragged.fromPalette = fromPalette; dragged.at = p; dragged.item = item; dragged.plan = current; }
    function dragMove(p: point): void {
        if (!dragged.item) return;
        dragged.at = p;
        const id = idOf(dragged.item), inside = p.y > -20 && p.y < height + 20 && p.x > 0 && p.x < width;
        const rest = current.filter(i => i !== id);
        if (!inside) { dragged.plan = dragged.item.customizationBehavior === "reorderable" ? dragged.before : rest; return; }
        // Before the first item whose middle is to the right of the pointer
        const center = i => (plan.x[i] ?? 1e6) + (cells.itemAt(pool.findIndex(c => idOf(c) === i))?.width ?? 0) / 2;
        const seen = rest.filter(i => plan.x[i] !== undefined).sort((a, b) => plan.x[a] - plan.x[b]);
        const next = seen.find(i => center(i) > p.x), at = next === undefined ? rest.length : rest.indexOf(next);
        const list = rest.slice(0, at).concat(id, rest.slice(at));
        if (list.join() !== current.join()) dragged.plan = list;
    }
    function dragEnd(): void { if (!dragged.item) return; const list = dragged.plan; dragged.item = null; if (list.join() !== dragged.before.join()) order = list; dragged.plan = null; }
    function dragCancel(): void { dragged.item = null; dragged.plan = null; }
    function reset(): void { order = []; }

    Loader {
        id: palette
        property real shown: root.customizing ? 1 : 0
        parent: root.paletteParent
        active: shown > 0.001
        x: 10; width: (parent?.width ?? 0) - 20
        y: root.height + 4 - (1 - shown) * 24
        z: 30
        opacity: Math.min(1, shown * 1.4)
        Behavior on shown { SSpring { response: 0.36; dampingFraction: 0.86; epsilon: 0.001 } }
        sourceComponent: SToolbarPalette { toolbar: root }
    }
    Item { // What the pointer carries
        parent: root.paletteParent
        z: 40
        visible: dragged.item !== null
        readonly property point p: { dragged.at; return root.mapToItem(parent, dragged.at.x, dragged.at.y); }
        x: p.x - width / 2; y: p.y - height / 2
        width: Math.max(38, ghost.implicitWidth + 20); height: 36
        Rectangle { anchors.fill: parent; radius: height / 2; color: Theme.raisedBg; border.width: 1; border.color: Theme.controlBorder; opacity: 0.95 }
        SIcon { anchors.centerIn: parent; visible: !ghost.visible; name: dragged.item?.spacer === "flexible" ? "arrow_range" : dragged.item?.spacer === "fixed" ? "space_bar" : dragged.item?.icon ?? ""; size: 19 }
        SText { id: ghost; anchors.centerIn: parent; visible: (dragged.item?.icon ?? "") === "" && (dragged.item?.spacer ?? "") === ""; text: visible ? dragged.item?.text ?? "" : "" }
    }
}
