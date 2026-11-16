import QtQuick
import "../kit"

SPage {
    id: page
    title: "Швидкі дії, пульт, Dock"
    lead: "Рідке скло з твоєї оболонки. Натискай, тримай і веди, перетягуй. Усе працює і з клавіатури."
    property string last: "ще нічого"
    readonly property var quick: [["photo_camera", "Фото"], ["mic", "Диктофон"], ["edit_note", "Нотатка", "create"], ["timer", "Таймер"], ["qr_code_scanner", "Сканер"]].map(a => ({ icon: a[0], text: a[1], intent: a[2] ?? "" }))

    component Scene: Item { // Something worth looking at through glass. It stands still: nothing draws at rest
        id: scene
        property var tones: [Theme.indigo, Theme.pink, Theme.orange]
        clip: true
        Rectangle { anchors.fill: parent; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: scene.tones[0] } GradientStop { position: 0.55; color: scene.tones[1] } GradientStop { position: 1; color: scene.tones[2] } } }
        Repeater { model: 5; Rectangle { required property int index; readonly property real d: 150 + index * 46; x: scene.width * (0.06 + index * 0.21) - d / 3; y: index % 2 ? scene.height * 0.5 : -d * 0.25; width: d; height: d; radius: d / 2; color: Qt.lighter(scene.tones[index % 3], 1.35); opacity: 0.55 } }
        Repeater { model: Math.max(0, Math.ceil(scene.width / 58)); Rectangle { required property int index; x: index * 58; y: -60; width: 10; height: scene.height + 120; rotation: 18; color: "#ffffff"; opacity: 0.16 } }
    }

    SExample {
        title: "SQuickActions"
        note: "Натисни й веди до дії, відпусти. Або клацни й обери. На вільному місці права кнопка миші розкриває кільце навколо вказівника."
        padding2: 0
        Item {
            width: parent.width; height: 380
            Scene { id: first; anchors.fill: parent }
            SQuickActions { anchors.fill: parent; contextual: true; items: page.quick.concat({ icon: "delete", text: "Видалити", role: "destructive" }); onChosen: i => page.last = i.text }
            SQuickActions { id: main; x: parent.width / 2 - 30; y: parent.height - 92; size: 60; items: page.quick; under: first; onChosen: i => page.last = i.text }
            SQuickActions { x: 28; y: 28; icon: "ios_share"; label: "Поділитися"; arrangement: "row"; items: page.quick.slice(0, 4); under: first; onChosen: i => page.last = i.text }
            SQuickActions { x: parent.width - 80; y: 28; icon: "palette"; label: "Колір"; arrangement: "column"; tint: Theme.accent; under: first; onChosen: i => page.last = i.text
                items: [["Червоний", Theme.red], ["Зелений", Theme.green], ["Синій", Theme.blue]].map(c => ({ icon: "circle", text: c[0], tint: c[1] })) }
        }
        result: `Останнє: ${page.last}`
    }
    SExample {
        title: "SMenu"
        note: "Меню витягується зі своєї кнопки краплею, підменю відбруньковується від панелі, виділення перетікає між рядками."
        padding2: 0
        Item {
            width: parent.width; height: 330
            Scene { id: second; anchors.fill: parent; tones: [Theme.teal, Theme.blue, Theme.purple] }
            Row {
                x: 32; y: 30; spacing: 14
                SMenuButton { text: "Документ"; icon: "description"; controlSize: "large"; buttonStyle: "glass"; backdrop: second; onChosen: i => page.last = i.text
                    items: [{ text: "Новий", icon: "note_add", intent: "create", shortcut: "Ctrl+N" }, { text: "Відкрити…", icon: "folder_open", shortcut: "Ctrl+O" }, "-", { text: "Поділитися", icon: "ios_share", items: [{ text: "Пошта", icon: "mail", intent: "info" }, { text: "Повідомлення", icon: "chat", intent: "info" }, { text: "Копіювати посилання", icon: "link" }] },
                        { text: "Дублювати", icon: "content_copy" }, { text: "Експорт", icon: "upload", items: [{ text: "PDF" }, { text: "Зображення" }] }, "-", { text: "Видалити", icon: "delete", role: "destructive" }] }
                SMenuButton { icon: "more_horiz"; label: "Ще"; controlSize: "large"; borderShape: "circle"; menuIndicator: "hidden"; buttonStyle: "glass"; backdrop: second; onChosen: i => page.last = i.text
                    items: [{ palette: [{ icon: "format_bold", text: "Жирний" }, { icon: "format_italic", text: "Курсив" }, { icon: "format_underlined", text: "Підкреслений" }] }, "-", { text: "Знайти", icon: "search" }, { text: "Надрукувати", icon: "print" }] }
                SMenuButton { text: "Надіслати"; controlSize: "large"; buttonStyle: "glassProminent"; backdrop: second; items: [{ text: "Зараз", icon: "send", intent: "info" }, { text: "Завтра зранку", icon: "wb_sunny" }, { text: "Обрати час…", icon: "schedule" }]; onChosen: i => page.last = i.text }
            }
        }
    }
    SExample {
        title: "SQuickPanel, SQuickToggle"
        note: "Клацни плитку, щоб перемкнути. Стрілка або довге натискання відкриває подробиці. Олівець вмикає зміну: перетягуй плитки, тягни за правий край."
        padding2: 0
        Item {
            width: parent.width; height: Math.max(620, panel.implicitHeight + 60)
            Scene { id: third; anchors.fill: parent; tones: [Theme.orange, Theme.pink, Theme.indigo] }
            SQuickPanel {
                id: panel
                y: 30; width: Math.min(400, parent.width - 40); height: implicitHeight; anchors.horizontalCenter: parent.horizontalCenter
                backdrop: third
                onSwitched: (type, on) => page.last = type + (on ? ": увімкнено" : ": вимкнено")
                tiles: [
                    { type: "wifi", name: "Wi-Fi", icon: "wifi", on: true, status: "Дім", details: [{ text: "Дім", icon: "wifi", note: "5 ГГц" }, { text: "Кав'ярня", icon: "wifi_2_bar", note: "Відкрита" }, { text: "Офіс", icon: "wifi_1_bar", note: "2.4 ГГц" }] },
                    { type: "bluetooth", name: "Bluetooth", icon: "bluetooth", on: true, status: "Навушники", details: [{ text: "Навушники", icon: "headphones", note: "82 %" }, { text: "Клавіатура", icon: "keyboard", note: "40 %" }] },
                    { type: "focus", name: "Не турбувати", icon: "bedtime", status: "До ранку" },
                    { type: "night", name: "Нічне світло", icon: "nightlight" }, { type: "dark", name: "Темна тема", icon: "contrast", on: true }, { type: "air", name: "Режим польоту", icon: "flight" }, { type: "mic", name: "Мікрофон", icon: "mic", on: true },
                    { type: "power", name: "Живлення", icon: "bolt", on: true, status: "Збалансовано", details: [{ text: "Економія", icon: "eco" }, { text: "Збалансовано", icon: "balance" }, { text: "Продуктивність", icon: "bolt" }] },
                    { type: "off", name: "Вимкнути", icon: "power_settings_new", status: "Оберіть дію", intent: "destructive", command: true, details: [{ text: "Заблокувати", icon: "lock" }, { text: "Перезавантажити", icon: "restart_alt", intent: "change" }, { text: "Вимкнути", icon: "power_settings_new", intent: "destructive" }] },
                    { type: "cast", name: "Трансляція", icon: "cast" }, { type: "snip", name: "Знімок", icon: "screenshot_region" }, { type: "game", name: "Гра", icon: "sports_esports" }, { type: "vpn", name: "VPN", icon: "vpn_key", enabled: false }
                ]
                onPicked: (type, choice) => page.last = choice
                layout: [["wifi", 2], ["bluetooth", 2], ["focus", 2], ["night", 1], ["dark", 1], ["air", 1], ["mic", 1], ["power", 2], ["off", 2], ["cast", 1], ["game", 1]].map(t => ({ type: t[0], size: t[1] }))
                tracks: [{ title: "Обійми", artist: "Океан Ельзи", length: 224, colors: [Theme.orange, Theme.red] }, { title: "Плакала", artist: "KAZKA", length: 226, colors: [Theme.teal, Theme.indigo] }, { title: "Шум", artist: "Go_A", length: 176, colors: [Theme.green, Theme.teal] }]
            }
        }
        result: `Останнє: ${page.last}`
    }
    SExample {
        id: dockExample
        title: "SDock"
        note: "Проведи вказівником. Клацни, щоб запустити. Права кнопка миші відкриває меню. Перетягни іконку вздовж або вирви її з ряду: крапля скла тягнеться за нею й повертається."
        padding2: 0
        property var apps: [
            { id: "files", name: "Файли", icon: "folder", colors: ["#6cc3ff", "#1a7bf2"], running: true }, { id: "web", name: "Браузер", icon: "language", colors: ["#7ee0ff", "#0a6cf0"], running: true }, { id: "mail", name: "Пошта", icon: "mail", colors: ["#5ac8fa", "#0a60ff"], badge: 3 },
            { id: "chat", name: "Чат", icon: "chat_bubble", colors: ["#7df08c", "#1fb141"], running: true }, { id: "photos", name: "Фото", icon: "filter_vintage", colors: ["#ffffff", "#e8e8ee"], ink: "#ff5a5f" }, { id: "music", name: "Музика", icon: "music_note", colors: ["#ff6a88", "#fa233b"] },
            { id: "notes", name: "Нотатки", icon: "sticky_note_2", colors: ["#ffe27a", "#ffb800"] }, { id: "code", name: "Код", icon: "code", colors: ["#4b4b55", "#1c1c22"] }, { id: "line", separator: true }, { id: "settings", name: "Параметри", icon: "settings", colors: ["#b8b8c0", "#6e6e78"] }, { id: "bin", name: "Кошик", icon: "delete", colors: ["#e6e8ee", "#a9adb8"], ink: "#5a5e69" }
        ]
        Item {
            width: parent.width; height: 320
            Scene { id: fourth; anchors.fill: parent; tones: [Theme.blue, Theme.mint, Theme.green] }
            SDock {
                id: dock
                iconSize: Math.max(28, Math.min(50, Math.floor(parent.width / 17.5)))
                width: Math.min(parent.width, implicitWidth); height: implicitHeight
                anchors { bottom: parent.bottom; bottomMargin: 16; horizontalCenter: parent.horizontalCenter }
                items: dockExample.apps
                backdrop: fourth
                menu: id => [{ text: "Відкрити", icon: "open_in_new" }, { text: "Показати у Файлах", icon: "folder_open" }, "-", { text: "Вилучити з Dock", icon: "delete", role: "destructive" }]
                menuItem.onChosen: i => page.last = i.text
                onLaunched: id => { page.last = "запуск: " + id; starting.ids = starting.ids.concat(id); starting.restart(); }
                Timer { id: starting; property var ids: []; interval: 1900; onTriggered: { dockExample.apps = dockExample.apps.map(a => ids.includes(a.id) ? Object.assign({}, a, { running: true }) : a); ids = []; } } // The app "starts"
            }
        }
        result: `Останнє: ${page.last}`
    }
}
