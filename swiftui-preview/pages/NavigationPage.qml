import QtQuick
import "../kit"

SPage {
    id: page
    title: "Навігація"
    lead: "Вікна намальовані на сторінці. Тягни їх за правий нижній кут, щоб побачити, як колонки, вкладки й кнопки підлаштовуються."

    readonly property var folders: [
        { value: "inbox", text: "Вхідні", icon: "inbox", badge: 12 }, { value: "sent", text: "Надіслані", icon: "send" }, { value: "drafts", text: "Чернетки", icon: "draft", badge: 2 },
        { value: "archive", text: "Архів", icon: "archive", items: [{ value: "y25", text: "2025", icon: "folder" }, { value: "y24", text: "2024", icon: "folder" }] }
    ]
    readonly property var labels_: [{ value: "work", text: "Робота", icon: "label", tint: "orange" }, { value: "home", text: "Дім", icon: "label", tint: "green", badge: 1 }, { value: "old", text: "Недоступна", icon: "label", enabled: false }]
    readonly property var letters: [
        { id: 0, from: "Олена Бондар", subject: "План на січень", text: "Надсилаю чернетку плану. Подивись, будь ласка, на другий розділ: там змінилися дати й відповідальні." },
        { id: 1, from: "Тарас Гнатюк", subject: "Фото з гір", text: "Нарешті розібрав знімки. Найкращі відклав окремо, решту скину посиланням." },
        { id: 2, from: "Бібліотека", subject: "Книга чекає на тебе", text: "Замовлену книгу можна забрати до п’ятниці на першому поверсі." },
        { id: 3, from: "Марія Коваль", subject: "Зустріч у четвер", text: "Перенесімо на одинадцяту? Зала вільна до обіду." },
        { id: 4, from: "Поштова служба", subject: "Посилка в дорозі", text: "Орієнтовна дата доставки: завтра з 10 до 14." }
    ]
    function folderName(value: string): string { for (const f of folders.concat(labels_)) { if (f.value === value) return f.text; for (const s of f.items ?? []) if (s.value === value) return s.text; } return ""; }

    SExample {
        title: "NavigationSplitView(sidebar:content:detail:)"
        note: "Бокова панель зі скла лежить над вмістом. Тягни її край; далі за межу вона згортається, подвійне натискання повертає типову ширину. У вузькому вікні панель виїжджає поверх, у дуже вузькому колонки стають стосом."
        Column {
            width: parent.width; spacing: 14
            Flow {
                width: parent.width; spacing: 10
                SPicker { text: "Видимість"; labelsHidden: page.width < 700 * Theme.textScale; pickerStyle: "segmented"; options: [{ text: ".all", tag: "all" }, { text: ".doubleColumn", tag: "doubleColumn" }, { text: ".detailOnly", tag: "detailOnly" }]
                    selection: "all"; Binding on selection { value: split.columnVisibility } onPicked: tag => split.columnVisibility = tag }
                SPicker { text: "Рядки"; pickerStyle: "segmented"; options: [{ text: "small", tag: "small" }, { text: "medium", tag: "medium" }, { text: "large", tag: "large" }]; selection: "medium"; onPicked: tag => mail.rows = tag }
                SToggle { text: ".prominentDetail"; toggleStyle: "checkbox"; onToggled: value => split.navigationSplitViewStyle = value ? "prominentDetail" : "balanced" }
            }
            SWindowFrame {
                id: mail
                property string rows: "medium"
                property string folder: "inbox"
                property int letter: 0
                defaultWidth: 860; defaultHeight: 430
                minimumWidth: 300; minimumHeight: 260
                title: page.folderName(folder)
                barInset: split.barInset
                toolbar: SToolbar {
                    title: page.folderName(mail.folder)
                    subtitle: "12 листів"
                    SToolbarItem { icon: "reply"; text: "Відповісти"; intent: "info"; group: "answer"; onTriggered: page.said = text }
                    SToolbarItem { icon: "forward"; text: "Переслати"; intent: "info"; group: "answer"; onTriggered: page.said = text }
                    SToolbarSpacer {}
                    SToolbarItem { icon: "archive"; text: "Архівувати"; intent: "change"; onTriggered: page.said = text }
                    SToolbarItem { icon: "delete"; text: "Видалити"; intent: "destructive"; onTriggered: page.said = text }
                    SToolbarItem { icon: "edit_square"; text: "Новий лист"; intent: "create"; placement: "primaryAction"; visibilityPriority: "high"; group: "new"; onTriggered: page.said = text }
                }
                SNavigationSplitView {
                    id: split
                    anchors.fill: parent
                    topInset: mail.topInset
                    buttonsEnd: mail.buttonsEnd
                    columnVisibility: "all"
                    sidebar: SSidebar {
                        topInset: mail.topInset - 8
                        searchable: true
                        sidebarRowSize: mail.rows
                        selection: mail.folder
                        sections: [{ title: "Поштові скриньки", items: page.folders }, { title: "Мітки", items: page.labels_, actions: [{ icon: "add", text: "Додати мітку", action: () => page.said = "Нова мітка" }] }]
                        contextMenu: item => [{ text: "Позначити прочитаним", icon: "mark_email_read" }, { text: "Перейменувати…" }, "-", { text: "Видалити", role: "destructive", icon: "delete" }]
                        onChosen: value => { mail.folder = value; split.show("content"); }
                    }
                    content: SScrollView {
                        safeAreaTop: mail.topInset
                        contentMargins: ({ top: 4, bottom: 8 })
                        Column {
                            x: 6; width: parent.width - 12
                            Repeater {
                                model: page.letters
                                SNavigationLink { required property var modelData; text: modelData.from; subtitle: modelData.subject; current: !split.compact && mail.letter === modelData.id; onClicked: { mail.letter = modelData.id; split.show("detail"); } }
                            }
                        }
                    }
                    detail: SScrollView {
                        id: reader
                        readonly property var letter: page.letters[mail.letter]
                        safeAreaTop: mail.topInset
                        contentMargins: ({ top: 10, bottom: 20 })
                        Column {
                            x: 20; width: parent.width - 40; spacing: 10
                            SText { text: reader.letter.subject; style: "title"; emphasized: true; width: parent.width; wrapMode: Text.WordWrap }
                            SText { text: reader.letter.from; level: "secondary" }
                            Rectangle { width: parent.width; height: 1; color: Theme.separator }
                            SText { text: (reader.letter.text + "\n\n").repeat(5); width: parent.width; wrapMode: Text.WordWrap; lineHeight: 1.25 }
                        }
                    }
                }
            }
        }
        result: page.said ? "Натиснуто: " + page.said : ""
    }
    property string said

    SExample {
        title: "NavigationStack(path:), navigationDestination(for:)"
        note: "Назад: кнопка, ⌘[, рух двома пальцями або від лівого краю. Рух можна передумати посередині. Довге натискання на «Назад» показує пройдені сторінки."
        Row {
            width: parent.width; spacing: 18
            SWindowFrame {
                id: places
                defaultWidth: 400; defaultHeight: 420; minimumWidth: 260; maximumWidth: parent.width; minimumHeight: 240
                title: "Місця"
                background: Theme.windowBg
                SNavigationStack {
                    id: stack
                    anchors.fill: parent
                    safeAreaTop: places.topInset
                    background: Theme.windowBg
                    actions: [{ icon: "more_horiz", text: "Більше", action: () => page.said = "Більше" }]
                    rootPage: SNavigationPage {
                        title: "Україна"
                        subtitle: "5 областей"
                        Repeater { model: ["Львівська", "Київська", "Одеська", "Закарпатська", "Полтавська"]; SNavigationLink { required property string modelData; stack: stack; value: modelData; text: modelData + " область"; icon: "map" } }
                    }
                    destination: SNavigationPage {
                        id: place
                        title: String(value ?? "")
                        titleDisplayMode: stack?.path.length > 2 ? "large" : "inline"
                        Rectangle {
                            width: parent.width; height: 120; radius: Theme.radius.card
                            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.teal } GradientStop { position: 1; color: Theme.indigo } }
                            SIcon { anchors.centerIn: parent; name: "landscape"; size: 52; filled: true; color: Theme.knob }
                        }
                        SText { text: "Рівень " + (place.stack?.path.length ?? 0); level: "secondary" }
                        Repeater { model: ["Місто", "Парк", "Музей", "Озеро", "Ринок", "Замок"]; SNavigationLink { required property string modelData; stack: place.stack; value: modelData + " " + ((place.stack?.path.length ?? 0) + 1); text: modelData; icon: "location_on" } }
                    }
                }
            }
            Column {
                visible: parent.width > 418 + 165 * Theme.textScale
                width: parent.width - 418; spacing: 10
                SText { text: "path"; emphasized: true }
                SText { text: stack.path.length ? "[" + stack.path.join(", ") + "]" : "[ ]"; width: parent.width; wrapMode: Text.Wrap; font.family: Theme.monoFamily; level: "secondary" }
                SButton { text: "Одразу на три рівні"; onTriggered: stack.path = ["Львівська", "Місто 2", "Замок 3"] }
                SButton { text: "popToRoot"; enabled: stack.path.length > 0; onTriggered: stack.popToRoot() }
            }
        }
    }

    SExample {
        title: ".toolbar { ToolbarItem, ToolbarSpacer, … }"
        note: "Сусідні кнопки мають спільне скло. Коли вікно вужчає, менш важливі йдуть у меню «»». Праве натискання на панель: вигляд підписів і налаштування перетягуванням."
        Column {
            width: parent.width; spacing: 14
            Flow {
                width: parent.width; spacing: 10
                SPicker { text: "Підписи"; labelsHidden: page.width < 700 * Theme.textScale; pickerStyle: "segmented"; options: [{ text: "iconOnly", tag: "iconOnly" }, { text: "titleAndIcon", tag: "titleAndIcon" }, { text: "titleOnly", tag: "titleOnly" }]
                    selection: "iconOnly"; Binding on selection { value: bar.toolbarLabelStyle } onPicked: tag => bar.toolbarLabelStyle = tag }
                SButton { text: "Налаштувати панель…"; onTriggered: bar.customizing = true }
                SToggle { text: "toolbarBackground"; toggleStyle: "checkbox"; onToggled: value => bar.backgroundVisible = value }
                SToggle { text: "Край .hard"; toggleStyle: "checkbox"; onToggled: value => text_.scrollEdgeEffectStyle = value ? "hard" : "soft" }
            }
            SWindowFrame {
                id: editor
                property bool bold: true
                property bool italic: false
                defaultWidth: 860; defaultHeight: 330; minimumWidth: 320; minimumHeight: 200
                title: "Нотатка"
                documentEdited: true
                toolbar: SToolbar {
                    id: bar
                    property string file: "Нотатка"
                    title: file; subtitle: "Змінено"; proxyIcon: "description"
                    renamable: true; onRenamed: name => file = name
                    customizable: true
                    paletteParent: editor.scene
                    titleMenu: [{ text: "Перейменувати…", icon: "edit", action: () => bar.startRename() }, { text: "Дублювати", icon: "content_copy" }, { text: "Перемістити…", icon: "drive_file_move" }]
                    SToolbarItem { icon: "chevron_left"; text: "Назад"; placement: "navigation"; customizationBehavior: "disabled"; onTriggered: page.edited = text }
                    SToolbarItem { icon: "chevron_right"; text: "Вперед"; placement: "navigation"; enabled: false; customizationBehavior: "disabled" }
                    SToolbarItem { icon: "format_bold"; text: "Жирний"; group: "font"; toggled: editor.bold; onTriggered: editor.bold = !editor.bold }
                    SToolbarItem { icon: "format_italic"; text: "Курсив"; group: "font"; toggled: editor.italic; onTriggered: editor.italic = !editor.italic }
                    SToolbarSpacer {}
                    SToolbarItem { icon: "format_align_left"; text: "Вирівняти"; group: "par"; menu: [{ text: "Ліворуч", icon: "format_align_left", checked: true }, { text: "По центру", icon: "format_align_center" }] }
                    SToolbarItem { icon: "image"; text: "Зображення"; group: "par"; onTriggered: page.edited = text }
                    SToolbarItem { icon: "table"; text: "Таблиця"; group: "par"; visibilityPriority: "low"; onTriggered: page.edited = text }
                    SToolbarItem { icon: "print"; text: "Друк"; shownByDefault: false; onTriggered: page.edited = text }
                    SToolbarItem { icon: "comment"; text: "Коментарі"; badge: "3"; group: "talk"; customizationBehavior: "reorderable"; onTriggered: page.edited = text }
                    SToolbarItem { itemId: "search"; text: "Пошук"; placement: "search"; searchMinimized: true }
                    SToolbarItem { text: "Готово"; icon: "check"; placement: "confirmationAction"; onTriggered: page.edited = text }
                }
                SScrollView {
                    id: text_
                    anchors.fill: parent
                    safeAreaTop: editor.topInset
                    contentMargins: ({ top: 8, bottom: 20 })
                    Column {
                        x: 26; width: parent.width - 52; spacing: 10
                        Repeater { model: 9; Rectangle { required property int index; width: parent.width; height: 74; radius: Theme.radius.card; color: Theme.system(["blue", "teal", "green", "yellow", "orange", "pink", "purple", "indigo", "mint"][index]); opacity: 0.85
                            SText { x: 14; y: 12; text: "Абзац " + (parent.index + 1); style: "title3"; emphasized: editor.bold; font.italic: editor.italic; color: Theme.onColor(parent.color) } } }
                    }
                }
            }
        }
        result: page.edited ? "Натиснуто: " + page.edited : ""
    }
    property string edited

    SExample {
        title: ".tabViewStyle(.automatic)"
        note: "Плашка ковзає до вибраної вкладки, її можна взяти й перетягнути. Клавіші: ← →, Home, End, ⌃Tab."
        STabView {
            id: tabs
            width: parent.width; height: 210
            STab { title: "Огляд"; icon: "space_dashboard"; Demo { tone: "blue"; caption: "Огляд" } }
            STab { title: "Повідомлення"; icon: "chat_bubble"; badge: "4"; Demo { tone: "green"; caption: "Повідомлення" } }
            STab { title: "Файли"; icon: "folder"; Demo { tone: "orange"; caption: "Файли" } }
            STab { title: "Закрита"; icon: "lock"; enabled: false }
        }
    }
    SExample {
        title: ".tabViewStyle(.grouped)"
        STabView {
            width: parent.width; height: 170
            tabViewStyle: "grouped"
            STab { title: "Загальні"; Column { anchors.centerIn: parent; spacing: 10; SToggle { text: "Відкривати під час входу"; toggleStyle: "checkbox"; isOn: true } SToggle { text: "Показувати в рядку меню"; toggleStyle: "checkbox" } } }
            STab { title: "Вигляд"; SText { anchors.centerIn: parent; text: "Тема, акцент, розмір тексту"; level: "secondary" } }
            STab { title: "Додатково"; SText { anchors.centerIn: parent; text: "Для тих, хто знає навіщо"; level: "secondary" } }
        }
    }
    SExample {
        title: ".tabViewStyle(.sidebarAdaptable), TabSection"
        note: "Та сама навігація боковою панеллю або вкладками. Кнопка в кутку перемикає, вузьке вікно перемикає саме."
        SWindowFrame {
            id: music
            defaultWidth: 720; defaultHeight: 340; minimumWidth: 320; minimumHeight: 220
            title: "Музика"
            STabView {
                anchors.fill: parent; anchors.topMargin: music.topInset
                tabViewStyle: "sidebarAdaptable"
                sidebarFooter: SText { text: "Синхронізовано щойно"; style: "caption"; level: "tertiary"; padding: 16 }
                STab { title: "Головна"; icon: "home"; Demo { tone: "pink"; caption: "Головна" } }
                STab { title: "Нове"; icon: "new_releases"; badge: "2"; Demo { tone: "purple"; caption: "Нове" } }
                STab { title: "Альбоми"; icon: "album"; section: "Медіатека"; Demo { tone: "indigo"; caption: "Альбоми" } }
                STab { title: "Виконавці"; icon: "mic"; section: "Медіатека"; Demo { tone: "teal"; caption: "Виконавці" } }
                STab { title: "Пошук"; icon: "search"; tabRole: "search"; Demo { tone: "gray"; caption: "Пошук" } }
            }
        }
    }
    SExample {
        title: ".tabViewStyle(.page), .indexViewStyle(…)"
        note: "Тягни сторінку мишею, пальцем або двома пальцями. Крапки: натискання збоку, протягування, ← →."
        STabView {
            width: Math.min(parent.width, 460); height: 220
            tabViewStyle: "page"; indexBackground: "prominent"
            Repeater { model: ["teal", "indigo", "pink", "orange"]; STab { id: sheet; required property string modelData; required property int index; title: "Сторінка " + (index + 1)
                Rectangle { anchors.fill: parent; radius: Theme.radius.card; color: Theme.system(sheet.modelData); SText { anchors.centerIn: parent; text: sheet.title; style: "largeTitle"; emphasized: true; color: Theme.onColor(parent.color) } } } }
        }
        Column {
            spacing: 14
            SState { caption: "automatic"; SPageControl { count: 5; currentPage: 1; onPicked: p => currentPage = p } }
            SState { caption: "prominent"; SPageControl { count: 5; currentPage: 2; backgroundStyle: "prominent"; onPicked: p => currentPage = p } }
            SState { caption: "20 сторінок, своя іконка"; SPageControl { count: 20; currentPage: 6; icons: ({ 0: "near_me" }); backgroundStyle: "prominent"; onPicked: p => currentPage = p } }
            SState { caption: "disabled"; SPageControl { count: 4; enabled: false } }
        }
    }
    SExample {
        title: "Вкладки документів"
        note: "Перетягни, щоб змінити порядок. Хрестик зліва, середня кнопка миші або ⌘W закриває. Поки вказівник над смугою, ширина не змінюється."
        SWindowFrame {
            id: docs
            defaultWidth: 780; defaultHeight: 230; minimumWidth: 300; minimumHeight: 160
            title: files.count > strip.current ? files.get(strip.current).title : ""
            ListModel { id: files
                ListElement { title: "Угода"; icon: "description"; edited: false }
                ListElement { title: "Кошторис на рік"; icon: "table_chart"; edited: true }
                ListElement { title: "Ескіз"; icon: "draw"; edited: false } }
            STabStrip { id: strip; x: 8; y: docs.topInset; width: parent.width - 16; model: files; onAddRequested: { files.append({ title: "Без назви " + (files.count + 1), icon: "description", edited: false }); current = files.count - 1; } }
            SText { anchors.centerIn: parent; anchors.verticalCenterOffset: 26; text: docs.title; style: "title"; level: "secondary" }
        }
    }
    SExample {
        title: ".inspector(isPresented:), .inspectorColumnWidth"
        note: "Колонка праворуч, ширину можна тягнути. У вузькому вікні стає аркушем знизу."
        SWindowFrame {
            id: draw
            defaultWidth: 720; defaultHeight: 330; minimumWidth: 300; minimumHeight: 240
            title: "Плакат"
            toolbar: SToolbar {
                title: "Плакат"
                SToolbarItem { icon: "ios_share"; text: "Поділитися" }
                SToolbarSpacer {}
                SToolbarItem { icon: "tune"; text: "Інспектор"; toggled: inspect.isPresented; visibilityPriority: "high"; onTriggered: inspect.isPresented = !inspect.isPresented }
            }
            SInspector {
                id: inspect
                anchors.fill: parent
                topInset: draw.topInset
                inspector: Column {
                    padding: 16; spacing: 12
                    SText { text: "Кут"; emphasized: true }
                    SSlider { width: parent.width - 32; from: -45; to: 45; value: figure.turn; onEdited: value => figure.turn = value }
                    SText { text: "Заокруглення"; emphasized: true }
                    SSlider { width: parent.width - 32; from: 0; to: 60; value: figure.radius; onEdited: value => figure.radius = value }
                }
                Rectangle { id: figure; property real turn: 12; anchors.centerIn: parent; anchors.verticalCenterOffset: 20; width: 130; height: 130; radius: 28; rotation: turn; gradient: Gradient { GradientStop { position: 0; color: Theme.orange } GradientStop { position: 1; color: Theme.pink } } }
            }
        }
    }
    SExample {
        title: "WindowGroup, Window, UtilityWindow, .windowStyle(…)"
        note: "Натисни вікно, щоб воно стало активним. Тягни за заголовок, міняй розмір, закривай; кнопки під столом відкривають знову."
        padding2: 0
        Rectangle {
            id: desk
            property int top_: 3
            property string front: "main"
            width: parent.width; height: 420
            clip: true
            radius: Theme.radius.card
            gradient: Gradient { GradientStop { position: 0; color: Theme.mix(Theme.indigo, Theme.windowBg, 0.45) } GradientStop { position: 1; color: Theme.mix(Theme.teal, Theme.windowBg, 0.55) } }
            component Mock: SWindowFrame {
                id: mock
                property string key
                property bool shown: true
                movable: true
                active: desk.front === key
                maximumHeight: desk.height - 20
                visible: opacity > 0; enabled: shown
                opacity: shown ? 1 : 0
                scale: shown || Theme.reduceMotion ? 1 : 0.92
                Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } }
                Behavior on scale { SSpring { response: 0.3; epsilon: 0.001 } }
                function raise(): void { desk.front = key; z = ++desk.top_; }
                onActivated: raise()
                onCloseRequested: shown = false
                onMinimizeRequested: shown = false
            }
            Mock { id: w1; key: "main"; x: 26; y: 30; z: 3; defaultWidth: 320; defaultHeight: 200; title: "Звіт"; proxyIcon: "description"; documentEdited: true
                SText { anchors.centerIn: parent; text: "WindowGroup"; level: "secondary" } }
            Mock { id: w2; key: "about"; x: Math.max(60, desk.width - 330); y: 70; z: 2; defaultWidth: 270; defaultHeight: 170; resizable: false; canMinimize: false; title: "Про програму"
                Column { anchors.centerIn: parent; spacing: 4; SText { text: ".windowResizability(.contentSize)"; style: "subheadline"; level: "secondary" } SText { text: ".windowMinimizeBehavior(.disabled)"; style: "subheadline"; level: "secondary" } } }
            Mock { id: w3; key: "tools"; x: 230; y: 210; z: 1; windowStyle: "utility"; defaultWidth: 190; defaultHeight: 130; title: "Кольори"
                Grid { anchors.centerIn: parent; anchors.verticalCenterOffset: 10; columns: 6; spacing: 5; Repeater { model: ["red", "orange", "yellow", "green", "mint", "teal", "cyan", "blue", "indigo", "purple", "pink", "brown"]; Rectangle { required property string modelData; width: 20; height: 20; radius: 5; color: Theme.system(modelData) } } } }
            Mock { id: w4; key: "clean"; x: Math.max(40, desk.width - 280); y: 262; z: 1; windowStyle: "hiddenTitleBar"; defaultWidth: 240; defaultHeight: 120; minimumWidth: 200; title: "Плеєр"; background: Theme.groupedBg
                SText { anchors.centerIn: parent; text: ".hiddenTitleBar"; level: "secondary" } }
        }
        Flow {
            width: parent.width; spacing: 8; padding: 12
            Repeater { model: [w1, w2, w3, w4]; SButton { required property var modelData; text: modelData.title; icon: modelData.shown ? "check" : "open_in_new"; onTriggered: { modelData.shown = true; modelData.raise(); } } }
        }
    }

    component Demo: Rectangle {
        property string tone
        property string caption
        anchors.fill: parent
        color: Theme.mix(Theme.contentBg, Theme.system(tone), 0.22)
        SText { anchors.centerIn: parent; anchors.verticalCenterOffset: 16; text: parent.caption; style: "title"; emphasized: true }
    }
}
