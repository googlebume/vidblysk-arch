import QtQuick
import "../kit"

SPage {
    id: page
    title: "Table, Outline"
    lead: "Дані в колонках, дерева, шлях і сітка."
    readonly property bool narrow: width < 860
    readonly property var tree: [
        { id: "docs", title: "Документи", icon: "folder", children: [
            { id: "work", title: "Робота", icon: "folder", children: [{ id: "plan", title: "План.pdf", icon: "picture_as_pdf", size: 320 }, { id: "budget", title: "Кошторис.xlsx", icon: "table", size: 88 }] },
            { id: "home", title: "Дім", icon: "folder", children: [{ id: "bill", title: "Рахунки.pdf", icon: "picture_as_pdf", size: 64 }] },
            { id: "cv", title: "Резюме.docx", icon: "description", size: 42 }] },
        { id: "pics", title: "Зображення", icon: "folder", children: [
            { id: "trip", title: "Подорож", icon: "folder", children: [{ id: "sea", title: "Море.jpg", icon: "image", size: 2400 }, { id: "hills", title: "Гори.jpg", icon: "image", size: 3100 }] },
            { id: "none", title: "Порожня тека", icon: "folder", children: [] }] },
        { id: "readme", title: "Прочитай мене.txt", icon: "article", size: 2 }
    ]
    readonly property var kinds: ["PDF", "Таблиця", "Зображення", "Текст"]
    readonly property var glyphs: ["picture_as_pdf", "table", "image", "article"]
    function day(n: int): string { return String(n % 28 + 1).padStart(2, "0") + "." + String(n % 12 + 1).padStart(2, "0") + ".2026"; }

    SExample {
        title: "Table(selection:, sortOrder:)"
        note: "Клацни заголовок, щоб сортувати; Shift додає другий ключ. Тягни заголовок або межу колонки, двічі клацни межу. Права кнопка на заголовку відкриває меню. Подвійне клацання по назві чи розміру редагує."
        STable {
            id: files
            objectName: "files"
            width: parent.width; height: 300
            tableStyle: "bordered"
            selectionMode: "multiple"
            property string last: ""
            columns: [
                { id: "name", title: "Назва", width: 230, editable: true, hideable: false, icon: r => page.glyphs[page.kinds.indexOf(r.kind)], validate: t => t.trim() === "" ? "Потрібна назва" : "" },
                { id: "kind", title: "Тип", width: 120 },
                { id: "size", title: "Розмір, КБ", width: 110, alignment: "trailing", editable: true },
                { id: "date", title: "Змінено", width: 120, alignment: "center", compare: (a, b) => a.stamp - b.stamp },
                { id: "owner", title: "Власник", width: 150 },
                { id: "path", title: "Шлях", width: 240, mono: true }
            ]
            rows: Array.from({ length: 200 }, (_, i) => ({ id: "f" + i, name: ["Звіт", "Кошторис", "Знімок", "Нотатка"][i % 4] + " " + (i + 1), kind: page.kinds[i % 4], size: (i * 137) % 4000 + 12, date: page.day(i * 5), stamp: (i * 5 % 12) * 100 + i * 5 % 28, owner: ["Оксана", "Тарас", "Марко"][i % 3], path: "/home/data/" + (i % 7) + "/" + i }))
            sortOrder: [{ column: "kind", order: "forward" }, { column: "size", order: "reverse" }]
            onEdited: (id, column, value) => last = `${column}: ${value}`
            totals: ({ name: "Разом", size: String(rows.reduce((s, r) => s + r.size, 0)) })
            footer: `${selection.length} з ${count} вибрано`
        }
        SControlGroup { // Under a table, as in the settings of macOS. The symbols tell the color of the press
            controlSize: "small"
            items: [{ icon: "add", action: () => { const id = "new" + Date.now(); files.rows = [{ id: id, name: "Новий документ", kind: page.kinds[0], size: 0, date: page.day(0), stamp: 0, owner: "Оксана", path: "/home/data" }].concat(files.rows); files.selection = [id]; } },
                { icon: "remove", enabled: files.selection.length > 0, action: () => { files.rows = files.rows.filter(row => !files.selection.includes(row.id)); files.selection = []; } }]
        }
        result: files.last
    }
    SExample {
        title: "DisclosureTableRow, .tableColumnHeaders(.hidden)"
        SState {
            caption: "рядки з вкладеними"
            STable {
                objectName: "treeTable"
                width: page.narrow ? 480 : 540; height: 210
                columns: [{ id: "title", title: "Назва", width: 270, icon: r => r.icon }, { id: "size", title: "Розмір", width: 100, alignment: "trailing", text: r => r.size ? r.size + " КБ" : "—" }, { id: "count", title: "Об'єктів", width: 90, alignment: "trailing", text: r => r.children ? String(r.children.length) : "" }]
                rows: page.tree
                expanded: ["docs", "work"]
                sortOrder: [{ column: "title", order: "forward" }]
            }
        }
        SState {
            caption: "без заголовків і смуг"
            STable { width: 300; height: 210; columnHeadersVisible: false; alternatingRowBackgrounds: false; columns: [{ id: "k", title: "Поле", width: 120 }, { id: "v", title: "Значення", width: 150 }]; rows: [["Модель", "ThinkPad"], ["Пам'ять", "32 ГБ"], ["Диск", "1 ТБ"], ["Екран", "14 дюймів"]].map((r, i) => ({ id: "k" + i, k: r[0], v: r[1] })); selection: ["k1"] }
        }
        SState {
            caption: "порожня"
            STable { width: 300; height: 190; tableStyle: "bordered"; columns: [{ id: "a", title: "Назва", width: 150 }, { id: "b", title: "Дата", width: 100 }]; placeholder: Component { SContentUnavailable { title: "Немає файлів"; icon: "folder_off" } } }
        }
        SState { caption: ".disabled(true)"; STable { width: 300; height: 190; enabled: false; tableStyle: "bordered"; columns: [{ id: "a", title: "Назва", width: 150 }, { id: "b", title: "Дата", width: 100 }]; rows: [{ id: "1", a: "Архів", b: "12.03" }, { id: "2", a: "Копія", b: "14.03" }]; selection: ["2"] } }
    }
    SExample {
        title: "OutlineGroup, DisclosureGroup"
        note: "Вправо відкриває, вліво закриває, з Alt усі рівні. Alt і клацання по трикутнику робить те саме."
        SState { caption: "OutlineGroup(tree, children: \\.children)"; SOutlineGroup { objectName: "outline"; width: 300; items: page.tree; expanded: ["docs"]; label: "Файли" } }
        SState {
            caption: "DisclosureGroup"
            Column {
                width: 300
                SDisclosureGroup {
                    objectName: "group"
                    label: "Додаткові параметри"; isExpanded: true
                    SText { text: "Формат: PDF" }
                    SDisclosureGroup { label: "Стиснення"; SText { text: "Якість: висока" } SDisclosureGroup { label: "Кольори"; SText { text: "Профіль: sRGB" } } }
                    SButton { text: "Скинути"; controlSize: "small" }
                }
                SDisclosureGroup { label: "З іконкою"; icon: "settings"; SText { text: "Вміст" } }
                SDisclosureGroup { label: "Вимкнена"; enabled: false }
                Item { width: 1; height: 8 }
                SDisclosureGroup { label: "disclosureGroupStyle: card"; disclosureGroupStyle: "card"; SText { width: 260; wrapMode: Text.WordWrap; level: "secondary"; text: "Трикутник справа, мітка жирна." } }
            }
        }
    }
    SExample {
        title: "Колонки, як у Finder"
        note: "Стрілки ведуть у глибину й назад. Межу колонки можна тягнути, з Alt змінюються всі."
        SColumnBrowser {
            id: browser
            objectName: "browser"
            width: parent.width; height: 240
            items: page.tree
            label: "Файли"
            selectionPath: ["docs", "work", "plan"]
            preview: Component {
                Item {
                    required property var browser
                    anchors.fill: parent
                    Column {
                        anchors.centerIn: parent; spacing: 6; width: parent.width - 16
                        SIcon { anchors.horizontalCenter: parent.horizontalCenter; name: browser.selectedItem?.icon ?? ""; size: 56; filled: true; color: Theme.accent }
                        SText { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: browser.selectedItem?.title ?? ""; emphasized: true; elide: Text.ElideMiddle }
                        SText { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: (browser.selectedItem?.size ?? 0) + " КБ"; style: "subheadline"; level: "secondary" }
                    }
                }
            }
        }
        SPathControl {
            width: parent.width
            path: { const list = [{ id: "", title: "Диск", icon: "hard_drive", tint: Theme.gray }]; let rows = page.tree; for (const id of browser.selectionPath) { const r = rows.find(x => x.id === id); if (!r) break; list.push(r); rows = r.children ?? []; } return list; }
            onActivated: i => browser.selectionPath = browser.selectionPath.slice(0, i)
        }
    }
    SExample {
        id: paths
        title: "NSPathControl"
        note: "Коли тісно, середні назви ховаються; вказівник показує назву."
        readonly property var where: [["Диск", "hard_drive"], ["home", "home"], ["Проєкти", "folder"], ["Галерея компонентів", "folder"], ["Сторінки", "folder"], ["Таблиці та списки", "folder"], ["Довга назва файлу з таблицями.qml", "description"]].map((p, i) => ({ id: String(i), title: p[0], icon: p[1] }))
        property int hit: -1
        Repeater {
            model: [820, 480, 330, 200]
            SPathControl { required property int modelData; objectName: "path" + modelData; width: Math.min(modelData, parent.width); bordered: true; path: paths.where; onActivated: i => paths.hit = i }
        }
        SState { caption: "pathStyle: popUp"; SPathControl { objectName: "pathPop"; pathStyle: "popUp"; width: 220; path: paths.where; onActivated: i => paths.hit = i } }
        SState { caption: "controlSize: small"; SPathControl { controlSize: "small"; path: paths.where.slice(0, 3) } }
        SState { caption: ".disabled(true)"; SPathControl { enabled: false; path: paths.where.slice(0, 3) } }
        result: hit >= 0 ? `Обрано: ${where[hit].title}` : ""
    }
    SExample {
        title: "LazyVGrid із вибором"
        note: "Почни тягнути з порожнього місця, щоб обвести плитки. Стрілки ходять у двох напрямках."
        SCollectionGrid {
            id: grid
            objectName: "grid"
            width: parent.width; height: 270
            label: "Файли"
            items: Array.from({ length: 48 }, (_, i) => ({ id: "g" + i, title: ["Знімок", "Відео", "Пісня", "Тека"][i % 4] + " " + (i + 1), icon: ["image", "movie", "music_note", "folder"][i % 4], tint: [Theme.teal, Theme.purple, Theme.pink, Theme.blue][i % 4], disabled: i === 5 }))
            selection: ["g1", "g2"]
            onDeleteRequested: ids => { items = items.filter(i => !ids.includes(i.id)); selection = []; }
        }
        result: `Вибрано: ${grid.selection.length}`
    }
    SExample {
        title: "ContentUnavailableView"
        readonly property real cell: page.narrow ? (page.width - 56 - 36 - 14) / 2 : (Math.min(page.width - 56, 980) - 36 - 28) / 3
        id: empties
        SContentUnavailable { width: empties.cell; title: "Немає листів"; icon: "mail"; description: "Нові листи з'являться тут." }
        SContentUnavailable { width: empties.cell; variant: "search"; searchText: "акварель" }
        SContentUnavailable { width: empties.cell; variant: "search" }
        SContentUnavailable { width: empties.cell; title: "Немає з'єднання"; icon: "wifi_off"; description: "Перевір мережу і спробуй ще раз."; SButton { text: "Повторити"; buttonStyle: "borderedProminent" } SButton { text: "Налаштування" } }
        SContentUnavailable { width: empties.cell; title: "Лише назва" }
        SContentUnavailable { width: empties.cell; height: 130; title: "Мало місця"; icon: "compress"; description: "Менша іконка й назва." }
    }
    SExample {
        title: "GroupBox"
        SState { caption: "automatic"; SGroupBox { width: 280; label: "Друк"; SText { text: "Папір: A4" } SText { text: "Копій: 1" } } }
        SState { caption: "назва всередині"; SGroupBox { width: 280; groupBoxStyle: "inside"; label: "Мережа"; icon: "wifi"; SText { text: "Під'єднано" } SButton { text: "Змінити"; controlSize: "small"; intent: "change" } } }
        SState { caption: "без назви, вимкнений"; SGroupBox { width: 240; enabled: false; SText { text: "Вміст" } } }
        SState { caption: "divided, footer"; SGroupBox { width: 240; divided: true; label: "Екран"; footer: "Зміни діють одразу."; SText { text: "Яскравість: 80 %" } SText { text: "Масштаб: 1,25" } SText { text: "Частота: 120 Гц" } } }
    }
}
