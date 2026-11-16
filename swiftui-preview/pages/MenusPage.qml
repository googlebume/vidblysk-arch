import QtQuick
import "../kit"

SPage {
    id: page
    title: "Menu і команди"
    lead: "Клацни або натисни, веди до пункту й відпусти. З клавіатури: Tab, Пробіл, стрілки, перші літери назви, Esc. Alt тут працює як Option, Ctrl показано як ⌘."
    property string last: "ще нічого"
    property bool grid: true
    property bool hiddenFiles: false
    property string sort: "date"
    property string tag: "blue"
    property var marks: ({ bold: true, italic: false, underline: false })
    function did(text: string): void { last = text; }
    function mark(name: string): void { const m = Object.assign({}, marks); m[name] = !m[name]; marks = m; }
    readonly property var actions: [
        { text: "Новий документ", icon: "note_add", intent: "create" }, { text: "Нова папка", icon: "create_new_folder", intent: "create" }, "-",
        { text: "Перемістити", icon: "drive_file_move", items: [{ text: "Документи", icon: "folder", intent: "change" }, { text: "Завантаження", icon: "folder", intent: "change" }, { text: "Архів", icon: "inventory_2", items: [{ text: "2025", intent: "change" }, { text: "2026", intent: "change" }] }] },
        "-", { text: "Видалити", icon: "delete", role: "destructive" }
    ]
    readonly property var everything: [
        { palette: [["format_bold", "Жирний", "bold"], ["format_italic", "Курсив", "italic"], ["format_underlined", "Підкреслений", "underline"]].map(m => ({ icon: m[0], text: m[1], checked: marks[m[2]], keepsOpen: true, action: () => mark(m[2]) })) }, "-",
        { text: "Відкрити", icon: "folder_open", shortcut: "Ctrl+O", alternate: { text: "Відкрити в новому вікні", icon: "open_in_new", shortcut: "Ctrl+Alt+O" } },
        { text: "Синхронізація", icon: "cloud_sync", subtitle: "Оновлено хвилину тому" },
        { text: "Вхідні", icon: "inbox", badge: 12 },
        { text: "Експорт недоступний", icon: "upload", enabled: false },
        { section: "Показувати", items: [{ text: "Сіткою", checked: grid, action: () => grid = !grid }, { text: "Приховані файли", checked: hiddenFiles, action: () => hiddenFiles = !hiddenFiles }, { text: "Теги", checked: "mixed" }] },
        { section: "Порядок", items: [{ text: "Сортувати за", icon: "sort", items: [["date", "Датою"], ["name", "Назвою"], ["size", "Розміром"]].map(s => ({ text: s[1], checked: sort === s[0], action: () => sort = s[0] })) }] },
        { palette: ["red", "orange", "yellow", "green", "blue", "purple"].map(c => ({ color: Theme.system(c), text: c, checked: tag === c, action: () => tag = c })) }, "-",
        { text: "Видалити", icon: "delete", role: "destructive", shortcut: "Ctrl+Backspace" }
    ]
    readonly property var fileCommands: [
        { text: "Відкрити", icon: "open_in_new" }, { text: "Поділитися", icon: "ios_share", items: [{ text: "Копіювати посилання" }, { text: "Пошта", intent: "info" }] }, "-",
        { text: "Копіювати", icon: "content_copy" }, { text: "Дублювати", icon: "control_point_duplicate" }, { text: "Цього тут не видно", hidden: true }, "-", { text: "Видалити", icon: "delete", role: "destructive" }
    ]

    SExample {
        title: "commands { CommandMenu, CommandGroup }"
        note: "Відкрий будь-яке меню й веди вказівник уздовж рядка або натискай ← і →. Скорочення працюють: Ctrl+Alt+S, Ctrl+B."
        padding2: 8
        SMenuBar {
            id: bar
            appName: "Нотатки"
            width: parent.width
            commands: [
                { commandMenu: "Нотатка", items: [{ text: "Закріпити", icon: "keep", shortcut: "Ctrl+Shift+P" }, { text: "Заблокувати", icon: "lock" }] },
                { commandGroup: "newItem", place: "after", items: [{ text: "Відкрити недавні", icon: "history", items: Array.from({ length: 40 }, (x, i) => ({ text: `Документ ${i + 1}` })) }] },
                bar.sidebarCommands, bar.toolbarCommands, bar.inspectorCommands, bar.textEditingCommands, bar.importFromDevicesCommands, bar.textFormattingCommands(format)
            ]
            onCommand: name => page.did("команда " + name)
            onChosen: item => { if (!item.action) page.did(item.text); }
        }
        result: `Останнє: ${page.last}`
    }
    STextFormattingMenu { id: format }
    SExample {
        title: "Menu(\"…\") { … }"
        note: "Останнє має все одразу: ряд значків, другий рядок, позначки, підменю. Затисни Alt, і «Відкрити» зміниться."
        SState { caption: "текст"; SMenuButton { text: "Дії"; items: page.actions; onChosen: i => page.did(i.text) } }
        SState { caption: "Label"; SMenuButton { text: "Додати"; icon: "add"; items: page.actions; onChosen: i => page.did(i.text) } }
        SState { caption: "лише іконка"; SMenuButton { icon: "more_horiz"; label: "Ще"; items: page.actions; onChosen: i => page.did(i.text) } }
        SState { caption: ".menuIndicator(.hidden)"; SMenuButton { icon: "more_horiz"; label: "Ще"; borderShape: "circle"; menuIndicator: "hidden"; items: page.actions; onChosen: i => page.did(i.text) } }
        SState { caption: ".disabled(true)"; SMenuButton { text: "Недоступне"; enabled: false; items: page.actions } }
        SState { caption: "усі види пунктів"; SMenuButton { text: "Усе разом"; items: page.everything; onChosen: i => page.did(i.text) } }
        result: `Останнє: ${page.last}`
    }
    SExample {
        title: ".menuStyle(.button), .borderlessButton, .buttonStyle(…)"
        Repeater {
            model: ["bordered", "borderedProminent", "borderless", "plain", "glass"]
            SState { id: styled; required property string modelData; caption: "." + modelData; SMenuButton { text: "Меню"; icon: "tune"; buttonStyle: styled.modelData; items: page.actions; onChosen: i => page.did(i.text) } }
        }
        SState { caption: ".borderlessButton"; SMenuButton { text: "Меню"; menuStyle: "borderlessButton"; items: page.actions; onChosen: i => page.did(i.text) } }
    }
    SExample {
        title: "Menu(content:label:primaryAction:)"
        note: "Клацання виконує головну дію. Стрілка або довге натискання відкриває меню."
        SMenuButton { text: "Додати"; icon: "add"; primaryAction: () => page.did("головна дія"); items: page.actions; onChosen: i => page.did(i.text) }
        SMenuButton { text: "Надіслати"; buttonStyle: "borderedProminent"; primaryAction: () => page.did("надіслано"); items: [{ text: "Надіслати пізніше…", intent: "info" }, { text: "Надіслати без звуку", intent: "info" }]; onChosen: i => page.did(i.text) }
        SMenuButton { text: "Закладка"; icon: "bookmark"; menuIndicator: "hidden"; primaryAction: () => page.did("закладку додано"); items: page.actions; onChosen: i => page.did(i.text) }
        SMenuButton { text: "Недоступна"; enabled: false; primaryAction: () => {}; items: page.actions }
        result: `Останнє: ${page.last}`
    }
    SExample {
        title: ".controlSize(…)"
        Repeater {
            model: ["mini", "small", "regular", "large", "extraLarge"]
            SState { id: sized; required property string modelData; caption: "." + modelData
                Column { spacing: 8
                    SMenuButton { text: "Меню"; controlSize: sized.modelData; items: page.actions }
                    SPopUpButton { options: ["Мала", "Велика"]; selection: "Мала"; controlSize: sized.modelData } } }
        }
    }
    SExample {
        id: pop
        property string size: "Середній"
        property var city: null
        property int year: 2026
        title: "Picker(…).pickerStyle(.menu)"
        note: "Вибраний пункт відкривається просто над кнопкою. Ширина відповідає найдовшому, тому кнопка не стрибає."
        SState { caption: "рядки"; SPopUpButton { title: "Розмір"; options: ["Малий", "Середній", "Дуже великий"]; selection: pop.size; onActivated: v => pop.size = v } }
        SState { caption: "значки й розділи"; SPopUpButton { title: "Місто"; placeholder: "Обери місто"; selection: pop.city; onActivated: v => pop.city = v
            options: [{ section: "Україна", items: [{ text: "Київ", value: 1, icon: "location_city" }, { text: "Львів", value: 2, icon: "castle" }] }, { section: "Далі", items: [{ text: "Токіо", value: 3, icon: "temple_buddhist" }, { text: "Марс", value: 4, icon: "rocket_launch", enabled: false }] }] } }
        SState { caption: "довгий список"; SPopUpButton { title: "Рік"; options: Array.from({ length: 80 }, (x, i) => ({ text: String(1970 + i), value: 1970 + i })); selection: pop.year; onActivated: v => pop.year = v } }
        SState { caption: ".borderless"; SPopUpButton { options: ["Щодня", "Щотижня"]; selection: "Щодня"; buttonStyle: "borderless" } }
        SState { caption: ".disabled(true)"; SPopUpButton { options: ["Авто"]; selection: "Авто"; enabled: false } }
        result: `Розмір: ${pop.size}, рік: ${pop.year}`
    }
    SExample {
        title: ".contextMenu { … }, .contextMenu(menuItems:preview:)"
        note: "Права кнопка миші. З клавіатури: Shift+F10 або клавіша меню, коли фокус усередині. Друга картка показує превью."
        SContextMenu {
            items: page.fileCommands
            targetRadius: Theme.radius.card
            onChosen: i => page.did(i.text)
            SControl {
                width: 190; height: 64; label: "Звіт.pdf"; plate: sheet
                Rectangle { id: sheet; anchors.fill: parent; radius: Theme.radius.card; color: parent.down ? Theme.fillPressed : parent.hovered ? Theme.fillHover : Theme.fill; SFocusRing { shown: parent.parent.focusVisible } }
                SIcon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: "description"; size: 26; color: Theme.accent }
                SText { x: 52; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60; elide: Text.ElideRight; text: "Звіт.pdf" }
            }
        }
        SContextMenu {
            items: page.fileCommands
            onChosen: i => page.did(i.text)
            onPreviewClicked: page.did("превью відкрито")
            preview: Component { Rectangle { implicitWidth: 280; implicitHeight: 180; radius: Theme.radius.card; gradient: Gradient { GradientStop { position: 0; color: Theme.indigo } GradientStop { position: 1; color: Theme.pink } }
                SText { anchors { left: parent.left; bottom: parent.bottom; margins: 14 } text: "Захід сонця"; style: "title2"; emphasized: true; color: "#ffffff" } } }
            Rectangle { width: 100; height: 64; radius: Theme.radius.card; gradient: Gradient { GradientStop { position: 0; color: Theme.indigo } GradientStop { position: 1; color: Theme.pink } } }
        }
        result: `Останнє: ${page.last}`
    }
    SExample {
        id: groups
        title: "ControlGroup { … }.controlGroupStyle(…)"
        readonly property var zoom: [{ text: "Менше", icon: "zoom_out" }, { text: "100%", icon: "crop_free" }, { text: "Більше", icon: "zoom_in" }]
        readonly property var style: [["format_bold", "Жирний", "bold"], ["format_italic", "Курсив", "italic"], ["format_underlined", "Підкреслений", "underline"]].map(m => ({ icon: m[0], text: m[1], checked: page.marks[m[2]], action: () => page.mark(m[2]) }))
        SState { caption: ".automatic"; SControlGroup { label: "Масштаб"; items: groups.zoom; onChosen: i => page.did(i.text) } }
        SState { caption: ".navigation"; SControlGroup { label: "Перехід"; controlGroupStyle: "navigation"; items: [{ text: "Назад", icon: "chevron_left" }, { text: "Вперед", icon: "chevron_right", enabled: false }]; onChosen: i => page.did(i.text) } }
        SState { caption: ".palette"; SControlGroup { label: "Стиль"; controlGroupStyle: "palette"; items: groups.style } }
        SState { caption: ".menu"; SControlGroup { label: "Масштаб"; icon: "zoom_in"; controlGroupStyle: "menu"; items: groups.zoom; onChosen: i => page.did(i.text) } }
        SState { caption: ".compactMenu"; SControlGroup { label: "Масштаб"; icon: "zoom_in"; controlGroupStyle: "compactMenu"; items: groups.zoom; onChosen: i => page.did(i.text) } }
        SState { caption: "з меню всередині"; SControlGroup { label: "Вигляд"; controlGroupStyle: "navigation"; items: [{ text: "Список", icon: "list" }, { text: "Ще", icon: "sort", items: page.actions }]; onChosen: i => page.did(i.text) } }
        SState { caption: ".disabled(true)"; SControlGroup { label: "Масштаб"; controlGroupStyle: "navigation"; items: groups.zoom; enabled: false } }
        result: `Останнє: ${page.last}`
    }
    SExample {
        title: ".menuOrder(.priority), .menuActionDismissBehavior(.disabled)"
        note: "Перше меню, коли відкривається вгору, ставить найважливіше ближче до кнопки. Друге не закривається після вибору."
        SMenuButton { text: "За важливістю"; menuOrder: "priority"; items: page.actions; onChosen: i => page.did(i.text) }
        SMenuButton { text: "Лишається відкритим"; dismissBehavior: "disabled"; items: [{ text: "Сіткою", checked: page.grid, action: () => page.grid = !page.grid }, { text: "Приховані файли", checked: page.hiddenFiles, action: () => page.hiddenFiles = !page.hiddenFiles }] }
    }
    SExample {
        id: clip
        property string got: "нічого"
        property var rows: ["Перший рядок", "Другий рядок"]
        title: "PasteButton, .copyable, .cuttable, .pasteDestination"
        note: "Клацни рамку, далі Ctrl+C, Ctrl+X, Ctrl+V."
        SPasteButton { onPasted: t => clip.got = t }
        SPasteButton { labelStyle: "iconOnly"; buttonStyle: "bordered"; onPasted: t => clip.got = t }
        SCopyButton { text: "Копіювати"; value: "Привіт зі SwiftUI" }
        SCopyButton { value: "Привіт зі SwiftUI" }
        SCopyable {
            copyable: () => clip.rows[clip.rows.length - 1] ?? ""
            cuttable: () => { const t = clip.rows[clip.rows.length - 1] ?? ""; clip.rows = clip.rows.slice(0, -1); return t; }
            pasteDestination: t => clip.rows = clip.rows.concat(t.slice(0, 40)).slice(-3)
            Rectangle {
                width: 220; height: Math.max(64, rowsText.implicitHeight + 20); radius: 8; color: Theme.fill2; border.width: 1; border.color: Theme.separator
                SText { id: rowsText; x: 12; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 24; elide: Text.ElideRight; text: clip.rows.join("\n") || "порожньо" }
            }
        }
        result: `Вставлено: ${clip.got}`
    }
    SExample {
        title: "ShareLink, EditButton, RenameButton, HelpLink"
        SShareLink { item: "https://developer.apple.com/swiftui/"; subject: "SwiftUI"; services: [{ text: "Нотатки", icon: "sticky_note_2" }]; onShared: s => page.did("поділитися: " + s) }
        SEditButton { id: edit }
        SRenameButton { target: name }
        Rectangle {
            width: 190; height: Theme.metrics("regular").height; radius: Theme.radius.control; color: edit.isEditing || name.activeFocus ? Theme.controlBg : "transparent"; border.width: 1; border.color: edit.isEditing || name.activeFocus ? Theme.controlBorder : "transparent"
            TextInput { id: name; anchors.fill: parent; anchors.leftMargin: 9; anchors.rightMargin: 9; verticalAlignment: Text.AlignVCenter; clip: true; text: "Моя нотатка"; font.family: Theme.fontFamily; font.pixelSize: Theme.textSize("body"); color: Theme.label; selectionColor: Theme.textSelection; selectedTextColor: Theme.label; onAccepted: focus = false }
            SFocusRing { shown: name.activeFocus }
        }
        SHelpLink { anchor: "menus"; onOpened: w => page.did("довідка: " + w) }
        SHelpLink { enabled: false }
        result: `Останнє: ${page.last}`
    }
    SExample {
        title: "TextFormattingCommands"
        note: "Ті самі пункти, що й у меню «Формат» угорі. «Більший» і «Менший» не закривають меню."
        SMenuButton { text: "Формат"; icon: "text_format"; items: format.items }
        SText {
            width: Math.min(420, parent.width); wrapMode: Text.WordWrap; text: "Швидка руда лисиця"
            weight: format.bold ? 700 : 400; font.italic: format.italic; font.underline: format.underline; font.strikeout: format.strikethrough; font.pixelSize: Math.round(format.size * Theme.textScale)
            horizontalAlignment: ({ center: Text.AlignHCenter, trailing: Text.AlignRight, justified: Text.AlignJustify })[format.alignment] ?? Text.AlignLeft
        }
    }
}
