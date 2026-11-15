import QtQuick

/**
 * List of a sidebar: .listStyle(.sidebar). `sections`: [{ title, items: [{ value, text, icon, badge, tint, enabled, items: [ … ] }], actions: [{ icon, text, action, intent }] }].
 * Sections and groups fold. Up and Down select, Left and Right fold, letters jump.
 */
FocusScope {
    id: root
    SKeep { id: kept; of: root; name: "selection"; root.selection: kept.next }
    property var sections: []
    property var selection: undefined
    property string sidebarRowSize: "medium" // small, medium, large: the setting of the system
    property bool searchable: false
    property alias searchText: query.searchText
    property string searchPrompt: Theme.tr("Шукати")
    property Component header: null // .tabViewSidebarHeader
    property Component footer: null
    property Component bottomBar: null // Stays at the bottom, the list goes under it
    property var contextMenu: null // (item) => items of SMenu
    property real topInset: 0
    property color edgeColor: Theme.groupedBg
    property var folded: ({})
    signal chosen(var value) // By a person
    readonly property var spec: ({ small: [24, 14, "subheadline"], medium: [30, 17, "body"], large: [38, 21, "title3"] })[sidebarRowSize] ?? [30, 17, "body"]
    readonly property real rowHeight: Math.max(spec[0], Math.round(Theme.textSize(spec[2]) * 1.5 + 6))
    readonly property string wanted: searchText.trim().toLowerCase()
    implicitWidth: 210
    implicitHeight: 300
    activeFocusOnTab: true
    Accessible.role: Accessible.Tree
    Accessible.name: Theme.tr("Бокова панель")

    function has(item: var): bool { return wanted === "" || item.text.toLowerCase().includes(wanted) || (item.items ?? []).some(has); }
    function isFolded(key: string): bool { return wanted === "" && folded[key] === true; }
    function fold(key: string, value: bool): void { folded = Object.assign({}, folded, { [key]: value }); }
    function keyOf(item: var): string { return "item:" + (item.value ?? item.text); }
    /** The rows that are seen, from the top */
    readonly property var rows: {
        const list = [];
        const add = (items, above) => { for (const i of items) if (has(i)) { list.push({ item: i, above }); if (i.items && !isFolded(keyOf(i))) add(i.items, i); } };
        sections.forEach((s, n) => { if (!s.title || !isFolded("section:" + n)) add(s.items, null); });
        return list;
    }
    function lines(items: var): var { return items.reduce((list, i) => list.concat({ item: i, above: null }, (i.items ?? []).map(c => ({ item: c, above: i }))), []); }
    function choose(item: var): void { if (item.enabled === false) return; kept.take(item.value, () => chosen(item.value)); }
    function step(by: int): void {
        const list = rows.filter(r => r.item.enabled !== false && r.item.value !== undefined), at = list.findIndex(r => r.item.value === selection);
        const next = list[at < 0 ? (by > 0 ? 0 : list.length - 1) : Math.max(0, Math.min(list.length - 1, at + by))];
        if (next) { choose(next.item); reveal(); }
    }
    property var delegates: ({})
    function reveal(): void { const row = delegates[selection]; if (row) list.scrollTo(row, undefined, false); }
    Keys.onPressed: e => {
        const now = rows.find(r => r.item.value === selection);
        e.accepted = true;
        ring.yes = true;
        if (e.key === Qt.Key_Down) step(1);
        else if (e.key === Qt.Key_Up) step(-1);
        else if (e.key === Qt.Key_Home) step(-10000);
        else if (e.key === Qt.Key_End) step(10000);
        else if (e.key === Qt.Key_Left && now?.item.items && !isFolded(keyOf(now.item))) fold(keyOf(now.item), true);
        else if (e.key === Qt.Key_Left && now?.above) choose(now.above);
        else if (e.key === Qt.Key_Right && now?.item.items) fold(keyOf(now.item), false);
        else if (e.key === Qt.Key_F && e.modifiers & Qt.ControlModifier && searchable) field.start();
        else if (e.text > " " && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier))) {
            typed.text += e.text.toLowerCase(); typed.restart();
            const hit = rows.find(r => r.item.enabled !== false && r.item.text.toLowerCase().startsWith(typed.text));
            if (hit) { choose(hit.item); reveal(); }
        } else e.accepted = false;
    }
    Timer { id: typed; property string text: ""; interval: 900; onTriggered: text = "" }
    SToolbarItem { id: query; placement: "search"; searchPrompt: root.searchPrompt }

    // The plate flows from the old item to the new one
    property var had
    onSelectionChanged: {
        const from = delegates[had], to = delegates[selection];
        had = selection;
        if (!ready.yes || !from?.shown || !to?.shown || from === to) return flow.stop();
        flow.go(rectOf(from), () => { const row = root.delegates[root.selection]; return row?.shown ? root.rectOf(row) : null; });
    }
    function rectOf(row: Item): rect { const p = row.mapToItem(flow.parent, 8, 0); return Qt.rect(p.x, p.y, row.width - 16, rowHeight); }
    component Line: Item { // An item or, one level deeper, a part of a group
        id: row
        required property var modelData
        readonly property var item: modelData.item
        readonly property int level: modelData.above ? 1 : 0
        readonly property bool current: root.selection !== undefined && item.value === root.selection
        readonly property bool parentRow: item.items !== undefined
        readonly property bool open: parentRow && !root.isFolded(root.keyOf(item))
        width: parent?.width ?? 0
        readonly property bool shown: root.has(item) && !(modelData.above && root.isFolded(root.keyOf(modelData.above)))
        height: shown ? root.rowHeight : 0
        implicitHeight: shown ? root.rowHeight : 0
        opacity: shown ? 1 : 0
        visible: height > 0.5
        clip: height < root.rowHeight - 0.5
        Behavior on height { enabled: ready.yes && root.wanted === "" && !Theme.reduceMotion; SSpring { response: 0.32 } }
        Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } }
        Component.onCompleted: if (item.value !== undefined) root.delegates[item.value] = row
        SControl {
            id: control
            width: parent.width; height: root.rowHeight
            focusable: false
            enabled: row.item.enabled !== false
            label: row.item.text
            role: Accessible.TreeItem
            Accessible.selected: row.current
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: { root.forceActiveFocus(Qt.MouseFocusReason); ring.yes = false; if (row.item.value !== undefined) root.choose(row.item); else if (row.parentRow) root.fold(root.keyOf(row.item), row.open); }
            onRightClicked: (x, y) => { if (root.contextMenu) { menu.items = root.contextMenu(row.item); menu.openAt(control, x, y); } }
            // Neutral plate, colored text: the plate of a floating sidebar is not a solid accent
            plate: bed
            Rectangle {
                id: bed
                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                radius: Theme.radius.control
                color: row.current && !flow.flowing ? (Theme.windowActive ? Theme.fillHover : Theme.fill2) : control.down && !row.current ? Theme.fill : "transparent"
                border.width: menu.isOpen || (Theme.increaseContrast && row.current) ? 2 : 0
                border.color: menu.isOpen ? Theme.accent : Theme.controlBorder
                SFocusRing { shown: root.activeFocus && row.current && ring.yes; gap: -2 }
            }
            SControl {
                id: arrow
                visible: row.parentRow
                x: 10 + row.level * 14; width: 16; height: parent.height
                focusable: false
                label: row.open ? Theme.tr("Згорнути") : Theme.tr("Розгорнути")
                onClicked: root.fold(root.keyOf(row.item), row.open)
                plate: arrowBed
                Rectangle { id: arrowBed; anchors.centerIn: parent; width: 18; height: 18; radius: Theme.radius.small; color: arrow.down ? Theme.fill : "transparent" }
                SIcon { anchors.centerIn: parent; name: "chevron_right"; size: 14; weight: 600; color: Theme.label2; rotation: row.open ? 90 : 0; Behavior on rotation { enabled: !Theme.reduceMotion; SSpring { response: 0.28 } } }
            }
            SIcon {
                id: icon
                visible: (row.item.icon ?? "") !== ""
                x: 16 + row.level * 14 + (row.parentRow || row.level > 0 ? 10 : 0)
                anchors.verticalCenter: parent.verticalCenter
                name: row.item.icon ?? ""; size: Math.round(root.spec[1] * Math.max(1, Theme.textScale * 0.9)); filled: row.current
                color: row.item.tint ? Theme.system(row.item.tint) : Theme.windowActive ? Theme.accent : Theme.label2
            }
            SText {
                x: icon.visible ? icon.x + icon.width + 7 : icon.x
                width: badge.x - x - 4
                anchors.verticalCenter: parent.verticalCenter
                text: row.item.text; style: root.spec[2]
                elide: Text.ElideRight
                color: row.current && Theme.windowActive ? Theme.accent : Theme.label
                font.weight: row.current ? 600 : 400
            }
            SText { // .badge: a quiet number, not a red pill
                id: badge
                readonly property string value: String(row.item.badge ?? "")
                anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                text: value; style: "subheadline"; level: "secondary"
                font.features: ({ tnum: 1 })
            }
        }
    }
    QtObject { id: ready; property bool yes: false }
    QtObject { id: ring; property bool yes: false }
    onActiveFocusChanged: ring.yes = activeFocus
    Component.onCompleted: { had = selection; Qt.callLater(() => ready.yes = true); }
    SMenu { id: menu }

    SScrollView {
        id: list
        anchors.fill: parent
        activeFocusOnTab: false
        safeAreaTop: root.topInset
        edgeColor: root.edgeColor
        topBar: root.searchable || root.header ? above : null
        bottomBar: root.bottomBar
        contentMargins: ({ top: 4, bottom: 8 })
        Column {
            id: page
            width: parent.width
            Repeater {
                model: root.sections
                Column {
                    id: section
                    required property var modelData
                    required property int index
                    readonly property string key: "section:" + index
                    readonly property bool open: !modelData.title || !root.isFolded(key)
                    property bool settled: true // Only folding of the section itself moves, a group inside already moves by itself
                    onOpenChanged: { settled = false; unfolded.restart(); }
                    Timer { id: unfolded; interval: 700 * Theme.slow; onTriggered: section.settled = true }
                    readonly property bool some: modelData.items.some(root.has)
                    width: parent?.width ?? 0
                    visible: some || root.wanted === ""
                    Item {
                        width: parent.width
                        visible: (section.modelData.title ?? "") !== ""
                        height: visible ? caption.implicitHeight + (section.index ? 20 : 10) : 0
                        HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: root.fold(section.key, section.open) }
                        SText { id: caption; x: 16; anchors.bottom: parent.bottom; anchors.bottomMargin: 4; text: section.modelData.title ?? ""; style: "subheadline"; emphasized: true; level: "secondary"; Accessible.role: Accessible.Heading }
                        Row {
                            anchors { right: parent.right; rightMargin: 12; verticalCenter: caption.verticalCenter }
                            opacity: over.hovered || !section.open ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.duration(120) } }
                            Repeater { // .sectionActions
                                model: section.modelData.actions ?? []
                                SControl { id: act; required property var modelData; width: 20; height: 18; focusable: false; label: modelData.text; intent: Theme.intentOfItem(modelData); onClicked: modelData.action(); plate: actBed
                                    Rectangle { id: actBed; anchors.fill: parent; radius: Theme.radius.small; color: act.down ? act.pressFill(Theme.fill) : "transparent" }
                                    SIcon { anchors.centerIn: parent; name: act.modelData.icon; size: 15; color: act.hovered ? Theme.label : Theme.label2 } }
                            }
                            SControl {
                                id: folder
                                width: 20; height: 18; focusable: false
                                label: section.open ? Theme.tr("Згорнути розділ") : Theme.tr("Розгорнути розділ")
                                onClicked: root.fold(section.key, section.open)
                                plate: folderBed
                                Rectangle { id: folderBed; anchors.fill: parent; radius: Theme.radius.small; color: folder.down ? Theme.fill : "transparent" }
                                SIcon { anchors.centerIn: parent; name: "chevron_right"; size: 15; weight: 600; color: folder.hovered ? Theme.label : Theme.label2; rotation: section.open ? 90 : 0; Behavior on rotation { enabled: !Theme.reduceMotion; SSpring { response: 0.28 } } }
                            }
                        }
                    }
                    Item {
                        width: parent.width
                        height: section.open ? body.height : 0
                        clip: height < body.height
                        Behavior on height { enabled: ready.yes && !Theme.reduceMotion && !section.settled; SSpring { response: 0.32 } }
                        Column { id: body; width: parent.width; y: Math.min(0, (parent.height - height) * 0.35); opacity: section.open ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } } Repeater { model: root.lines(section.modelData.items); Line {} } }
                    }
                }
            }
            SText { visible: root.wanted !== "" && root.rows.length === 0; x: 16; width: parent.width - 32; topPadding: 12; text: Theme.tr("Нічого не знайдено"); level: "secondary"; horizontalAlignment: Text.AlignHCenter }
            Loader { width: parent.width; sourceComponent: root.footer }
        }
    }
    SFlowSelection { id: flow; parent: page.parent; z: -1; corner: Theme.radius.control; color: Theme.windowActive ? Theme.fillHover : Theme.fill2 }
    Component {
        id: above
        Column {
            Loader { width: parent.width; sourceComponent: root.header; visible: item !== null }
            Item {
                visible: root.searchable
                width: parent.width; height: visible ? 38 : 0
                Rectangle { anchors.fill: field_; radius: height / 2; color: Theme.fill }
                SToolbarSearch { id: field_; x: 10; width: parent.width - 20; height: 30; item: query; fieldWidth: width; Component.onCompleted: field.target = field_ }
            }
        }
    }
    QtObject { id: field; property var target: null; function start(): void { target?.start(); } }
}
