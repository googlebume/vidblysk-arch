import QtQuick
import "../kit"

SPage {
    id: page
    title: "List"
    lead: "Клацни рядок, далі стрілки, Shift, Ctrl, літери. Потягни рядок убік, щоб побачити дії."
    readonly property bool narrow: width < 860
    readonly property var mail: [
        { id: "fav", header: "Вибране", collapsible: true, rows: [{ id: "in", title: "Вхідні", icon: "inbox", badge: 12 }, { id: "vip", title: "VIP", icon: "star", tint: Theme.yellow, badge: 2 }, { id: "flag", title: "З прапорцем", icon: "flag", tint: Theme.orange }] },
        { id: "box", header: "Скриньки", collapsible: true, rows: [{ id: "dr", title: "Чернетки", icon: "draft", badge: 1 }, { id: "se", title: "Надіслані", icon: "send" }, { id: "ju", title: "Спам", icon: "report", disabled: true }, { id: "tr", title: "Кошик", icon: "delete" }] }
    ]
    readonly property var names: ["Андрій Бойко", "Богдана Гнатюк", "Василь Дорош", "Галина Єременко", "Дмитро Жук", "Євген Зінчук", "Жанна Іваненко", "Зоряна Коваль", "Ірина Лисенко", "Кирило Мороз"]

    SExample {
        id: styles
        title: ".listStyle(…)"
        note: "Вибір стає сірим, коли список або вікно втрачає фокус."
        readonly property real cell: page.narrow ? (page.width - 56 - 36 - 14) / 2 : (Math.min(page.width - 56, 980) - 36 - 28) / 3
        Repeater {
            model: ["automatic", "plain", "inset", "insetGrouped", "sidebar", "bordered"]
            SState {
                id: st
                required property string modelData
                caption: "." + modelData + (modelData === "bordered" ? "(alternatesRowBackgrounds: true)" : "")
                SList {
                    objectName: "style-" + st.modelData
                    label: st.modelData
                    width: styles.cell; height: 270
                    listStyle: st.modelData
                    selectionMode: "multiple"
                    sections: page.mail
                    selection: st.modelData === "sidebar" ? ["in"] : ["vip", "flag"]
                }
            }
        }
    }
    SExample {
        id: many
        title: "List(selection: $set), 10 000 рядків"
        note: "Протягни по рядках, щоб вибрати кілька; Ctrl+A бере всі. Набери «рядок 77», щоб перейти."
        SList {
            id: big
            objectName: "big"
            width: parent.width; height: 230
            selectionMode: "multiple"
            listStyle: "bordered"
            rows: Array.from({ length: 10000 }, (_, i) => ({ id: "r" + i, title: "Рядок " + (i + 1), icon: "description", value: ((i * 37) % 900 + 10) + " КБ" }))
        }
        result: `Вибрано: ${big.selection.length} з ${big.count}`
    }
    SExample {
        title: ".onMove, .onDelete, .swipeActions, перейменування"
        note: "Тягни рядок угору чи вниз, щоб переставити; убік, щоб відкрити дії; до кінця, щоб виконати першу. Подвійне клацання або Enter перейменовує, Delete видаляє, Ctrl+Z повертає."
        SList {
            id: tasks
            objectName: "tasks"
            width: parent.width; height: 280
            listStyle: "insetGrouped"
            selectionMode: "multiple"
            canMove: true; canDelete: true; canRename: true
            property string last: ""
            swipeActions: row => ({
                leading: [{ id: "pin", text: "Закріпити", icon: "keep", tint: Theme.orange }],
                trailing: [{ id: "delete", text: "Видалити", icon: "delete", role: "destructive" }, { id: "flag", text: "Прапорець", icon: "flag", tint: Theme.indigo }]
            })
            onSwipeAction: (id, action) => last = `${action}: ${id}`
            onMoved: (ids, section, index) => last = `переставлено ${ids.length} у «${section}», місце ${index + 1}`
            onDeleted: ids => last = `видалено ${ids.length}`
            onRenamed: (id, title) => last = `нова назва: ${title}`
            sections: [
                { id: "today", header: "Сьогодні", footer: "Рядки можна переносити між розділами.", rows: [{ id: "t1", title: "Відповісти на листи", icon: "mail" }, { id: "t2", title: "Зустріч із командою", subtitle: "11:30, переговорна", icon: "groups" }, { id: "t3", title: "Оновити звіт", icon: "bar_chart", badge: 3 }] },
                { id: "later", header: "Згодом", rows: [{ id: "t4", title: "Записатися до лікаря", icon: "stethoscope" }, { id: "t5", title: "Закріплений рядок", icon: "lock", moveDisabled: true, deleteDisabled: true, tint: Theme.gray }, { id: "t6", title: "Купити квитки", icon: "train" }] }
            ]
        }
        SButton { text: "Видалити вибране"; icon: "delete"; intent: "destructive"; enabled: tasks.selection.length > 0; onTriggered: tasks.deleteRows(tasks.selection) }
        SButton { text: "Повернути"; icon: "undo"; intent: ""; enabled: tasks.canUndo; onTriggered: tasks.undo() }
        SButton { text: "Повторити"; icon: "redo"; enabled: tasks.canRedo; onTriggered: tasks.redo() }
        result: tasks.last
    }
    SExample {
        title: "Section: .headerProminence, .listSectionIndexVisibility, липкі заголовки"
        note: "Заголовок лишається вгорі, доки видно його розділ. Літери справа ведуть до розділу."
        SState {
            caption: ".plain, .sectionIndexLabel"
            SList {
                objectName: "people"
                width: styles.cell; height: 260
                listStyle: "plain"
                sectionIndexVisible: true
                sections: page.names.map((n, i) => ({ id: "s" + i, header: n.charAt(0), rows: [0, 1, 2, 3].map(k => ({ id: "p" + i + "-" + k, title: k ? n.split(" ")[0] + " " + page.names[(i + k) % 10].split(" ")[1] : n })) }))
            }
        }
        SState {
            caption: ".headerProminence(.increased)"
            SList { width: styles.cell; height: 260; listStyle: "sidebar"; headerProminence: "increased"; sections: page.mail; collapsed: ["box"] }
        }
        SState {
            caption: "розділ із поясненням і значенням"
            SList {
                width: styles.cell; height: 260; listStyle: "insetGrouped"; selectionMode: "none"
                sections: [{ id: "a", header: "Сховище", headerValue: "512 ГБ", footer: "Дані оновлено щойно. Довге пояснення переходить на новий рядок.", rows: [{ id: "1", title: "Програми", value: "120 ГБ", icon: "apps" }, { id: "2", title: "Фото", value: "84 ГБ", icon: "photo", tint: Theme.pink }, { id: "3", title: "Докладніше", link: true, icon: "info", tint: Theme.gray }] }]
            }
        }
    }
    SExample {
        title: ".badge, .badgeProminence, .listItemTint, .listRowSeparator, .listRowBackground"
        SState {
            caption: "badge"
            SList {
                width: styles.cell; height: 210
                rows: [{ id: "1", title: "decreased", badge: 4, badgeProminence: "decreased" }, { id: "2", title: "standard", badge: 4 }, { id: "3", title: "increased", badge: 128, badgeProminence: "increased" }, { id: "4", title: "текст", badge: "нове" }, { id: "5", title: "позначка", checked: true }, { id: "6", title: "вимкнений", badge: 1, disabled: true }]
                selection: ["3"]
            }
        }
        SState {
            caption: "separator, background"
            SList {
                width: styles.cell; height: 210; listStyle: "plain"
                rows: [{ id: "1", title: "Звичайна риска" }, { id: "2", title: "Своя барва риски", separatorTint: Theme.red }, { id: "3", title: "Без риски", separator: false }, { id: "4", title: "Риска від краю", separatorInset: 0 }, { id: "5", title: "Своє тло", background: Qt.alpha(Theme.green, 0.25) }, { id: "6", title: "Не вибирається", selectionDisabled: true }]
            }
        }
        SState {
            caption: "rowSpacing, itemTint, controlSize: large"
            SList { width: styles.cell; height: 210; rowSpacing: 6; itemTint: Theme.purple; controlSize: "large"; rowSeparator: "hidden"; rows: page.mail[0].rows.map(r => ({ id: r.id, title: r.title, icon: r.icon })); selection: ["vip"] }
        }
    }
    SExample {
        id: feed
        title: ".refreshable, довантаження, порожній стан"
        note: "Прокрути вгору за край, щоб оновити (або Ctrl+R). Унизу наступні рядки підвантажуються самі."
        property int made: 14
        SState {
            caption: ".refreshable"
            SList {
                id: fresh
                objectName: "fresh"
                width: styles.cell; height: 220
                refreshable: true
                property int times: 0
                rows: Array.from({ length: 12 }, (_, i) => ({ id: "f" + (i - times), title: "Новина " + (i + 1 + (i < times ? 0 : 0)), subtitle: i < times ? "щойно" : "учора", icon: "article" }))
                onRefresh: answer.start()
                Timer { id: answer; interval: 1200; onTriggered: { fresh.times++; fresh.refreshing = false; } }
            }
        }
        SState {
            caption: "довантаження"
            SList {
                id: endless
                objectName: "endless"
                width: styles.cell; height: 220
                hasMore: feed.made < 60
                rows: Array.from({ length: feed.made }, (_, i) => ({ id: "m" + i, title: "Запис " + (i + 1) }))
                onLoadMore: next.start()
                Timer { id: next; interval: 900; onTriggered: { feed.made += 14; endless.loadingMore = false; } }
            }
        }
        SState {
            caption: "порожній і перше завантаження"
            Column {
                spacing: 8
                SList { width: styles.cell; height: 130; listStyle: "bordered"; alternatingRowBackgrounds: false; placeholder: Component { SContentUnavailable { title: "Немає листів"; icon: "inbox"; description: "Нові листи з'являться тут." } } }
                SList { width: styles.cell; height: 82; listStyle: "bordered"; alternatingRowBackgrounds: false; loading: true }
            }
        }
    }
    SExample {
        title: ".dropDestination: між рядками"
        note: "Перетягни картку у список: риска показує місце."
        Item {
            width: parent.width; height: 200
            Column {
                spacing: 8
                Repeater {
                    model: [["Картка А", "style"], ["Картка Б", "extension"]]
                    Item {
                        id: home
                        required property var modelData
                        width: 130; height: 34
                        Rectangle {
                            id: chip
                            objectName: "chip" + home.modelData[0]
                            property string text: home.modelData[0]
                            property string glyph: home.modelData[1]
                            width: 130; height: 34; radius: Theme.radius.control
                            color: chipMouse.pressed ? Theme.fillPressed : chipMouse.containsMouse ? Theme.fillHover : Theme.fill
                            z: 20
                            SIcon { x: 9; anchors.verticalCenter: parent.verticalCenter; name: chip.glyph; color: Theme.accent }
                            SText { x: 32; anchors.verticalCenter: parent.verticalCenter; text: chip.text }
                            Drag.active: chipMouse.drag.active
                            Drag.hotSpot: Qt.point(16, 17)
                            Behavior on x { enabled: !chipMouse.drag.active; SSpring {} }
                            Behavior on y { enabled: !chipMouse.drag.active; SSpring {} }
                            MouseArea { id: chipMouse; anchors.fill: parent; hoverEnabled: true; preventStealing: true; drag.target: chip; drag.threshold: 3; onReleased: { chip.Drag.drop(); chip.x = 0; chip.y = 0; } }
                        }
                    }
                }
            }
            SList {
                id: box
                objectName: "box"
                x: 170; width: parent.width - 170; height: parent.height
                listStyle: "bordered"
                acceptsDrops: true
                z: -1
                property int made: 0
                rows: [{ id: "d1", title: "Перший", icon: "looks_one" }, { id: "d2", title: "Другий", icon: "looks_two" }, { id: "d3", title: "Третій", icon: "looks_3" }]
                onDropped: (section, index, drop) => insertRow(section, index, { id: "new" + made++, title: drop.source.text, icon: drop.source.glyph })
            }
        }
    }
    SExample {
        title: "List із власним рядком"
        note: "rowDelegate малює рядок, вибір і клавіатура лишаються від List."
        SList {
            width: parent.width; height: 170
            rowHeight: 52 * Math.max(1, Theme.textScale * 0.9)
            rows: page.names.map((n, i) => ({ id: "n" + i, title: n, subtitle: ["у мережі", "зайнятий", "не в мережі"][i % 3], tint: [Theme.green, Theme.orange, Theme.gray][i % 3] }))
            selection: ["n0"]
            rowDelegate: Component {
                Item {
                    id: person
                    required property var line
                    anchors.fill: parent
                    Rectangle { id: face; x: person.line.lead; anchors.verticalCenter: parent.verticalCenter; width: 34; height: 34; radius: 17; color: person.line.strong ? Qt.alpha(person.line.ink, 0.25) : Theme.fill
                        SText { anchors.centerIn: parent; text: (person.line.row.title ?? "").split(" ").map(w => w.charAt(0)).join(""); emphasized: true; color: person.line.ink }
                        Rectangle { x: 24; y: 24; width: 10; height: 10; radius: 5; color: person.line.row.tint ?? Theme.gray; border.width: 1.5; border.color: Theme.contentBg } }
                    Column { x: face.x + 44; anchors.verticalCenter: parent.verticalCenter
                        SText { text: person.line.row.title ?? ""; emphasized: true; color: person.line.ink }
                        SText { text: person.line.row.subtitle ?? ""; style: "subheadline"; color: person.line.ink2 } }
                }
            }
        }
    }
    SExample {
        title: "List(selection: ).disabled(true)"
        SList { width: styles.cell; height: 100; enabled: false; listStyle: "bordered"; rows: page.mail[0].rows; selection: ["vip"] }
    }
}
