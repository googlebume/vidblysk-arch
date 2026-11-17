import QtQuick
import QtQml.Models

/**
 * The menu bar of an app: .commands { … }. Move along the open menus with the pointer or with Left and Right.
 *
 *   SMenuBar {
 *       appName: "Нотатки"
 *       commands: [
 *           { commandMenu: "Нотатка", items: [ … ] },                                   // CommandMenu, before the Window menu
 *           { commandGroup: "newItem", place: "replacing", items: [ … ] },              // CommandGroup: before, after, replacing
 *           sidebarCommands, toolbarCommands, inspectorCommands, textEditingCommands, importFromDevicesCommands,
 *           textFormattingCommands(format)                                              // format: an STextFormattingMenu
 *       ]
 *       onCommand: name => …                                                            // name of a standard command
 *   }
 *
 * Placements: appInfo, appSettings, systemServices, appVisibility, appTermination, newItem, saveItem, importExport, printItem,
 * undoRedo, pasteboard, textEditing, textFormatting, toolbar, sidebar, windowSize, windowArrangement, windowList, singleWindowList, help.
 * Shortcuts of all items work while `shortcutsEnabled`. For other menus than the standard ones set `menus`: [{ title, items }].
 */
FocusScope {
    id: root
    property string appName: Theme.tr("Програма")
    property var commands: []
    property bool commandsRemoved: false // Only the app menu stays
    property var commandsReplaced: null // Used instead of the standard groups and `commands`
    property bool shortcutsEnabled: true
    property bool textActive: true // Is there something to undo, copy, paste
    property var windows: [appName] // Titles for the Window menu
    property var menus: build()
    property int current: -1 // The open menu
    property int flashed: -1 // A shortcut from this menu has just worked
    readonly property alias menu: menu
    signal command(string name)
    signal chosen(var item)

    readonly property var sidebarCommands: ({ commandGroup: "sidebar", place: "replacing", items: [std(Theme.tr("Показати або сховати бокову панель"), "toggleSidebar", "Ctrl+Alt+S", "side_navigation")] })
    readonly property var toolbarCommands: ({ commandGroup: "toolbar", place: "replacing", items: [std(Theme.tr("Показати або сховати панель інструментів"), "toggleToolbar", "Ctrl+Alt+T"), std(Theme.tr("Налаштувати панель…"), "customizeToolbar")] })
    readonly property var inspectorCommands: ({ commandGroup: "sidebar", place: "after", items: [std(Theme.tr("Показати або сховати інспектор"), "toggleInspector", "Ctrl+Meta+I", "right_panel_open")] })
    readonly property var importFromDevicesCommands: ({ commandGroup: "importExport", place: "after", items: [{ text: Theme.tr("Вставити з iPhone або iPad"), enabled: false }] })
    readonly property var textEditingCommands: ({ commandGroup: "textEditing", place: "replacing", items: [{ text: Theme.tr("Знайти"), icon: "search", items: [std(Theme.tr("Знайти…"), "find", "Ctrl+F"), std(Theme.tr("Знайти далі"), "findNext", "Ctrl+G"), std(Theme.tr("Знайти назад"), "findPrevious", "Ctrl+Shift+G")] },
        { text: Theme.tr("Правопис"), items: [std(Theme.tr("Перевірити документ"), "checkSpelling", "Ctrl+;")] }, { text: Theme.tr("Перетворення"), items: [std(Theme.tr("Великі літери"), "uppercase"), std(Theme.tr("Малі літери"), "lowercase"), std(Theme.tr("З великої літери"), "capitalize")] }] })
    function textFormattingCommands(format: var): var { return { commandGroup: "textFormatting", place: "replacing", items: format.items }; }

    function std(text: string, name: string, shortcut: var, icon: var, more: var): var { return Object.assign({ text, shortcut, icon, action: () => command(name) }, more ?? {}); }
    function standard(): var {
        const text = { enabled: textActive };
        return [
            { title: appName, app: true, groups: [["appInfo", [std(Theme.tr("Про ") + appName, "about", undefined, "info")]], ["appSettings", [std(Theme.tr("Параметри…"), "settings", "Ctrl+,", "settings")]],
                ["systemServices", [{ text: Theme.tr("Служби"), icon: "construction", items: [{ text: Theme.tr("Немає служб"), enabled: false }] }]],
                ["appVisibility", [std(Theme.tr("Сховати ") + appName, "hide", "Ctrl+H"), std(Theme.tr("Сховати інші"), "hideOthers", "Ctrl+Alt+H"), std(Theme.tr("Показати всі"), "showAll")]],
                ["appTermination", [std(Theme.tr("Завершити ") + appName, "quit", "Ctrl+Q", undefined, { alternate: { text: Theme.tr("Завершити і зберегти вікна"), shortcut: "Ctrl+Alt+Q", action: () => command("quitKeepingWindows") } })]]] },
            { title: Theme.tr("Файл"), groups: [["newItem", [std(Theme.tr("Нове вікно"), "new", "Ctrl+N", "add")]], ["saveItem", [std(Theme.tr("Закрити"), "close", "Ctrl+W", undefined, { alternate: { text: Theme.tr("Закрити всі"), shortcut: "Ctrl+Alt+W", action: () => command("closeAll") } }), std(Theme.tr("Зберегти…"), "save", "Ctrl+S", "save")]],
                ["importExport", []], ["printItem", [std(Theme.tr("Надрукувати…"), "print", "Ctrl+P", "print")]]] },
            { title: Theme.tr("Правка"), groups: [["undoRedo", [std(Theme.tr("Скасувати"), "undo", "Ctrl+Z", "undo", { enabled: textActive, intent: "" }), std(Theme.tr("Повторити"), "redo", "Ctrl+Shift+Z", "redo", text)]],
                ["pasteboard", [std(Theme.tr("Вирізати"), "cut", "Ctrl+X", "content_cut", text), std(Theme.tr("Копіювати"), "copy", "Ctrl+C", "content_copy", text), std(Theme.tr("Вставити"), "paste", "Ctrl+V", "content_paste", text), std(Theme.tr("Видалити"), "delete", undefined, "delete", text), std(Theme.tr("Вибрати все"), "selectAll", "Ctrl+A", "select_all", text)]],
                ["textEditing", []]] },
            { title: Theme.tr("Формат"), groups: [["textFormatting", []]] },
            { title: Theme.tr("Перегляд"), groups: [["toolbar", []], ["sidebar", []], ["", [std(Theme.tr("На весь екран"), "fullScreen", "Ctrl+Meta+F", "fullscreen")]]] },
            { title: Theme.tr("Вікно"), window: true, groups: [["windowSize", [std(Theme.tr("Згорнути"), "minimize", "Ctrl+M"), std(Theme.tr("Масштабувати"), "zoom")]], ["windowArrangement", [std(Theme.tr("На передній план"), "bringAllToFront")]],
                ["windowList", windows.map((w, i) => ({ text: w, checked: i === 0, action: () => command("window:" + w) }))], ["singleWindowList", []]] },
            { title: Theme.tr("Довідка"), groups: [["help", [std(Theme.tr("Довідка ") + appName, "help", "Ctrl+?", "help")]]] }
        ];
    }
    function build(): var {
        let all = standard();
        if (commandsRemoved) all = all.filter(m => m.app);
        const extra = commandsReplaced ?? commands;
        if (commandsReplaced) all = all.filter(m => m.app || m.window).map(m => m.app ? m : Object.assign({}, m, { groups: [] }));
        for (const c of extra) {
            if (c.commandMenu !== undefined) { // A second CommandMenu of the same name adds to the first
                const same = all.find(m => m.title === c.commandMenu), i = all.findIndex(m => m.window);
                if (same) same.groups.push(["", c.items]);
                else all.splice(i < 0 ? all.length : i, 0, { title: c.commandMenu, groups: [["", c.items]] });
            } else for (const m of all) {
                const i = m.groups.findIndex(g => g[0] === c.commandGroup);
                if (i < 0) continue;
                if (c.place === "before") m.groups.splice(i, 0, ["", c.items]);
                else if (c.place === "after") m.groups.splice(i + 1, 0, ["", c.items]);
                else m.groups[i] = [c.commandGroup, c.items];
            }
        }
        return all.map(m => ({ title: m.title, app: m.app === true, items: m.groups.filter(g => g[1].length).map(g => ({ section: "", items: g[1] })) })).filter(m => m.items.length);
    }

    implicitHeight: Theme.metrics("regular").height - 2
    implicitWidth: wanted
    readonly property real wanted: widths.reduce((sum, w) => sum + w, 0)
    // Titles that do not fit go into the last menu
    readonly property var widths: bold.font.pixelSize && menus.map(m => Math.ceil(bold.advanceWidth(m.title)) + 22)
    readonly property var titled: {
        if (width >= wanted) return menus;
        let room = width - 40, n = 0;
        while (n < menus.length && room >= widths[n]) room -= widths[n++];
        return menus.slice(0, n).concat({ title: "»", items: menus.slice(n).map(m => ({ text: m.title, items: m.items })) });
    }
    FontMetrics { id: bold; font.family: Theme.fontFamily; font.pixelSize: Theme.textSize("body"); font.weight: Theme.fontWeight(700); font.variableAxes: Theme.fontAxes(700) }
    Accessible.role: Accessible.MenuBar
    Accessible.name: appName

    // Shortcuts
    readonly property var hotkeys: shortcutsEnabled && enabled ? menus.reduce((all, m, i) => all.concat(collect(m.items, i)), []) : []
    function collect(items: var, menuIndex: int): var {
        let out = [];
        for (const i of items) {
            if (i === "-" || i.enabled === false || i.hidden) continue;
            if (i.items) { out = out.concat(collect(i.items, menuIndex)); continue; }
            if (i.shortcut) out.push({ item: i, menuIndex });
            if (i.alternate?.shortcut) out.push({ item: Object.assign({}, i, i.alternate), menuIndex });
        }
        return out;
    }
    Instantiator {
        model: root.hotkeys.length
        Shortcut {
            required property int index
            readonly property var entry: root.hotkeys[index]
            sequence: entry?.item.shortcut ?? ""
            enabled: !menu.isOpen
            onActivated: { root.flashed = entry.menuIndex; flash.restart(); menu.perform(entry.item); }
        }
    }
    Timer { id: flash; interval: 130; onTriggered: root.flashed = -1 }

    // Opening
    function show(i: int, select: bool): void {
        const first = !menu.isOpen;
        current = i;
        menu.items = titled[i].items;
        if (first) { menu.open(titles.itemAt(i), "below"); if (select) menu.go(1); }
        else menu.moveTo(titles.itemAt(i), select);
    }
    function titleAt(p: point): int {
        for (let i = 0; i < titles.count; i++) { const t = titles.itemAt(i), q = t.mapFromItem(null, p.x, p.y); if (t.contains(q)) return i; }
        return -1;
    }
    onTitledChanged: if (menu.isOpen && titled[current]) menu.items = titled[current].items
    SMenu {
        id: menu
        label: root.titled[root.current]?.title ?? ""
        gap: 3
        outside: p => { const i = root.titleAt(p); if (i >= 0 && i !== root.current) root.show(i, false); return i >= 0; }
        onEdgeReached: direction => root.show((root.current + direction + root.titled.length) % root.titled.length, true)
        onClosed: root.current = -1
        onChosen: item => root.chosen(item)
    }
    Row {
        id: row
        height: parent.height
        Repeater {
            id: titles
            model: root.titled.length
            SControl {
                id: title
                required property int index
                readonly property var entry: root.titled[index] ?? ({ title: "" })
                readonly property bool lit: root.current === index || root.flashed >= 0 && Math.min(root.flashed, titles.count - 1) === index
                label: entry.title === "»" ? Theme.tr("Інші меню") : entry.title
                role: Accessible.MenuItem
                plate: back
                activeFocusOnTab: index === 0
                width: name.implicitWidth + 20; height: row.height
                onPressed: { root.current = index; menu.items = entry.items; menu.press(title, "below"); }
                onClicked: if (!menu.isOpen) root.show(index, false)
                Keys.onDownPressed: root.show(index, true)
                Keys.onRightPressed: titles.itemAt((index + 1) % titles.count).forceActiveFocus(Qt.TabFocusReason)
                Keys.onLeftPressed: titles.itemAt((index + titles.count - 1) % titles.count).forceActiveFocus(Qt.TabFocusReason)
                Rectangle {
                    id: back
                    property bool liquidApart: true
                    anchors.fill: parent; anchors.topMargin: 1; anchors.bottomMargin: 1
                    radius: height / 2
                    color: title.lit ? Theme.fillPressed : "transparent" // No hover: as in the macOS menu bar
                    SFocusRing { shown: title.focusVisible }
                }
                SText { id: name; anchors.centerIn: parent; text: title.entry.title; weight: title.entry.app ? 700 : 500 }
            }
        }
    }
}
