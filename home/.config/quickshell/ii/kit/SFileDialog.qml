import QtQuick

/**
 * fileImporter, fileExporter, fileMover over a tree of plain objects, nothing real is touched:
 * { name, kind: "folder" | "image" | "text" | "pdf" | "package", size, date, children: [], hidden, locked }.
 * mode: importer, exporter, mover. The answer comes as `completed(paths)`.
 */
SSheet {
    id: root
    property string mode: "importer"
    property var tree: ({ name: "/", kind: "folder", children: [] })
    property var favorites: [] // Paths: "/Документи"
    property var allowedContentTypes: [] // Kinds. Others are shown but cannot be chosen
    property var isURLEnabled: null // .fileDialogURLEnabled(_:): entry => bool
    property bool allowsMultipleSelection: false
    property bool includesHiddenFiles: false // .fileDialogBrowserOptions
    property bool displaysFileExtensions: true
    property bool enumeratesPackages: false
    property string defaultDirectory: "/"
    property string confirmationLabel: mode === "exporter" ? Theme.tr("Зберегти") : mode === "mover" ? Theme.tr("Перемістити") : Theme.tr("Відкрити")
    property string message: ""
    property string filenameLabel: Theme.tr("Назва:")
    property string defaultFilename: Theme.tr("Без назви")
    property string directory: defaultDirectory
    property var selection: [] // Names
    property int cursor: -1
    property string sortKey: "name"
    property bool ascending: true
    property var past: []
    property var future: []
    property string query: ""
    property string typed: ""
    signal completed(var paths)
    signal cancelled

    readonly property var icons: ({ folder: "folder", image: "image", text: "description", pdf: "picture_as_pdf", "package": "deployed_code" })
    readonly property var entries: {
        const find = query.toLocaleLowerCase(), out = [];
        for (const e of entryAt(directory)?.children ?? [])
            if ((includesHiddenFiles || !(e.hidden || e.name.startsWith("."))) && (find === "" || e.name.toLocaleLowerCase().includes(find))) out.push(e);
        const key = e => sortKey === "size" ? (e.size ?? -1) : sortKey === "date" ? (e.date ?? "") : e.name.toLocaleLowerCase();
        return out.sort((a, b) => { const x = key(a), y = key(b); return (x < y ? -1 : x > y ? 1 : 0) * (ascending ? 1 : -1); });
    }
    readonly property bool canConfirm: mode === "exporter" ? nameField.text.trim() !== "" : mode === "mover" ? true : selection.length > 0

    function entryAt(path: string): var {
        let e = tree;
        for (const part of path.split("/").filter(p => p)) { e = (e.children ?? []).find(c => c.name === part); if (!e) return null; }
        return e;
    }
    function opens(e: var): bool { return e.kind === "folder" || (e.kind === "package" && enumeratesPackages); }
    function allowed(e: var): bool {
        if (isURLEnabled && !isURLEnabled(e)) return false;
        if (opens(e)) return true;
        return mode === "importer" && (allowedContentTypes.length === 0 || allowedContentTypes.includes(e.kind));
    }
    function pathOf(name: string): string { return (directory === "/" ? "" : directory) + "/" + name; }
    function shownName(e: var): string { return displaysFileExtensions || opens(e) ? e.name : e.name.replace(/\.[^.]+$/, ""); }
    function go(path: string, remember: bool): void {
        if (!entryAt(path) || path === directory) return;
        if (remember) { past = past.concat([directory]); future = []; }
        directory = path; selection = []; cursor = -1; query = "";
    }
    function back(): void { if (!past.length) return; const p = past[past.length - 1]; past = past.slice(0, -1); future = future.concat([directory]); go(p, false); }
    function forward(): void { if (!future.length) return; const p = future[future.length - 1]; future = future.slice(0, -1); past = past.concat([directory]); go(p, false); }
    function up(): void { const parts = directory.split("/").filter(p => p); if (parts.length) go("/" + parts.slice(0, -1).join("/"), true); }
    function pick(index: int, modifiers: int): void {
        const e = entries[index];
        if (!e || !allowed(e)) return;
        if (allowsMultipleSelection && modifiers & Qt.ControlModifier) selection = selection.includes(e.name) ? selection.filter(n => n !== e.name) : selection.concat([e.name]);
        else if (allowsMultipleSelection && modifiers & Qt.ShiftModifier && cursor >= 0) {
            selection = entries.slice(Math.min(cursor, index), Math.max(cursor, index) + 1).filter(x => allowed(x)).map(x => x.name);
            return; // The first one stays the anchor
        } else selection = [e.name];
        cursor = index;
    }
    function step(by: int, modifiers: int): void {
        let i = cursor + by;
        if (cursor < 0) i = by > 0 ? 0 : entries.length - 1;
        while (entries[i] && !allowed(entries[i])) i += by;
        if (!entries[i]) return;
        pick(i, modifiers & Qt.ShiftModifier ? Qt.ControlModifier : 0);
        files.positionViewAtIndex(i, ListView.Contain);
    }
    function open(index: int): void { const e = entries[index]; if (!e || !allowed(e)) return; if (opens(e)) go(pathOf(e.name), true); else { selection = [e.name]; confirm(); } }
    function confirm(): void {
        if (!canConfirm) return;
        if (mode === "exporter") {
            if ((entryAt(directory)?.children ?? []).some(e => e.name === nameField.text.trim())) return replace.present();
            return finish([pathOf(nameField.text.trim())]);
        }
        const chosen = selection.map(n => entries.find(e => e.name === n)).filter(e => e);
        if (mode === "importer" && chosen.length === 1 && opens(chosen[0]) && !allowedContentTypes.includes("folder")) return go(pathOf(chosen[0].name), true); // «Open» on a folder goes inside
        finish(mode === "mover" ? [chosen.length ? pathOf(chosen[0].name) : directory] : selection.map(n => pathOf(n)));
    }
    function finish(paths: var): void { dismiss(); completed(paths); }
    function cancel(): void { dismiss(); cancelled(); }

    customSize: Qt.size(720 * grown, 0)
    padding: 0
    label: confirmationLabel
    initialFocus: mode === "exporter" ? nameField : files
    closesOnEscape: false
    Keys.onEscapePressed: cancel()
    onPresented: {
        directory = entryAt(defaultDirectory) ? defaultDirectory : "/"; past = []; future = []; selection = []; cursor = -1; query = "";
        nameField.text = defaultFilename; nameField.selectAll();
    }
    SAlert {
        id: replace
        title: Theme.tr("«%1» вже існує. Замінити?").arg(nameField.text.trim())
        message: Theme.tr("Файл із такою назвою вже є в цій папці. Заміна перезапише його вміст.")
        severity: "critical"
        actions: [{ text: Theme.tr("Замінити"), role: "destructive", action: () => root.finish([root.pathOf(nameField.text.trim())]) }, { text: Theme.tr("Скасувати"), role: "cancel" }]
    }

    Column {
        width: root.contentWidth
        SText { visible: root.message !== ""; width: parent.width; topPadding: 12; horizontalAlignment: Text.AlignHCenter; text: root.message; wrapMode: Text.Wrap }
        Item { // fileExporter: the name comes first
            visible: root.mode === "exporter"
            width: parent.width; height: 52
            Row {
                anchors.centerIn: parent; spacing: 8
                SText { anchors.verticalCenter: parent.verticalCenter; text: root.filenameLabel }
                SAlertField { id: nameField; width: 300; label: root.filenameLabel; invalid: text.includes("/"); onSubmitted: root.confirm() }
            }
        }
        Item { // Toolbar
            width: parent.width; height: 46
            Row {
                x: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                SButton { icon: "chevron_left"; label: Theme.tr("Назад"); enabled: root.past.length > 0; onTriggered: root.back() }
                SButton { icon: "chevron_right"; label: Theme.tr("Вперед"); enabled: root.future.length > 0; onTriggered: root.forward() }
                SButton { icon: "arrow_upward"; label: Theme.tr("До батьківської папки"); enabled: root.directory !== "/"; onTriggered: root.up() }
            }
            Row { // Path
                anchors.centerIn: parent; spacing: 6
                SIcon { name: "folder"; filled: true; size: 18; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                SText { text: root.directory === "/" ? Theme.tr("Комп’ютер") : root.directory.split("/").pop(); emphasized: true; anchors.verticalCenter: parent.verticalCenter }
            }
            SAlertField { id: search; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } width: 170; prompt: Theme.tr("Пошук"); label: Theme.tr("Пошук файлів"); text: root.query; onTextChanged: root.query = text
                Connections { target: root; function onQueryChanged() { if (search.text !== root.query) search.text = root.query; } } }
        }
        Rectangle { width: parent.width; height: 1; color: Theme.separator }
        Row {
            width: parent.width
            height: Math.max(180, Math.min(330, root.height - 300))
            Column { // Sidebar
                id: side
                width: root.favorites.length ? 170 * root.grown : 0
                visible: width > 0
                padding: 8
                SText { text: Theme.tr("Обране"); style: "subheadline"; emphasized: true; level: "secondary"; leftPadding: 8; topPadding: 4; bottomPadding: 4 }
                Repeater {
                    model: root.favorites
                    SControl {
                        id: place
                        required property string modelData
                        readonly property bool current: root.directory === modelData
                        width: side.width - 16; height: 28
                        label: modelData.split("/").pop() || Theme.tr("Комп’ютер")
                        onClicked: root.go(modelData, true)
                        Rectangle { anchors.fill: parent; radius: Theme.radius.control; color: place.current ? Theme.fillHover : place.down ? Theme.fillPressed : place.hovered ? Theme.fill2 : "transparent"; SFocusRing { shown: place.focusVisible } }
                        SIcon { x: 8; anchors.verticalCenter: parent.verticalCenter; name: place.modelData === "/" ? "computer" : "folder"; size: 17; color: Theme.accent }
                        SText { x: 32; width: parent.width - 38; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: place.label }
                    }
                }
            }
            Rectangle { width: side.visible ? 1 : 0; height: parent.height; color: Theme.separator }
            Column {
                id: table
                width: parent.width - side.width - (side.visible ? 1 : 0)
                height: parent.height
                readonly property real dateWidth: width > 420 * root.grown ? 120 * root.grown : 0
                readonly property real sizeWidth: 84 * root.grown
                Row { // Header: a press sorts
                    Repeater {
                        model: [["name", Theme.tr("Назва"), table.width - table.dateWidth - table.sizeWidth], ["date", Theme.tr("Дата змінення"), table.dateWidth], ["size", Theme.tr("Розмір"), table.sizeWidth]]
                        SControl {
                            id: head
                            required property var modelData
                            readonly property bool current: root.sortKey === modelData[0]
                            visible: modelData[2] > 0
                            width: modelData[2]; height: 24
                            focusable: false
                            label: modelData[1]
                            onClicked: { if (current) root.ascending = !root.ascending; else { root.sortKey = modelData[0]; root.ascending = true; } root.selection = []; root.cursor = -1; }
                            Rectangle { anchors.fill: parent; color: head.down ? Theme.fillPressed : head.hovered ? Theme.fill2 : "transparent" }
                            SText { x: 10; width: parent.width - 28; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: head.modelData[1]; style: "subheadline"; emphasized: head.current; level: head.current ? "primary" : "secondary" }
                            SIcon { anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } visible: head.current; name: root.ascending ? "keyboard_arrow_up" : "keyboard_arrow_down"; size: 14; color: Theme.label2 }
                        }
                    }
                }
                Rectangle { width: parent.width; height: 1; color: Theme.separator }
                ListView {
                    id: files
                    width: parent.width; height: parent.height - 25
                    clip: true
                    activeFocusOnTab: true
                    model: root.entries
                    boundsBehavior: Flickable.StopAtBounds
                    Accessible.role: Accessible.List
                    Accessible.name: Theme.tr("Файли")
                    Rectangle { anchors.fill: parent; z: -1; color: Theme.contentBg }
                    Keys.onPressed: event => {
                        const ctrl = event.modifiers & Qt.ControlModifier;
                        event.accepted = true;
                        if (event.key === Qt.Key_Down && ctrl) root.open(root.cursor);
                        else if (event.key === Qt.Key_Up && ctrl) root.up();
                        else if (event.key === Qt.Key_Down) root.step(1, event.modifiers);
                        else if (event.key === Qt.Key_Up) root.step(-1, event.modifiers);
                        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.confirm();
                        else if (event.key === Qt.Key_BracketLeft && ctrl) root.back();
                        else if (event.key === Qt.Key_BracketRight && ctrl) root.forward();
                        else if (event.key === Qt.Key_A && ctrl && root.allowsMultipleSelection) root.selection = root.entries.filter(e => root.allowed(e) && !root.opens(e)).map(e => e.name);
                        else if (event.text > " " && !ctrl) { // Typing goes to the name
                            root.typed += event.text.toLocaleLowerCase(); forget.restart();
                            const i = root.entries.findIndex(e => e.name.toLocaleLowerCase().startsWith(root.typed) && root.allowed(e));
                            if (i >= 0) { root.pick(i, 0); files.positionViewAtIndex(i, ListView.Contain); }
                        } else event.accepted = false;
                    }
                    Timer { id: forget; interval: 900; onTriggered: root.typed = "" }
                    delegate: Item {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool can: root.allowed(modelData)
                        readonly property bool chosen: root.selection.includes(modelData.name)
                        readonly property color ink: chosen ? (files.activeFocus ? Theme.selectionInk : Theme.label) : Theme.label
                        width: files.width; height: Math.max(24, Theme.textSize("body") + 11)
                        opacity: can ? 1 : Theme.disabledOpacity
                        Accessible.role: Accessible.ListItem
                        Accessible.name: modelData.name
                        Accessible.selected: chosen
                        Rectangle { anchors { fill: parent; leftMargin: 4; rightMargin: 4 } radius: Theme.radius.small; color: row.chosen ? (files.activeFocus ? Theme.selection : Theme.fillHover) : row.index % 2 ? Theme.alternateRow : "transparent" }
                        SIcon { x: 12; anchors.verticalCenter: parent.verticalCenter; name: root.icons[row.modelData.kind] ?? "draft"; filled: row.modelData.kind === "folder"; size: 17; color: row.chosen ? row.ink : row.modelData.kind === "folder" ? Theme.accent : Theme.label2 }
                        SText { x: 36; width: table.width - table.dateWidth - table.sizeWidth - x - 6; elide: Text.ElideMiddle; anchors.verticalCenter: parent.verticalCenter; text: root.shownName(row.modelData); color: row.ink }
                        SText { visible: table.dateWidth > 0; x: table.width - table.dateWidth - table.sizeWidth + 10; width: table.dateWidth - 12; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.date ?? "–"; style: "callout"; color: row.chosen ? row.ink : Theme.label2 }
                        SText { x: table.width - table.sizeWidth + 10; width: table.sizeWidth - 14; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.size ? Theme.tr("%1 КБ").arg(row.modelData.size) : "–"; style: "callout"; color: row.chosen ? row.ink : Theme.label2 }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onPressed: event => { files.forceActiveFocus(); root.pick(row.index, event.modifiers); }
                            onDoubleClicked: root.open(row.index)
                        }
                    }
                    SText { anchors.centerIn: parent; visible: files.count === 0; text: root.query ? Theme.tr("Нічого не знайдено") : Theme.tr("Папка порожня"); level: "secondary" }
                }
            }
        }
        Rectangle { width: parent.width; height: 1; color: Theme.separator }
        Item {
            width: parent.width; height: 56
            SText { x: 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width - answers.width - 44; elide: Text.ElideRight; level: "secondary"; style: "callout"
                text: root.mode === "importer" ? (root.selection.length > 1 ? Theme.tr("Вибрано: %1").arg(root.selection.length) : "") : Theme.tr("Куди: ") + root.directory }
            Row {
                id: answers
                anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                spacing: 8
                SButton { text: Theme.tr("Скасувати"); controlSize: "large"; borderShape: "capsule"; onTriggered: root.cancel() }
                SButton { text: root.confirmationLabel; controlSize: "large"; borderShape: "capsule"; isDefault: true; enabled: root.canConfirm; onTriggered: root.confirm() }
            }
        }
    }
}
