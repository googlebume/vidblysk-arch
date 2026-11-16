import QtQuick
import "../kit"

SPage {
    id: page
    title: "Toggle, Picker, Slider, Stepper"
    lead: "Затисни повзунок або вибраний сегмент: він стає скляною лінзою й тягнеться за вказівником. Tab, стрілки, Пробіл, Home і End працюють усюди."
    readonly property var sizes: ["mini", "small", "regular", "large", "extraLarge"]
    readonly property var days: ["День", "Тиждень", "Місяць", "Рік"]

    SExample {
        id: pair
        title: "Одна лінза: Toggle і Slider"
        note: "Затисни й потягни: перемикач, тонка, висока й вертикальна смуги вигинають доріжку однаково. Колір переливається краплею на шийці."
        property real level: 0.4
        Column {
            spacing: 24
            Row {
                spacing: 34
                SToggle { label: "Перемикач"; toggleStyle: "switch"; controlSize: "extraLarge"; tint: Theme.green; anchors.verticalCenter: parent.verticalCenter }
                SSlider { width: 300; label: "Тонка смуга"; value: pair.level; onEdited: v => pair.level = v; controlSize: "extraLarge"; anchors.verticalCenter: parent.verticalCenter }
            }
            SSlider { width: 420; label: "Висока смуга"; value: pair.level; valueText: v => `${Math.round(v * 100)}%`; onEdited: v => pair.level = v; thickness: 40 }
        }
        SSlider { height: 130; vertical: true; label: "Вертикальна смуга"; value: pair.level; onEdited: v => pair.level = v; controlSize: "extraLarge" }
        SLiquidTrackScene {
            id: pairScene
            width: Math.max(300, parent.width - (parent.width > 900 ? 520 : 0))
            Column {
                width: parent.width
                spacing: 22
                SToggle { label: "Скляний перемикач"; toggleStyle: "switch"; controlSize: "extraLarge"; tint: Theme.green; design: "glass"; backdrop: pairScene.picture }
                SSlider { width: parent.width; label: "Скляна смуга"; value: pair.level; onEdited: v => pair.level = v; controlSize: "extraLarge"; design: "glass"; backdrop: pairScene.picture }
            }
        }
    }
    SExample {
        title: "Рідке скло: design: \"glass\""
        note: "Клацни перемикач, швидко потягни повзунок, вибери інший сегмент: крапля відривається від кольору на шийці й зливається знову. Рух можна перехопити будь-коли."
        SLiquidTrackScene {
            id: scene
            width: parent.width
            Flow {
                width: parent.width
                spacing: 30
                Row {
                    spacing: 22
                    SToggle { label: "Режим"; toggleStyle: "switch"; design: "glass"; backdrop: scene.picture; controlSize: "extraLarge"; tint: Theme.green; anchors.verticalCenter: parent.verticalCenter }
                    SToggle { label: "Режим"; toggleStyle: "switch"; design: "glass"; backdrop: scene.picture; controlSize: "large"; isOn: true; anchors.verticalCenter: parent.verticalCenter }
                    SToggle { label: "Режим"; toggleStyle: "switch"; design: "glass"; backdrop: scene.picture; tint: Theme.orange; isOn: true; anchors.verticalCenter: parent.verticalCenter }
                    SToggle { label: "Режим"; toggleStyle: "switch"; design: "glass"; backdrop: scene.picture; isOn: true; enabled: false; anchors.verticalCenter: parent.verticalCenter }
                }
                SPicker { options: page.days; selection: "Тиждень"; pickerStyle: "segmented"; design: "glass"; backdrop: scene.picture; controlSize: "large" }
                Row {
                    spacing: 26
                    SStepper { id: copies; text: "Копій"; labelsHidden: true; value: 3; from: 0; to: 20; showsValue: false; design: "glass"; backdrop: scene.picture; controlSize: "large"; anchors.verticalCenter: parent.verticalCenter }
                    SText { text: copies.value; style: "title"; font.features: ({ tnum: 1 }); anchors.verticalCenter: parent.verticalCenter; width: 34 }
                }
                Column {
                    width: Math.min(560, parent.width - 90)
                    spacing: 22
                    SSlider { width: parent.width; label: "Гучність"; value: 0.35; design: "glass"; backdrop: scene.picture; controlSize: "extraLarge"; tint: Theme.blue }
                    SSlider { width: parent.width; label: "Кроки"; from: 0; to: 10; step: 1; value: 6; design: "glass"; backdrop: scene.picture; controlSize: "large"; tint: Theme.green }
                    SSlider { width: parent.width; label: "Баланс"; from: -1; to: 1; value: 0.4; neutralValue: 0; design: "glass"; backdrop: scene.picture; tint: Theme.yellow }
                }
                SSlider { height: 150; label: "Рівень"; vertical: true; value: 0.6; design: "glass"; backdrop: scene.picture; controlSize: "large"; tint: Theme.teal }
            }
        }
    }
    SExample {
        title: "Toggle(…).toggleStyle(.switch)"
        note: "Перемикає клік або місце, де відпущено повзунок. Потягнути й повернути назад нічого не змінює."
        SState { caption: "увімкнено"; SToggle { text: "Wi-Fi"; toggleStyle: "switch"; isOn: true } }
        SState { caption: "вимкнено, з іконкою"; SToggle { text: "Bluetooth"; icon: "bluetooth"; toggleStyle: "switch" } }
        SState { caption: ".tint(.green)"; SToggle { text: "Захист"; toggleStyle: "switch"; tint: Theme.green; isOn: true } }
        SState { caption: ".labelsHidden()"; SToggle { text: "Без підпису"; labelsHidden: true; toggleStyle: "switch"; isOn: true } }
        SState { caption: ".disabled(true)"; Row { spacing: 14; SToggle { text: "Вимкнено"; toggleStyle: "switch"; enabled: false } SToggle { text: "Увімкнено"; toggleStyle: "switch"; isOn: true; enabled: false } } }
        Repeater { model: page.sizes; SState { id: s1; required property string modelData; caption: "." + modelData; SToggle { label: s1.caption; toggleStyle: "switch"; controlSize: s1.modelData; isOn: true } } }
    }
    SExample {
        title: "Колір дії під натиском"
        note: "Затисни й потримай: вимкнене показує свій колір, небезпечне червоне. У спокої кольору немає. intent: isOn ? \"destructive\" : \"\""
        SToggle { text: "Захист"; toggleStyle: "switch"; tint: Theme.green; isOn: true; intent: isOn ? "destructive" : ""; controlSize: "large" }
        SToggle { text: "Сповіщення"; controlSize: "large" }
        SToggle { text: "Ліхтар"; icon: "flashlight_on"; toggleStyle: "button"; tint: Theme.orange; controlSize: "large" }
        SPicker { pickerStyle: "segmented"; controlSize: "large"; selection: "Лишити"; options: ["Лишити", { text: "В архів", intent: "change" }, { text: "Видалити", intent: "destructive" }] }
    }
    SExample {
        title: "Toggle(…).toggleStyle(.checkbox), Toggle(sources:isOn:)"
        note: "Головний прапорець показує риску, коли підлеглі різні."
        Column {
            id: tree
            spacing: 7
            property bool bold: true
            property bool italic: false
            property bool underline: false
            readonly property int on: bold + italic + underline
            SToggle {
                id: all
                text: "Стилі тексту"
                onToggled: on => { tree.bold = tree.italic = tree.underline = on; }
                Binding { target: all; property: "isOn"; value: tree.on === 3 }
                Binding { target: all; property: "mixed"; value: tree.on === 1 || tree.on === 2 }
            }
            Repeater {
                model: [["Жирний", "bold"], ["Курсив", "italic"], ["Підкреслений", "underline"]]
                Item {
                    id: leaf
                    required property var modelData
                    implicitWidth: sub.implicitWidth + 20
                    implicitHeight: sub.implicitHeight
                    SToggle { id: sub; x: 20; text: leaf.modelData[0]; onToggled: on => tree[leaf.modelData[1]] = on; Binding { target: sub; property: "isOn"; value: tree[leaf.modelData[1]] } }
                }
            }
        }
        SState { caption: "довгий підпис переноситься"; SToggle { width: 210; text: "Надсилати анонімні звіти про збої, щоб ми могли їх виправити"; isOn: true } }
        SState { caption: ".disabled(true)"; Row { spacing: 14; SToggle { text: "Ні"; enabled: false } SToggle { text: "Так"; isOn: true; enabled: false } SToggle { text: "Частково"; mixed: true; enabled: false } } }
        Repeater { model: page.sizes; SState { id: s2; required property string modelData; caption: "." + modelData; SToggle { text: "Опція"; controlSize: s2.modelData; isOn: true } } }
    }
    SExample {
        title: "Toggle(…).toggleStyle(.button)"
        SState { caption: "текст і символ"; SToggle { text: "Фільтр"; icon: "filter_list"; toggleStyle: "button"; isOn: true } }
        SState { caption: "лише символ"; SToggle { text: "Уподобати"; icon: "favorite"; labelsHidden: true; toggleStyle: "button" } }
        SState { caption: ".tint(.orange)"; SToggle { text: "Ліхтар"; icon: "flashlight_on"; toggleStyle: "button"; tint: Theme.orange; isOn: true } }
        SState { caption: ".disabled(true)"; SToggle { text: "Недоступний"; toggleStyle: "button"; isOn: true; enabled: false } }
        Repeater { model: page.sizes; SState { id: s3; required property string modelData; caption: "." + modelData; SToggle { text: "Aa"; toggleStyle: "button"; controlSize: s3.modelData; isOn: true } } }
    }

    SExample {
        title: "Picker(…).pickerStyle(.segmented)"
        note: "Клік переносить вибір, вибраний сегмент можна тягнути. Стрілки ліворуч і праворуч змінюють вибір."
        SState { caption: `текст: ${period.selection}`; SPicker { id: period; text: "Період"; options: page.days; selection: "Тиждень"; pickerStyle: "segmented" } }
        SState { caption: "символи"; SPicker { options: [{ icon: "format_align_left", tag: "l" }, { icon: "format_align_center", tag: "c" }, { icon: "format_align_right", tag: "r" }, { icon: "format_align_justify", tag: "j" }]; selection: "c"; pickerStyle: "segmented" } }
        SState { caption: "сегмент недоступний"; SPicker { options: ["Мапа", "Супутник", { text: "3D", enabled: false }]; selection: "Мапа"; pickerStyle: "segmented" } }
        SState { caption: "нічого не вибрано"; SPicker { options: ["Так", "Ні"]; pickerStyle: "segmented" } }
        SState { caption: ".disabled(true)"; SPicker { options: ["Один", "Два"]; selection: "Два"; pickerStyle: "segmented"; enabled: false } }
        SState { caption: "кілька виборів: multiple"; SPicker { multiple: true; options: [{ icon: "format_bold", tag: "b" }, { icon: "format_italic", tag: "i" }, { icon: "format_underlined", tag: "u" }, { icon: "format_strikethrough", tag: "s" }]; selections: ["b", "i"]; pickerStyle: "segmented" } }
        Repeater { model: page.sizes; SState { id: s4; required property string modelData; caption: "." + modelData; SPicker { options: ["Усі", "Нові"]; selection: "Усі"; controlSize: s4.modelData; pickerStyle: "segmented" } } }
    }
    SExample {
        title: "Picker(…).pickerStyle(.radioGroup), .horizontalRadioGroupLayout()"
        SPicker { text: "Показувати смуги прокрутки"; options: ["Автоматично", "Під час прокрутки", { text: "Недоступний варіант", enabled: false }, "Завжди"]; selection: "Автоматично"; pickerStyle: "radioGroup" }
        SState { caption: "горизонтально"; SPicker { text: "Вирівняти:"; options: ["Ліворуч", "Праворуч"]; selection: "Ліворуч"; pickerStyle: "radioGroup"; horizontal: true } }
        SState { caption: ".disabled(true)"; SPicker { options: ["Один", "Два"]; selection: "Один"; pickerStyle: "radioGroup"; horizontal: true; enabled: false } }
        Repeater { model: page.sizes; SState { id: s5; required property string modelData; caption: "." + modelData; SPicker { options: ["Так", "Ні"]; selection: "Так"; controlSize: s5.modelData; pickerStyle: "radioGroup" } } }
    }
    SExample {
        title: "Picker(…).pickerStyle(.inline)"
        SPicker { text: "Сортування"; options: [{ text: "За назвою", icon: "sort_by_alpha" }, { text: "За датою", icon: "calendar_today" }, { text: "За розміром", icon: "straighten" }]; selection: "За датою"; pickerStyle: "inline" }
        SPicker { text: "Кілька виборів"; multiple: true; options: ["Пошта", "Повідомлення", { text: "Факс", enabled: false }]; selections: ["Пошта"]; pickerStyle: "inline" }
    }
    SExample {
        title: "Picker(…).pickerStyle(.palette), .paletteSelectionEffect(…)"
        SState { caption: ".automatic"; SPicker { options: [{ icon: "sunny" }, { icon: "cloud" }, { icon: "rainy" }, { icon: "ac_unit" }]; selection: "cloud"; pickerStyle: "palette" } }
        SState { caption: ".symbolVariant(.fill)"; SPicker { options: [{ icon: "favorite" }, { icon: "star" }, { icon: "bookmark" }, { icon: "flag" }]; selection: "star"; paletteEffect: "symbolVariant"; pickerStyle: "palette" } }
        SState { caption: "кольори"; SPicker { options: ["red", "orange", "yellow", "green", "blue", "purple"].map(c => ({ text: c, color: Theme.system(c) })); selection: "green"; pickerStyle: "palette" } }
        SState { caption: "мітки: multiple"; SPicker { multiple: true; options: ["red", "yellow", "blue", "gray"].map(c => ({ text: c, color: Theme.system(c) })); selections: ["red", "blue"]; pickerStyle: "palette"; controlSize: "small" } }
        SState { caption: ".disabled(true)"; SPicker { options: [{ icon: "sunny" }, { icon: "cloud" }]; selection: "sunny"; pickerStyle: "palette"; enabled: false } }
    }
    SExample {
        title: "Picker(…).pickerStyle(.wheel), .defaultWheelPickerItemHeight(…)"
        note: "Кинь барабан, прокрути коліщатком або клацни рядок. Стиль iOS: на macOS його немає."
        result: `${hours.selection} год ${minutes.selection} хв, ${city.selection}`
        Row {
            spacing: 4
            SPicker { id: hours; width: 90; text: "Години"; labelsHidden: true; options: Array.from({ length: 24 }, (_, i) => i); selection: 9; pickerStyle: "wheel" }
            SPicker { id: minutes; width: 90; text: "Хвилини"; labelsHidden: true; options: Array.from({ length: 12 }, (_, i) => i * 5); selection: 30; pickerStyle: "wheel" }
        }
        SPicker { id: city; width: 190; options: ["Київ", "Львів", "Одеса", { text: "Донецьк (закрито)", enabled: false }, "Харків", "Дніпро", "Чернівці", "Ужгород"]; selection: "Львів"; pickerStyle: "wheel" }
        SState { caption: "висота рядка 40"; SPicker { width: 110; options: ["S", "M", "L", "XL"]; selection: "M"; itemHeight: 40; pickerStyle: "wheel" } }
        SState { caption: ".disabled(true)"; SPicker { width: 110; options: ["Один", "Два", "Три"]; selection: "Два"; pickerStyle: "wheel"; enabled: false } }
    }
    SExample {
        title: "Picker(…).pickerStyle(.menu)"
        note: "Кнопка зі списком: SPopUpButton. Стилю .navigationLink на macOS немає."
        SPicker { text: "Формат"; options: ["PNG", "JPEG", "HEIC"]; selection: "PNG"; pickerStyle: "menu" }
        SPicker { options: ["Один", "Два"]; selection: "Два"; pickerStyle: "menu"; enabled: false }
    }

    SExample {
        title: "Slider(value:in:)"
        note: "Клік по доріжці приводить повзунок до вказівника. Коліщатко крутить лише слайдер у фокусі, щоб не заважати прокрутці сторінки."
        SState { caption: `значення: ${volume.value.toFixed(2)}`; SSlider { id: volume; text: "Гучність"; value: 0.4; minimumIcon: "volume_mute"; maximumIcon: "volume_up"; width: 330 } }
        SState { caption: "minimumValueLabel, maximumValueLabel"; SSlider { value: 50; from: 0; to: 100; minimumLabel: "0"; maximumLabel: "100"; width: 260 } }
        SState { caption: ".tint(.pink)"; SSlider { value: 0.7; tint: Theme.pink } }
        SState { caption: ".disabled(true)"; SSlider { value: 0.5; enabled: false } }
        SState { caption: "край діапазону"; SSlider { value: 1 } }
        Repeater { model: page.sizes; SState { id: s6; required property string modelData; caption: "." + modelData; SSlider { value: 0.5; controlSize: s6.modelData; width: 130 } } }
    }
    SExample {
        title: "Slider(value:in:step:), neutralValue, .sliderThumbVisibility(.hidden)"
        SState { caption: `step: 1, значення ${steps.value}`; SSlider { id: steps; from: 0; to: 10; step: 1; value: 4; width: 260 } }
        SState { caption: "підписані поділки"; SSlider { from: 0; to: 3; step: 1; value: 1; width: 280; ticks: [{ value: 0, label: "Мало" }, { value: 1, label: "Звично" }, { value: 2, label: "Більше" }, { value: 3, label: "Усе" }] } }
        SState { caption: `neutralValue: 0, значення ${neutral.value.toFixed(1)}`; SSlider { id: neutral; from: -5; to: 5; neutralValue: 0; value: -2; minimumLabel: "−5"; maximumLabel: "+5"; width: 260 } }
        SState { caption: "без повзунка"; SSlider { value: 0.6; thumbVisible: false } }
        SState { caption: "вертикальні"; Row { spacing: 22; SSlider { vertical: true; value: 0.3; label: "Баси"; maximumIcon: "add"; minimumIcon: "remove" } SSlider { vertical: true; from: 0; to: 4; step: 1; value: 3; label: "Рівень" } SSlider { vertical: true; from: -1; to: 1; neutralValue: 0; value: 0.5; label: "Тембр" } } }
    }
    SExample {
        title: "Stepper(…, value:in:step:format:)"
        note: "Тримай: повторює дедалі швидше. Shift і клік: десять кроків. Стрілки вгору й униз."
        SState { caption: "0…10"; SStepper { text: "Копій:"; value: 3; from: 0; to: 10 } }
        SState { caption: "step: 0.25"; SStepper { text: "Масштаб:"; value: 1; from: 0.25; to: 4; step: 0.25 } }
        SState { caption: "format: .percent"; SStepper { text: "Знижка:"; value: 15; from: 0; to: 100; step: 5; format: v => `${v} %` } }
        SState { caption: "з полем, 1…500"; SStepper { text: "Ширина:"; hasField: true; value: 120; from: 1; to: 500 } }
        SState { caption: "на межі"; SStepper { value: 10; from: 0; to: 10 } }
        SState { caption: "по колу: wraps"; SStepper { value: 23; from: 0; to: 23; wraps: true } }
        SState { caption: ".disabled(true)"; SStepper { text: "Копій:"; value: 1; enabled: false } }
        Repeater { model: page.sizes; SState { id: s7; required property string modelData; caption: "." + modelData; SStepper { value: 5; controlSize: s7.modelData } } }
    }
}
