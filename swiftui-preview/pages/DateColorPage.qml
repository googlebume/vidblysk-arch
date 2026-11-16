import QtQuick
import "../kit"

SPage {
    id: page
    title: "Дата і колір"
    lead: "DatePicker, MultiDatePicker, ColorPicker і поля поруч із ними. Усе можна пройти клавіатурою."
    property date day: new Date(2026, 11, 23, 10, 9)
    property date meeting: new Date(2026, 11, 23, 14, 30)
    readonly property date from: new Date(2026, 11, 10)
    readonly property date to: new Date(2027, 1, 14, 23, 59)
    property var saved: [Theme.red, Theme.orange, Theme.green, Qt.alpha(Theme.blue, 0.5)]
    // Pictures for the image well, drawn here: the kit has no files of its own
    function picture(sky: string, hill: string): string {
        return "data:image/svg+xml;utf8," + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" width="240" height="240"><rect width="240" height="240" rx="24" fill="${sky}"/><circle cx="168" cy="76" r="30" fill="#ffffff" opacity="0.9"/><path d="M0 190 L80 100 L130 160 L170 120 L240 200 V216 A24 24 0 0 1 216 240 H24 A24 24 0 0 1 0 216 Z" fill="${hill}"/></svg>`);
    }
    function spell(d: date): string { return d.toLocaleString(Qt.locale("uk_UA"), "dddd, d MMMM yyyy, HH:mm"); }

    Repeater {
        model: [[".datePickerStyle(.stepperField)", "stepperField", "Стиль macOS без налаштувань. Клацни частину дати й набирай цифри; ← → і Tab переходять між частинами, ↑ ↓ змінюють."],
            [".datePickerStyle(.field)", "field", "Те саме без кнопок збоку."],
            [".datePickerStyle(.compact)", "compact", "Клацання відкриває календар або годинник. З клавіатури: Пробіл, F4 чи Alt+↓."]]
        SExample {
            id: textual
            required property var modelData
            title: modelData[0]
            note: modelData[2]
            result: page.spell(page.day)
            Repeater {
                model: [["date", ".date"], ["hourAndMinute", ".hourAndMinute"], ["both", "[.date, .hourAndMinute]"]]
                SState { id: kind; required property var modelData; caption: modelData[1]
                    SDatePicker { datePickerStyle: textual.modelData[1]; displayedComponents: kind.modelData[0]; selection: page.day; onEdited: value => page.day = value } }
            }
            SState { caption: ".disabled(true)"; SDatePicker { datePickerStyle: textual.modelData[1]; enabled: false; selection: page.day } }
        }
    }
    SExample {
        title: ".datePickerStyle(.graphical)"
        note: "Місяці їдуть за двома пальцями на тачпаді, рух можна розвернути на півдорозі. Назва місяця відкриває вибір року. Стрілки годинника тягнуться."
        result: page.spell(page.meeting)
        SDatePicker { title: "Зустріч"; datePickerStyle: "graphical"; displayedComponents: "both"; selection: page.meeting; onEdited: value => page.meeting = value }
    }
    SExample {
        title: ".datePickerStyle(.wheel)"
        note: "Стиль iOS. Барабан іде за вказівником і зберігає швидкість."
        SDatePicker { datePickerStyle: "wheel"; displayedComponents: "both"; selection: page.meeting; onEdited: value => page.meeting = value }
    }
    SExample {
        title: "DatePicker(in: 10.12.2026...14.02.2027)"
        note: "Дні поза межами не вибираються, набране число повертається до межі."
        SDatePicker { id: limited; datePickerStyle: "graphical"; minimumDate: page.from; maximumDate: page.to; selection: new Date(2026, 11, 12) }
        Column {
            spacing: 14
            SDatePicker { title: "Початок"; minimumDate: page.from; maximumDate: page.to; selection: limited.selection; onEdited: value => limited.selection = value }
            SDatePicker { title: "Компактний"; datePickerStyle: "compact"; tint: Theme.pink; minimumDate: page.from; maximumDate: page.to; selection: limited.selection; onEdited: value => limited.selection = value }
            SState { caption: ".disabled(true)"; SDatePicker { datePickerStyle: "graphical"; displayedComponents: "hourAndMinute"; enabled: false; selection: page.meeting } }
        }
    }
    SExample {
        title: ".environment(\\.locale, …), 12 і 24 години, minuteInterval"
        SState { caption: "uk_UA, 24"; SDatePicker { displayedComponents: "both"; selection: page.day; onEdited: value => page.day = value } }
        SState { caption: "en_US, 12"; SDatePicker { displayedComponents: "both"; locale: Qt.locale("en_US"); hourCycle: 12; selection: page.day; onEdited: value => page.day = value } }
        SState { caption: "uk_UA, 12"; SDatePicker { displayedComponents: "hourAndMinute"; hourCycle: 12; selection: page.day; onEdited: value => page.day = value } }
        SState { caption: "крок 15 хвилин"; SDatePicker { displayedComponents: "hourAndMinute"; minuteInterval: 15; selection: page.day; onEdited: value => page.day = value } }
    }
    SExample {
        title: ".controlSize(…)"
        Repeater { model: ["mini", "small", "regular", "large", "extraLarge"]; SState { id: sized; required property string modelData; caption: "." + modelData; SDatePicker { controlSize: sized.modelData; selection: page.day; onEdited: value => page.day = value } } }
    }
    SExample {
        title: "MultiDatePicker"
        note: "Клацання додає або знімає день, протягування зафарбовує кілька. З клавіатури: стрілки й Пробіл."
        result: `Вибрано днів: ${days.selection.length}`
        SMultiDatePicker { id: days; title: "Дні чергування"; selection: [new Date(2026, 11, 3), new Date(2026, 11, 9), new Date(2026, 11, 10), new Date(2026, 11, 23)] }
        SState { caption: ".tint(.green), лише майбутні"; SMultiDatePicker { tint: Theme.green; minimumDate: new Date(2026, 11, 20); selection: [new Date(2026, 11, 24), new Date(2026, 11, 25)] } }
    }
    SExample {
        title: "ColorPicker"
        note: "Клацни, щоб відкрити панель. Колір можна перетягнути з однієї комірки на іншу. Піпетка бере колір лише з цього вікна."
        result: `Колір: ${main.hex}`
        SState { caption: "supportsOpacity: true"; SColorPicker { id: main; title: "Тло"; selection: Qt.alpha(Theme.purple, 0.7); savedColors: page.saved; onSavedColorsEdited: colors => page.saved = colors } }
        SState { caption: "supportsOpacity: false"; SColorPicker { title: "Текст"; supportsOpacity: false; selection: Theme.orange; savedColors: page.saved; onSavedColorsEdited: colors => page.saved = colors } }
        SState { caption: ".labelsHidden()"; SColorPicker { selection: Theme.teal; savedColors: page.saved; onSavedColorsEdited: colors => page.saved = colors } }
        SState { caption: ".disabled(true)"; SColorPicker { title: "Рамка"; enabled: false; selection: Theme.green } }
    }
    SExample {
        title: "ColorPicker: .controlSize(…)"
        Repeater { model: ["mini", "small", "regular", "large", "extraLarge"]; SState { id: wellSize; required property string modelData; caption: "." + modelData; SColorPicker { controlSize: wellSize.modelData; selection: main.selection; onEdited: value => main.selection = value } } }
    }
    SExample {
        title: "Панель кольору"
        note: "Три способи вибору. ← → ↑ ↓ працюють усюди, з Shift крок 10. Збережений колір прибирає Delete або права кнопка."
        Repeater {
            model: ["Сітка", "Спектр", "Повзунки"]
            SState { id: way; required property int index; required property string modelData; caption: modelData
                SColorPanel { mode: way.index; scale3: 1; selection: main.selection; savedColors: page.saved; onPicked: value => main.selection = value; onSavedColorsEdited: colors => page.saved = colors
                    onEyedropperRequested: sampler.start() } }
        }
        SColorSampler { id: sampler; onSampled: value => main.selection = value }
    }
    SExample {
        title: "Image well"
        note: "Перетягни сюди картинку зі зразків або файл із файлового менеджера. Delete повертає типове зображення, Ctrl+C і Ctrl+V переносять адресу файла."
        SState { caption: "порожня"; SImageWell { id: empty } }
        SState { caption: "із зображенням"; SImageWell { source: page.picture("#64d2ff", "#248a3d"); defaultSource: page.picture("#98989d", "#6c6c70") } }
        SState { caption: "не зображення"; SImageWell { problem: "Це не файл зображення" } }
        SState { caption: ".disabled(true)"; SImageWell { enabled: false; source: page.picture("#ffb340", "#8944ab") } }
        SState { caption: "зразки: тягни"
            Column {
                spacing: 10
                Repeater {
                    model: [page.picture("#ff9f0a", "#d70015"), page.picture("#5e5ce6", "#1d1d1f")]
                    Item {
                        id: slot
                        required property string modelData
                        width: 58; height: 58
                        Image {
                            id: sample
                            property url imageSource: slot.modelData
                            parent: pull.active ? page : slot // Above the wells while it moves
                            width: 58; height: 58; sourceSize: Qt.size(116, 116)
                            source: slot.modelData
                            z: 100
                            opacity: pull.active ? 0.8 : 1
                            Drag.active: pull.active
                            Drag.hotSpot: Qt.point(29, 29)
                            Accessible.role: Accessible.Graphic
                            Accessible.name: "Зразок зображення"
                        }
                        DragHandler {
                            id: pull
                            property point grab
                            target: null
                            cursorShape: active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            onActiveChanged: if (active) grab = Qt.point(centroid.pressPosition.x, centroid.pressPosition.y); else { sample.Drag.drop(); sample.x = 0; sample.y = 0; }
                            onCentroidChanged: if (active) { const p = page.mapFromItem(null, centroid.scenePosition.x, centroid.scenePosition.y); sample.x = p.x - grab.x; sample.y = p.y - grab.y; }
                        }
                    }
                }
            } }
    }
    SExample {
        title: "Код із повідомлення: .textContentType(.oneTimeCode)"
        note: "Правильний код: 123 456. Можна вставити з буфера, пробіли відкидаються."
        SDigitEntry {
            id: code
            title: "Введи код"; prompt: "Ми надіслали 6 цифр у повідомленні"
            onCompleted: { verified = false; working = true; check.restart(); }
            onCodeChanged: if (code.length < 6) verified = false
            Timer { id: check; interval: 900; onTriggered: { code.working = false; code.verified = code.code === "123456"; code.invalid = !code.verified; } }
        }
        SDigitEntry { title: "isSecure"; prompt: "PIN із 4 цифр"; numberOfDigits: 4; group: 0; isSecure: true; code: "12" }
        SDigitEntry { title: "Неправильний"; prompt: "Рамка, знак і рух, не лише колір"; numberOfDigits: 4; group: 0; invalid: true; code: "0000" }
        SDigitEntry { title: ".disabled(true)"; prompt: "Недоступний"; numberOfDigits: 4; group: 0; enabled: false }
    }
}
