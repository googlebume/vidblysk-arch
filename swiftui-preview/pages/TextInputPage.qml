import QtQuick
import "../kit"

SPage {
    id: page
    title: "Текст і поля"
    lead: "Пиши в полях, переходь клавішею Tab, натискай Enter і Escape, відкривай меню правою кнопкою."
    readonly property var uk: Qt.locale("uk_UA")
    readonly property string mono: Qt.fontFamilies().includes(Theme.monoFamily) ? Theme.monoFamily : "JetBrainsMono Nerd Font"
    readonly property date opened: new Date()
    readonly property string pangram: "Щурячий бугай із їжаком-харцизом в'ючись підписали ґешефт у єнах"
    readonly property string story: "Text показує один або кілька рядків, які не можна змінити. Коли місця мало, він переносить слова, а після останнього дозволеного рядка ставить три крапки. Кнопка в кінці показує решту. Вона є лише тоді, коли щось справді сховано, тому короткий текст лишається без неї."

    // Text
    SExample {
        title: "Text, .font(.largeTitle … .caption2)"
        Repeater {
            model: Object.keys(Theme.textStyles)
            Row {
                id: styleRow
                required property string modelData
                width: parent.width
                spacing: 12
                SText { width: 110; anchors.baseline: sample.baseline; text: "." + styleRow.modelData; style: "caption"; level: "secondary" }
                SText { id: sample; text: "Швидкий їжак"; style: styleRow.modelData }
                SText { anchors.baseline: sample.baseline; text: "Швидкий їжак"; style: styleRow.modelData; emphasized: true }
            }
        }
    }
    SExample {
        title: ".fontWeight(…), .fontDesign(…), .fontWidth(…)"
        Repeater {
            model: [["ultraLight", 200], ["light", 300], ["regular", 400], ["medium", 500], ["semibold", 600], ["bold", 700], ["heavy", 800], ["black", 900]]
            SState { id: heft; required property var modelData; caption: "." + modelData[0]; SText { text: "Київ"; style: "title2"; weight: heft.modelData[1] } }
        }
        Item { width: parent.width; height: 1 }
        Repeater {
            model: [["default", Theme.fontFamily, {}], ["rounded", "Google Sans Flex", { ROND: 100 }], ["serif", "Noto Serif", {}], ["monospaced", page.mono, {}]]
            SState { id: design; required property var modelData; caption: "." + modelData[0]; SText { text: "Design 0123"; style: "title2"; font.family: design.modelData[1]; font.variableAxes: design.modelData[2] } }
        }
        Item { width: parent.width; height: 1 }
        Repeater {
            model: [["compressed", 50], ["condensed", 75], ["standard", 100], ["expanded", 130]]
            SState { id: wide; required property var modelData; caption: "." + modelData[0]; SText { text: "Width"; style: "title2"; font.family: "Google Sans Flex"; font.variableAxes: ({ wdth: wide.modelData[1] }) } }
        }
    }
    SExample {
        title: ".bold, .italic, .underline, .strikethrough, .textCase, .kerning, .tracking, .baselineOffset, .textScale"
        SText { text: "bold"; weight: 700 }
        SText { text: "italic"; font.italic: true }
        SText { text: "underline"; font.underline: true }
        SText { text: "strikethrough"; font.strikeout: true }
        SText { text: "uppercase"; font.capitalization: Font.AllUppercase }
        SText { text: "tracking 2"; font.letterSpacing: 2 }
        SText { text: "kerning −0.6"; font.letterSpacing: -0.6 }
        SText { textFormat: Text.RichText; text: "H<sub>2</sub>O, м<sup>2</sup>" }
        SText { text: "1 111 111\n8 888 888"; }
        SText { text: "1 111 111\n8 888 888"; font.features: ({ tnum: 1 }) }
        SText { text: "← без і з .monospacedDigit()"; level: "secondary" }
    }
    SExample {
        title: "Text(AttributedString), Link у тексті"
        note: "Посилання відкриваються натисканням, але тут лише показують адресу."
        SText {
            width: parent.width
            wrapMode: Text.WordWrap
            textFormat: Text.StyledText
            text: `Рядок може мати <b>жирне</b>, <i>курсив</i>, <font color="${Theme.orange}">колір</font>, <s>закреслене</s> і <a href="https://developer.apple.com/documentation/swiftui/text">посилання на Text</a>. Кілька стилів <b><i>діють разом</i></b>.`
            onLinkActivated: url => links.text = "Відкрилося б: " + url
            HoverHandler { cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor }
        }
        SText { id: links; text: "Поки нічого не відкрито"; level: "secondary"; style: "callout" }
    }
    SExample {
        title: ".truncationMode(…), .lineLimit(…), .minimumScaleFactor(…), .allowsTightening(true)"
        Repeater {
            model: [["tail", Text.ElideRight], ["middle", Text.ElideMiddle], ["head", Text.ElideLeft]]
            SState { id: cut; required property var modelData; caption: "." + modelData[0]; SText { width: 190; text: page.pangram; elide: cut.modelData[1] } }
        }
        SState { caption: "minimumScaleFactor(0.6)"; SText { width: 190; height: 16 * Theme.textScale; text: "Цей рядок зменшився, щоб вміститися"; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.round(Theme.textSize("body") * 0.6); elide: Text.ElideRight; verticalAlignment: Text.AlignBottom } }
        SState {
            caption: "allowsTightening"
            SText {
                TextMetrics { id: loose; font.family: Theme.fontFamily; font.pixelSize: Theme.textSize("body"); text: tight.text }
                id: tight
                width: 190; text: "Літери тут стоять щільніше"; elide: Text.ElideRight
                font.letterSpacing: Math.max(-0.6, Math.min(0, (width - loose.advanceWidth) / text.length))
            }
        }
        SState { caption: "lineLimit(3) і «ще»"; SFieldExpandableText { width: 300; text: page.story } }
        SState { caption: "короткий: кнопки немає"; SFieldExpandableText { width: 200; text: "Тут усе видно." } }
    }
    SExample {
        title: ".multilineTextAlignment(…), .lineSpacing(…)"
        Repeater {
            model: [["leading", Text.AlignLeft, 1], ["center", Text.AlignHCenter, 1], ["trailing", Text.AlignRight, 1], ["lineSpacing(6)", Text.AlignLeft, 1.4]]
            SState { id: al; required property var modelData; caption: modelData[0]; SText { width: 150; text: "Три короткі рядки тексту, які переносяться самі"; wrapMode: Text.WordWrap; horizontalAlignment: al.modelData[1]; lineHeight: al.modelData[2] } }
        }
    }
    SExample {
        title: "Text(date, style:), Text(timerInterval:countsDown:)"
        note: "Оновлюються самі, доки видимі."
        SState { caption: ".date"; SFieldDateText { date: page.opened; dateStyle: "date"; dateLocale: page.uk } }
        SState { caption: ".time"; SFieldDateText { dateStyle: "time"; dateLocale: page.uk } }
        SState { caption: ".relative"; SFieldDateText { date: page.opened; dateStyle: "relative" } }
        SState { caption: ".offset"; SFieldDateText { date: new Date(page.opened.getTime() + 95 * 60000); dateStyle: "offset" } }
        SState { caption: ".timer"; SFieldDateText { date: page.opened; dateStyle: "timer" } }
        SState { caption: "countsDown: true"; SFieldDateText { until: new Date(page.opened.getTime() + 5 * 60000); countsDown: true; dateStyle: "timer" } }
    }
    SExample {
        id: redactedExample
        property bool loading: true
        title: ".redacted(reason: .placeholder), .unredacted()"
        SFieldRedacted {
            width: Math.min(parent.width, 380)
            isRedacted: redactedExample.loading

            Row {
                width: parent.width
                spacing: 12
                Rectangle { width: 44; height: 44; radius: 22; color: Theme.indigo; SIcon { anchors.centerIn: parent; name: "person"; filled: true; size: 26; color: "#ffffff" } }
                Column {
                    width: parent.width - 56
                    spacing: 3
                    SText { text: "Леся Українка"; style: "headline" }
                    SText { width: parent.width; text: "Поетеса, перекладачка, авторка «Лісової пісні» і багатьох листів."; wrapMode: Text.WordWrap; level: "secondary" }
                }
            }
        }
        SButton { text: redactedExample.loading ? "Дані прийшли" : "Завантажити ще раз"; onTriggered: redactedExample.loading = !redactedExample.loading }
    }
    SExample {
        title: ".textSelection(.enabled)"
        note: "Виділи мишею або з клавіатури, скопіюй Ctrl+C чи з меню правої кнопки."
        SFieldSelectableText { width: parent.width; text: "Серійний номер C02ZK1ABMD6R, адреса 192.168.1.24. Такий текст люди копіюють, тому його варто дати виділити." }
    }
    SExample {
        title: "Label, .labelStyle(…)"
        SState { caption: ".titleAndIcon"; SLabel { text: "Погода"; icon: "partly_cloudy_day" } }
        SState { caption: ".titleOnly"; SLabel { text: "Погода"; icon: "partly_cloudy_day"; labelStyle: "titleOnly" } }
        SState { caption: ".iconOnly"; SLabel { text: "Погода"; icon: "partly_cloudy_day"; labelStyle: "iconOnly" } }
        SState { caption: "підзаголовок"; SLabel { text: "Мережа"; icon: "wifi"; subtitle: "Підключено"; iconColor: Theme.accent } }
        SState { caption: ".font(.title2)"; SLabel { text: "Погода"; icon: "partly_cloudy_day"; style: "title2"; filled: true; iconColor: Theme.orange } }
        SState { caption: ".disabled(true)"; SLabel { text: "Погода"; icon: "partly_cloudy_day"; enabled: false } }
    }
    SExample {
        id: linkExample
        title: "Link, OpenURLAction"
        SLink { text: "Документація"; destination: "https://developer.apple.com/documentation/swiftui/link"; openURL: u => { linkExample.result = "Відкрилося б: " + u; return true; } }
        SLink { text: "З іконкою"; icon: "open_in_new"; destination: "https://example.com"; openURL: u => { linkExample.result = "Відкрилося б: " + u; return true; } }
        SLink { text: "Недоступне"; enabled: false }
    }

    // TextField
    SExample {
        title: "TextField, .textFieldStyle(…)"
        Repeater {
            model: [["automatic / roundedBorder", "roundedBorder", "automatic"], ["squareBorder", "squareBorder", "automatic"], ["plain", "plain", "automatic"], ["textInputBorderShape(.capsule)", "roundedBorder", "capsule"]]
            SState { id: fs; required property var modelData; caption: "." + modelData[0]; STextField { width: 200; title: "Імʼя"; textFieldStyle: fs.modelData[1]; borderShape: fs.modelData[2] } }
        }
    }
    SExample {
        title: "TextField, .controlSize(…)"
        Repeater { model: ["mini", "small", "regular", "large", "extraLarge"]; SState { id: sz; required property string modelData; caption: "." + modelData; STextField { width: 160; title: "Імʼя"; text: "Олена"; controlSize: sz.modelData; clearButton: true } } }
    }
    SExample {
        id: parts
        title: "prompt, prefix, suffix, clear, .submitLabel(…), .onSubmit { }"
        STextField { width: 210; title: "Сайт"; prompt: "example.com"; prefix: "https://" }
        STextField { width: 130; title: "Вага"; text: "72"; suffix: "кг"; alignment: Text.AlignRight }
        STextField { width: 210; title: "Пошта"; icon: "mail"; text: "olena@example.com"; clearButton: true }
        STextField { width: 230; title: "Повідомлення"; borderShape: "capsule"; submitLabel: "send"; submitButton: true; onSubmitted: { parts.result = "Надіслано: " + text; text = ""; } }
    }
    SExample {
        title: "TextField(axis: .vertical), .lineLimit(1...5)"
        note: "Росте разом із текстом, після пʼятого рядка прокручується. Enter надсилає, Shift+Enter починає рядок."
        STextField { width: Math.min(parent.width, 360); axis: "vertical"; title: "Коментар"; prompt: "Додай коментар" }
        STextField { width: Math.min(parent.width, 360); axis: "vertical"; title: "Опис"; lineLimit: [3, 6]; text: "Тут місце на три рядки є одразу." }
    }
    SExample {
        id: numbers
        title: "TextField(value:format:)"
        note: "Перевіряється після виходу з поля. Приймає і кому, і крапку."
        SState { caption: ".number"; STextField { id: num; width: 170; title: "Кількість"; format: "integer"; minimum: 1; maximum: 100; value: 12; numberLocale: page.uk; hint: "Від 1 до 100" } }
        SState { caption: ".currency(code: \"UAH\")"; STextField { id: money; width: 170; title: "Сума"; format: "currency"; minimum: 0; value: 12500.5; numberLocale: page.uk } }
        SState { caption: ".percent"; STextField { id: percent; width: 170; title: "Знижка"; format: "percent"; minimum: 0; maximum: 1; value: 0.15; numberLocale: page.uk } }
        result: `Значення: ${num.value}, ${money.value}, ${percent.value}`
    }
    SExample {
        title: "Стани"
        SState { caption: "порожнє"; STextField { width: 200; title: "Імʼя" } }
        SState { caption: "лише для читання"; STextField { width: 200; title: "Ключ"; text: "A1B2-C3D4"; readOnly: true } }
        SState { caption: ".disabled(true)"; STextField { width: 200; title: "Імʼя"; text: "Недоступне"; enabled: false } }
        SState { caption: "помилка (клацни: ще й фокус)"; STextField { width: 200; title: "Пошта"; text: "olena@"; error: "Після @ має бути домен" } }
        SState { caption: "перевірка після виходу"; STextField { width: 200; title: "Пошта"; prompt: "name@example.com"; validator: t => /^\S+@\S+\.\S+$/.test(t) ? "" : "Схоже, адреса неповна" } }
        SState { caption: "межа символів"; STextField { width: 200; title: "Нік"; text: "дуже_довгий_нік"; characterLimit: 12 } }
        SState {
            caption: "перевірка на сервері"
            STextField {
                id: login
                width: 200; title: "Логін"; prompt: "вільний, крім admin"; showsStatus: true; hint: "Зайнятий: admin"
                onTextChanged: { error = ""; valid = false; working = text.length > 2; if (working) server.restart(); else server.stop(); }
                Timer { id: server; interval: 1100; onTriggered: { login.working = false; if (login.text.toLowerCase() === "admin") login.error = "Цей логін зайнятий"; else login.valid = true; } }
            }
        }
    }
    SExample {
        title: "SecureField"
        note: "Око показує пароль. Увімкни Caps Lock і напиши літеру."
        SSecureField { width: 230; title: "Пароль"; hint: "Щонайменше 8 символів"; validator: t => t.length < 8 ? "Замало символів" : "" }
        SSecureField { width: 230; title: "Пароль"; text: "secret-word" }
        SSecureField { width: 180; title: "Пароль"; text: "secret"; enabled: false }
    }
    SExample {
        title: "TextEditor, .findNavigator(isPresented:)"
        note: "Ctrl+F шукає, Ctrl+Z скасовує також «замінити всі». Tab пише табуляцію, Shift+Tab виходить."
        STextEditor {
            id: editor
            width: parent.width; height: 130
            title: "Нотатка"
            prompt: "Почни писати…"
            text: "TextEditor тримає довгий текст. У ньому можна шукати слова, замінювати їх і скасовувати зміни.\n\nТекст, який довший за поле, прокручується, а смуга прокрутки зникає, коли текст стоїть на місці.\n\nСлово «текст» тут трапляється часто, тож його зручно шукати. Наступний абзац потрібен, щоб текст не вмістився.\n\nОстанній рядок."
        }
        SButton { text: "Знайти"; icon: "search"; onTriggered: editor.find() }
        SButton { text: "Скасувати"; icon: "undo"; intent: ""; enabled: editor.input.canUndo; onTriggered: editor.undo() }
        SButton { text: "Повторити"; icon: "redo"; enabled: editor.input.canRedo; onTriggered: editor.redo() }
    }
    SExample {
        title: "TextEditor: стани, мови справа наліво"
        SState { caption: "порожній, межа символів"; STextEditor { width: 270; height: 90; prompt: "Розкажи про себе"; characterLimit: 200 } }
        SState { caption: "арабська починається справа"; STextEditor { width: 270; height: 90; text: "مرحبا بالعالم. هذا نص يبدأ من اليمين." } }
        SState { caption: "лише для читання"; STextEditor { width: 270; height: 90; readOnly: true; text: "Цей текст можна виділити, але не змінити." } }
        SState { caption: ".disabled(true)"; STextEditor { width: 270; height: 90; enabled: false; text: "Недоступний" } }
    }
    SExample {
        id: combo
        title: "NSComboBox"
        note: "Напиши «Льв» і подивися на доповнення. Стрілка вниз відкриває список, власне значення теж можна."
        SState { caption: "звичайний"; SComboBox { width: 210; title: "Місто"; text: "Київ"; options: ["Київ", "Львів", "Луцьк", "Одеса", "Харків", "Дніпро", "Чернівці", "Ужгород", "Полтава", "Суми", "Рівне", "Тернопіль"]; onChosen: o => combo.result = "Вибрано: " + o } }
        SState { caption: ".small"; SComboBox { width: 130; title: "Розмір"; text: "13"; controlSize: "small"; options: ["9", "10", "11", "12", "13", "14", "18", "24"] } }
        SState { caption: ".disabled(true)"; SComboBox { width: 150; title: "Місто"; text: "Київ"; enabled: false } }
    }
    SExample {
        title: "NSTokenField"
        note: "Enter або кома робить токен. Стрілка вліво й Backspace вибирають, подвійне натискання повертає текст, токени можна перетягувати."
        STokenField {
            width: Math.min(parent.width, 460)
            title: "Кому"
            tokens: ["Олена Коваль", "Тарас", "Марія Бондар"]
            suggestions: ["Андрій Мельник", "Анна Шевченко", "Богдан", "Олег Ткач", "Оксана Лис"]
            hint: "Напиши «а» або «о», щоб побачити підказки"
        }
        STokenField { width: 260; title: "Теги"; prompt: "Додай тег"; validator: t => t.length > 12 ? "Тег до 12 символів" : ""; isRequired: true }
        STokenField { width: 200; title: "Теги"; tokens: ["робота"]; enabled: false }
    }
}
