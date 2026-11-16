import QtQuick
import "../kit"

SPage {
    id: page
    title: "Form і пошук"
    lead: "Tab і Shift+Tab ведуть полями, Enter надсилає форму. Ctrl+F переходить до пошуку."

    // Controls of other files. A page must open also when one of them is not there
    component Foreign: Loader {
        property string name
        property var props: ({})
        readonly property var type: Qt.createComponent(Qt.resolvedUrl(`../kit/${name}.qml`))
        readonly property bool ready: type.status === Component.Ready
        Component.onCompleted: if (ready) setSource(type.url, props); else sourceComponent = absent
        Component { id: absent; SText { text: "немає"; level: "tertiary" } }
    }

    readonly property var mail: [
        { who: "Олена Коваль", title: "Звіт за грудень", kind: "Робота", file: true }, { who: "Тарас Гнатюк", title: "Квитки на потяг", kind: "Особисте", file: true },
        { who: "Марія Бондар", title: "Зустріч у четвер", kind: "Робота", file: false }, { who: "Олена Коваль", title: "Фото з гір", kind: "Особисте", file: true },
        { who: "Банк", title: "Виписка з рахунку", kind: "Особисте", file: false }, { who: "Андрій Мельник", title: "Звіт про тести", kind: "Робота", file: false }
    ]
    readonly property var found: {
        const t = search.text.trim().toLowerCase();
        return mail.filter(m => (search.scope === 0 || search.scopes[search.scope] === m.kind)
            && search.tokens.every(k => k.file ? m.file : m.who === k.title) && (t === "" || (m.who + " " + m.title).toLowerCase().includes(t)));
    }

    SExample {
        title: ".searchable(text:tokens:), .searchSuggestions, .searchScopes, .searchCompletion"
        note: "Напиши «о» або «звіт». Людина з підказок стає токеном. Escape очищає, ще раз Escape виходить."
        result: search.isSearching ? `isSearching, знайдено: ${page.found.length}` : "Пошук не активний"
        Column {
            width: parent.width
            spacing: 10
            Item {
                width: parent.width
                height: 28 * Math.max(1, Theme.textScale) + 34 * Math.max(1, Theme.textScale) // The bar of scopes has its place, the list does not jump
                SSearchField {
                    id: search
                    width: Math.min(parent.width, 380)
                    prompt: "Люди, теми, вкладення"
                    findShortcut: true
                    recents: ["звіт", "квитки"]
                    scopes: ["Усе", "Робота", "Особисте"]
                    suggestions: {
                        const t = text.trim().toLowerCase();
                        if (t === "") return tokens.some(k => k.file) ? [] : [{ title: "З вкладеннями", icon: "attach_file", token: { title: "Вкладення", icon: "attach_file", file: true } }];
                        const people = [...new Set(page.mail.map(m => m.who))].filter(w => w.toLowerCase().split(" ").some(p => p.startsWith(t)) && !tokens.some(k => k.title === w));
                        const titles = page.mail.map(m => m.title).filter(x => x.toLowerCase().includes(t));
                        return [...people.map(w => ({ title: w, icon: "person", section: "Люди", token: { title: w, icon: "person" } })), ...titles.map(x => ({ title: x, icon: "search", section: "Теми", completion: x }))];
                    }
                }
            }
            Rectangle {
                width: parent.width; height: Math.max(6 * 40, empty.height + 60) * Math.max(1, Theme.textScale)
                radius: Theme.radius.control; color: Theme.contentBg; border.width: 1; border.color: Theme.separator
                Column {
                    width: parent.width
                    Repeater {
                        model: page.found
                        Item {
                            id: letter
                            required property var modelData
                            required property int index
                            width: parent.width; height: 40 * Math.max(1, Theme.textScale)
                            Rectangle { visible: letter.index > 0; x: 12; width: parent.width - 24; height: 1; color: Theme.separator }
                            SText { x: 12; anchors.verticalCenter: parent.verticalCenter; width: parent.width * 0.35; elide: Text.ElideRight; text: letter.modelData.who; emphasized: true }
                            SText { x: parent.width * 0.35 + 20; anchors.verticalCenter: parent.verticalCenter; width: parent.width * 0.5; elide: Text.ElideRight; text: letter.modelData.title; level: "secondary" }
                            SIcon { visible: letter.modelData.file; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } name: "attach_file"; size: 16; color: Theme.label2 }
                        }
                    }
                }
                Column { // ContentUnavailableView.search
                    id: empty
                    anchors.centerIn: parent
                    width: parent.width - 40
                    visible: page.found.length === 0
                    spacing: 4
                    SIcon { anchors.horizontalCenter: parent.horizontalCenter; name: "search"; size: 40; color: Theme.label3 }
                    SText { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: search.text ? `Немає результатів для «${search.text}»` : "Немає результатів"; style: "title2"; emphasized: true }
                    SText { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: "Перевір написання або зміни область пошуку."; level: "secondary" }
                }
            }
        }
    }
    SExample {
        title: "SearchFieldPlacement, розміри і стани"
        SState { caption: ".small"; SSearchField { width: 170; controlSize: "small" } }
        SState { caption: ".large, для панелі"; SSearchField { width: 200; controlSize: "large" } }
        SState { caption: "з токеном"; SSearchField { width: 250; text: "звіт"; tokens: [{ title: "Олена", icon: "person" }] } }
        SState { caption: "шукає"; SSearchField { width: 180; text: "потяг"; working: true } }
        SState { caption: ".disabled(true)"; SSearchField { width: 170; enabled: false } }
    }

    SExample {
        id: account
        property bool saved: false
        title: "Form, .formStyle(.columns)"
        note: "Кнопка вимкнена, доки форма неповна. Рядок поруч каже, чого бракує, і веде туди."
        SForm {
            id: columnsForm
            width: Math.min(parent.width, 560)
            onSubmitted: { working = true; saving.restart(); }
            Timer { id: saving; interval: 1200; onTriggered: { columnsForm.working = false; account.saved = true; } }
            SSection {
                SLabeledContent { title: "Імʼя"; STextField { width: 260; title: "Імʼя"; prompt: "Як до тебе звертатися"; isRequired: true; onEdited: account.saved = false } }
                SLabeledContent { title: "Пошта"; STextField { width: 260; title: "Пошта"; prompt: "name@example.com"; isRequired: true; validator: t => /^\S+@\S+\.\S+$/.test(t) ? "" : "Схоже, адреса неповна" } }
                SLabeledContent { title: "Пароль"; SSecureField { id: pass; width: 260; title: "Пароль"; prompt: "Щонайменше 8 символів"; isRequired: true; validator: t => t.length < 8 ? "Замало символів" : "" } }
                SLabeledContent { title: "Ще раз"; SSecureField { width: 260; title: "Пароль ще раз"; isRequired: true; validator: t => t === pass.text ? "" : "Паролі різні" } }
            }
            SSection {
                footer: "Місто потрібне для часу й погоди."
                SLabeledContent { title: "Місто"; SComboBox { width: 200; title: "Місто"; text: "Київ"; options: ["Київ", "Львів", "Одеса", "Харків"] } }
                SLabeledContent { title: "Тариф"; value: "Безкоштовний" }
            }
            SFormActions { form: columnsForm; text: "Створити"; done: account.saved ? "Обліковий запис створено" : "" }
        }
    }
    SExample {
        title: "Form, .formStyle(.grouped): екран налаштувань"
        SForm {
            id: settings
            formStyle: "grouped"
            width: Math.min(parent.width, 620)
            SSection {
                header: "Загальне"
                footer: "Назву бачать інші пристрої в мережі."
                SLabeledContent { title: "Назва пристрою"; STextField { width: 220; title: "Назва пристрою"; text: "arch"; isRequired: true; reservesMessage: false } }
                SLabeledContent { title: "Запускати під час входу"; subtitle: "Вікно лишається схованим"; Foreign { name: "SToggle"; props: ({ isOn: true, toggleStyle: "switch", label: "Запускати під час входу" }) } }
                SLabeledContent { title: "Мова"; Foreign { name: "SPopUpButton"; props: ({ options: ["Українська", "English"], selection: "Українська" }) } }
            }
            SSection {
                header: "Вигляд"
                isCollapsible: true
                SLabeledContent { title: "Прозорість"; icon: "opacity"; Foreign { name: "SSlider"; props: ({ width: 180, value: 0.6 }) } }
                SLabeledContent { title: "Розмір шрифту"; icon: "format_size"; SComboBox { width: 90; title: "Розмір шрифту"; text: "13"; options: ["11", "12", "13", "14", "16"] } }
            }
            SSection {
                header: "Розклад"
                isCollapsible: true
                isExpanded: false
                SLabeledContent { title: "Темна тема з"; Foreign { name: "SDatePicker" } }
                SLabeledContent { title: "Нагадування"; STextField { width: 160; title: "Нагадування"; format: "integer"; value: 15; minimum: 1; maximum: 120; suffix: "хв"; reservesMessage: false } }
            }
            SSection {
                header: "Про систему"
                SLabeledContent { title: "Версія"; value: "1.4.2" }
                SLabeledContent { title: "Серійний номер"; value: "C02ZK1ABMD6R"; selectable: true }
                SLabeledContent { title: "Довідка"; SLink { anchors.verticalCenter: parent?.verticalCenter; text: "Відкрити посібник"; destination: "https://example.com"; openURL: () => true } }
            }
        }
    }
    SExample {
        title: "LabeledContent, Section поза формою"
        SLabeledContent { width: Math.min(parent.width, 360); title: "Памʼять"; subtitle: "Зайнято програмами"; value: "11,4 ГБ з 32 ГБ" }
        SLabeledContent { width: Math.min(parent.width, 360); title: "Диск"; icon: "hard_drive"; value: "418 ГБ вільно" }
    }
}
