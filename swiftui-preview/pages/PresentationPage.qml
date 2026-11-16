import QtQuick
import "../kit"

SPage {
    id: page
    title: "Sheet, Alert, Popover"
    lead: "Відкрий, закрий на півдорозі, натисни Esc або Return, пройди клавішею Tab. Фокус повертається туди, звідки відкрили."
    property string answer: "Відповідей ще немає"
    property string dropped: "Файлів ще не вибрано"

    component Lines: Column { // Some content for a sheet
        property string heading
        property string text
        spacing: 8
        SText { text: parent.heading; style: "title3"; emphasized: true; width: parent.width; wrapMode: Text.Wrap }
        SText { text: parent.text; level: "secondary"; width: parent.width; wrapMode: Text.Wrap; lineHeight: 1.15 }
    }

    SExample {
        title: ".sheet(isPresented:)"
        note: "Виїжджає з-під заголовка вікна або виростає з кнопки. Вікно під ним темніє і не реагує."
        SButton { text: "З-під заголовка"; onTriggered: plainSheet.present() }
        SButton { id: growButton; text: "З кнопки"; onTriggered: grownSheet.present() }
        SButton { text: "Аркуш над аркушем"; onTriggered: { plainSheet.present(); nested.present(); } }
        SButton { text: "Незбережений ввід"; onTriggered: noteSheet.present() }
        result: page.answer
    }
    SExample {
        title: ".presentationSizing(…), .presentationPlacement(…)"
        Repeater { model: ["fitted", "form", "page"]; SButton { required property string modelData; text: "." + modelData; onTriggered: { sized.sizing = modelData; sized.placement = "automatic"; sized.present(); } } }
        Repeater { model: ["center", "leading", "trailing"]; SButton { required property string modelData; text: "." + modelData; onTriggered: { sized.sizing = "form"; sized.placement = modelData; sized.present(); } } }
    }
    SExample {
        title: ".presentationDetents([.height(180), .medium, .large])"
        note: "Тягни аркуш мишею: він іде за вказівником, кинутий вниз закривається, над верхнім краєм опирається. Клік по смужці міняє висоту, стрілки теж."
        SButton { text: "Три висоти"; onTriggered: detentSheet.present() }
        SButton { text: "Вікно під ним живе"; onTriggered: freeSheet.present() }
        SButton { text: "Скляний"; onTriggered: glassSheet.present() }
        SButton { text: ".interactiveDismissDisabled()"; onTriggered: lockedSheet.present() }
    }
    SExample {
        title: ".alert(_:isPresented:actions:message:)"
        note: "Return натискає головну кнопку, Esc скасовує."
        SButton { id: oneAlertButton; text: "Одна кнопка"; onTriggered: { oneAlert.source = oneAlertButton; oneAlert.present(); } }
        SButton { id: twoAlertButton; text: "Дві"; onTriggered: { twoAlert.source = twoAlertButton; twoAlert.present(); } }
        SButton { id: threeAlertButton; text: "Три"; onTriggered: { threeAlert.source = threeAlertButton; threeAlert.present(); } }
        SButton { id: deleteAlertButton; text: "Видалення"; buttonRole: "destructive"; onTriggered: { deleteAlert.source = deleteAlertButton; deleteAlert.present(); } }
        SButton { id: fieldAlertButton; text: "З полем"; onTriggered: { fieldAlert.source = fieldAlertButton; fieldAlert.present(); } }
        SButton { text: "«Більше не питати»"; onTriggered: suppressAlert.isSuppressed ? page.answer = "Питання вимкнено, дію виконано одразу" : suppressAlert.present() }
        SButton { id: detailAlertButton; text: "З подробицями"; onTriggered: { detailAlert.source = detailAlertButton; detailAlert.present(); } }
        result: page.answer
    }
    SExample {
        title: ".confirmationDialog(_:isPresented:titleVisibility:)"
        note: "Вибір щодо щойно зробленої дії. Виростає з кнопки, «Скасувати» додається саме."
        SButton { id: draftButton; text: "Закрити чернетку"; onTriggered: draftDialog.present() }
        SButton { id: trashButton; text: "Очистити смітник"; icon: "delete"; onTriggered: trashDialog.present() }
        result: page.answer
    }
    SExample {
        title: ".popover(isPresented:attachmentAnchor:arrowEdge:)"
        note: "Витікає з кнопки краплею й повертається в неї, їде за кнопкою під час прокрутки, переходить на інший бік, коли немає місця. Клік повз закриває. Останній можна відтягнути від кнопки, тоді він стане панеллю."
        Repeater { model: ["top", "bottom", "leading", "trailing"]; SButton { id: edgeButton; required property string modelData; text: "." + modelData; onTriggered: { edgePopover.source = edgeButton; edgePopover.arrowEdge = modelData; edgePopover.present(); } } }
        SButton { id: growingButton; text: "Змінює розмір"; onTriggered: growingPopover.present() }
        SButton { id: tearButton; text: "Відривний"; icon: "open_in_new"; onTriggered: tearPopover.present() }
    }
    SExample {
        title: ".help(_:)"
        note: "Затримай вказівник: підказка з’явиться через мить. Над сусідніми кнопками вже без затримки."
        Repeater {
            model: [["format_bold", "Жирний"], ["format_italic", "Курсив"], ["format_underlined", "Підкреслений"], ["ios_share", "Поділитися документом з іншими людьми або надіслати його в іншу програму"]]
            SButton { id: tool; required property var modelData; icon: modelData[0]; label: modelData[1]; SHelpTag { text: tool.modelData[1]; target: tool } }
        }
    }
    SExample {
        title: ".fullScreenCover(isPresented:)"
        SButton { text: "Знизу"; onTriggered: { cover.source = null; cover.present(); } }
        Rectangle {
            id: photo
            width: 120; height: 76; radius: Theme.radius.card
            gradient: Gradient { GradientStop { position: 0; color: Theme.indigo } GradientStop { position: 1; color: Theme.pink } }
            SControl { anchors.fill: parent; label: "Відкрити фото"; onClicked: { cover.source = photo; cover.present(); } SFocusRing { shown: parent.focusVisible; targetRadius: photo.radius }
                SIcon { anchors.centerIn: parent; name: "open_in_full"; color: "#ffffff" } }
        }
    }
    SExample {
        title: "UtilityWindow, NSPanel (HUD)"
        note: "Панель плаває над вікном і не заважає йому. Тягни за заголовок, кинь до краю."
        SButton { text: "Панель"; toggled: utility.isPresented; onTriggered: utility.isPresented = !utility.isPresented }
        SButton { text: "HUD"; toggled: hud.isPresented; onTriggered: hud.isPresented = !hud.isPresented }
    }
    SExample {
        title: "Сповіщення"
        note: "Старіші зливаються з новішим в одне тіло. «З діями» вилітає краплею з самої кнопки. Наведи вказівник, щоб розкрити й зупинити час, змахни вправо, щоб прибрати."
        SButton { text: "Надіслати"; onTriggered: page.notify() }
        SButton { id: actionNote; text: "З діями"; onTriggered: banner.post({ source: actionNote, title: "Зустріч за 10 хвилин", body: "Огляд дизайну, кімната 4", icon: "event", tint: Theme.red, duration: 0, actions: [{ text: "Відкласти", action: () => page.answer = "Відкладено" }, { text: "Приєднатися", action: () => page.answer = "Приєднано" }] }) }
        SButton { text: "Прибрати всі"; enabled: banner.count > 0; onTriggered: banner.closeAll() }
        result: page.answer
    }
    SExample {
        title: ".fileImporter, .fileExporter, .fileMover"
        note: "Дерево файлів вигадане, справжніх файлів діалог не чіпає."
        SButton { text: "Один файл"; onTriggered: page.ask({ mode: "importer" }) }
        SButton { text: "Кілька зображень"; onTriggered: page.ask({ mode: "importer", types: ["image"], many: true, message: "Вибери зображення для альбому" }) }
        SButton { text: "Зберегти"; onTriggered: page.ask({ mode: "exporter" }) }
        SButton { text: "Перемістити"; onTriggered: page.ask({ mode: "mover" }) }
        SButton { text: "Приховані й пакети"; onTriggered: page.ask({ mode: "importer", hidden: true }) }
        result: page.dropped
    }
    SExample {
        title: ".opacity(_:), .hidden(), .disabled(_:), .redacted(reason:)"
        SState { caption: "opacity(0.5)"; SButton { text: "Кнопка"; opacity: 0.5 } }
        SState { caption: "hidden(): місце лишається"; SButton { text: "Кнопка"; opacity: 0; enabled: false } }
        SState { caption: "disabled(true)"; SButton { text: "Кнопка"; enabled: false } }
        SState { caption: "redacted(.placeholder)"; SFieldRedacted { id: redacted; width: 170; Lines { width: 170; heading: "Заголовок"; text: "Два рядки тексту під заголовком" } } }
    }

    // Everything below is presented over the window
    SSheet {
        id: plainSheet
        label: "Новий альбом"
        Column {
            width: plainSheet.contentWidth; spacing: 16
            Lines { width: parent.width; heading: "Новий альбом"; text: "Аркуш займає лише стільки місця, скільки потрібно. Tab ходить по колу й не виходить за його межі." }
            SAlertField { width: parent.width; prompt: "Назва альбому" }
            Row {
                anchors.right: parent.right; spacing: 8
                SButton { text: "Ще один аркуш"; controlSize: "large"; borderShape: "capsule"; onTriggered: nested.present() }
                SButton { text: "Скасувати"; controlSize: "large"; borderShape: "capsule"; onTriggered: plainSheet.dismiss() }
                SButton { text: "Створити"; controlSize: "large"; borderShape: "capsule"; isDefault: true; onTriggered: { page.answer = "Альбом створено"; plainSheet.dismiss(); } }
            }
        }
    }
    SSheet {
        id: nested
        sizing: "fitted"
        label: "Другий аркуш"
        Column {
            spacing: 16
            Lines { width: 260; heading: "Другий аркуш"; text: "Перший відійшов назад і чекає." }
            SButton { text: "Готово"; controlSize: "large"; borderShape: "capsule"; isDefault: true; width: 260; onTriggered: nested.dismiss() }
        }
    }
    SSheet {
        id: grownSheet
        source: growButton
        label: "З кнопки"
        Column {
            width: grownSheet.contentWidth; spacing: 16
            Lines { width: parent.width; heading: "Виріс із кнопки"; text: "І повернеться в неї. Закрий його, поки він ще росте." }
            SButton { text: "Закрити"; controlSize: "large"; borderShape: "capsule"; isDefault: true; anchors.right: parent.right; onTriggered: grownSheet.dismiss() }
        }
    }
    SSheet {
        id: noteSheet
        readonly property bool dirty: noteField.text !== ""
        label: "Нотатка"
        interactiveDismissDisabled: dirty
        onPresented: noteField.text = ""
        initialFocus: noteField
        onDismissAttempted: discard.present()
        Column {
            width: noteSheet.contentWidth; spacing: 16
            Lines { width: parent.width; heading: "Нотатка"; text: "Напиши щось і натисни Esc: аркуш спитає, що робити з текстом. Порожній закриється одразу." }
            SAlertField { id: noteField; width: parent.width; prompt: "Текст" }
            Row {
                anchors.right: parent.right; spacing: 8
                SButton { text: "Скасувати"; controlSize: "large"; borderShape: "capsule"; onTriggered: noteSheet.requestDismiss() }
                SButton { text: "Зберегти"; controlSize: "large"; borderShape: "capsule"; isDefault: true; enabled: noteSheet.dirty; onTriggered: { page.answer = "Збережено: " + noteField.text; noteSheet.dismiss(); } }
            }
        }
        SConfirmationDialog {
            id: discard
            title: "Зберегти нотатку?"
            message: "Якщо не зберегти, текст зникне."
            choices: [{ text: "Зберегти", action: () => { page.answer = "Збережено: " + noteField.text; noteSheet.dismiss(); } }, { text: "Відкинути", role: "destructive", action: () => { page.answer = "Відкинуто"; noteSheet.dismiss(); } }]
        }
    }
    SSheet {
        id: sized
        label: "Розмір"
        Column {
            width: sized.sizing === "fitted" ? 300 : sized.contentWidth; spacing: 16
            Lines { width: parent.width; heading: `.presentationSizing(.${sized.sizing})`; text: "fitted береться від вмісту, form завширшки 520, page займає більшість вікна. leading і trailing стають збоку на всю висоту." }
            SButton { text: "Закрити"; controlSize: "large"; borderShape: "capsule"; isDefault: true; anchors.right: parent.right; onTriggered: sized.dismiss() }
        }
    }
    component Places: Column {
        id: places
        property var owner
        spacing: 2
        width: owner.contentWidth
        SText { text: "Місця поруч"; style: "title3"; emphasized: true; bottomPadding: 8 }
        Repeater {
            model: ["Кав’ярня «Зерно»", "Книгарня", "Парк над річкою", "Музей техніки", "Пекарня", "Кінотеатр", "Ботанічний сад", "Майстерня велосипедів", "Ринок", "Оглядовий майданчик", "Бібліотека", "Басейн", "Вокзал", "Галерея"]
            Item {
                required property string modelData
                required property int index
                width: places.width; height: 40
                Rectangle { width: 28; height: 28; radius: 14; y: 6; color: Theme.system(["orange", "blue", "green", "purple", "brown", "pink"][parent.index % 6]); SIcon { anchors.centerIn: parent; name: "location_on"; size: 17; filled: true; color: "#ffffff" } }
                SText { x: 40; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData }
                Rectangle { x: 40; y: parent.height - 1; width: parent.width - 40; height: 1; color: Theme.separator }
            }
        }
    }
    SSheet { id: detentSheet; label: "Місця"; detents: [180, "medium", "large"]; selectedDetent: 1; Places { owner: detentSheet } }
    SSheet { id: freeSheet; label: "Місця"; detents: [140, "medium"]; backgroundInteraction: 1; contentInteraction: "scrolls"; Places { owner: freeSheet } }
    SSheet { id: glassSheet; label: "Місця"; detents: [{ fraction: 0.35 }, "large"]; background: "glass"; cornerRadius: 30; Places { owner: glassSheet } }
    SSheet {
        id: lockedSheet
        label: "Умови"
        detents: ["medium"]
        dragIndicator: "visible"
        interactiveDismissDisabled: true
        Column {
            width: lockedSheet.contentWidth; spacing: 16
            Lines { width: parent.width; heading: "Потрібна відповідь"; text: "Потягни вниз: аркуш опирається й повертається. Закриває лише кнопка." }
            SButton { text: "Погоджуюся"; controlSize: "large"; borderShape: "capsule"; isDefault: true; onTriggered: lockedSheet.dismiss() }
        }
    }

    SAlert { id: oneAlert; title: "Експорт завершено"; message: "Файл лежить у теці «Документи»."; dialogIcon: "check_circle"; dialogIconColor: Theme.green; onTriggered: page.answer = "OK" }
    SAlert { id: twoAlert; title: "Увімкнути синхронізацію?"; message: "Нотатки з’являться на всіх твоїх пристроях."; actions: [{ text: "Увімкнути", action: () => page.answer = "Увімкнено" }, { text: "Не зараз", role: "cancel", action: () => page.answer = "Не зараз" }] }
    SAlert { id: threeAlert; title: "Зберегти зміни в «Звіт»?"; message: "Якщо не зберегти, зміни зникнуть."; actions: [{ text: "Зберегти", action: () => page.answer = "Збережено" }, { text: "Не зберігати", role: "destructive", action: () => page.answer = "Не збережено" }, { text: "Скасувати", role: "cancel", action: () => page.answer = "Скасовано" }] }
    SAlert { id: deleteAlert; title: "Стерти диск «Архів»?"; message: "Усі файли на ньому зникнуть. Повернути їх не можна."; severity: "critical"; dialogIcon: "hard_drive"; dialogIconColor: Theme.gray; actions: [{ text: "Стерти", role: "destructive", action: () => page.answer = "Стерто" }, { text: "Скасувати", role: "cancel", action: () => page.answer = "Диск цілий" }] }
    SAlert { id: fieldAlert; title: "Перейменувати теку"; message: "Назву побачать усі, хто має доступ."; fieldPrompt: "Нова назва"; dialogIcon: "folder"; actions: [{ text: "Готово", enabled: fieldAlert.fieldText.trim() !== "", action: () => page.answer = "Нова назва: " + fieldAlert.fieldText }, { text: "Скасувати", role: "cancel" }] }
    SAlert { id: suppressAlert; title: "Перемістити в смітник?"; message: "Звідти файл можна повернути."; suppressionTitle: "Більше не питати"; actions: [{ text: "Перемістити", action: () => page.answer = "Переміщено" }, { text: "Скасувати", role: "cancel", action: () => { suppressAlert.isSuppressed = false; page.answer = "Скасовано"; } }] }
    SAlert { id: detailAlert; title: "Не вдалося під’єднатися"; message: "Перевір мережу та спробуй ще раз."; severity: "critical"; dialogIcon: "wifi_off"; dialogIconColor: Theme.blue; details: "GET https://example.org/feed\nкод 503, спроба 3 з 3\nчас очікування 30 с"; actions: [{ text: "Ще раз", action: () => page.answer = "Спроба" }, { text: "Скасувати", role: "cancel" }] }

    SConfirmationDialog { id: draftDialog; source: draftButton; title: "Що зробити з чернеткою?"; choices: [{ text: "Зберегти чернетку", action: () => page.answer = "Чернетку збережено" }, { text: "Видалити чернетку", role: "destructive", action: () => page.answer = "Чернетку видалено" }] }
    SConfirmationDialog { id: trashDialog; source: trashButton; title: "Очистити смітник?"; message: "24 файли зникнуть назавжди."; severity: "critical"; choices: [{ text: "Очистити", isDefault: true, action: () => page.answer = "Смітник порожній" }] }

    SPopover {
        id: edgePopover
        label: "Подія"
        Lines { width: 220; heading: "Огляд дизайну"; text: `Стрілка торкається кнопки. Бажаний бік: .${edgePopover.arrowEdge}, зайнятий: .${edgePopover.usedEdge}.` }
    }
    SPopover {
        id: growingPopover
        source: growingButton
        label: "Подробиці"
        property bool more: false
        Column {
            width: growingPopover.more ? 300 : 210; spacing: 10
            Lines { width: parent.width; heading: "Коротко"; text: growingPopover.more ? "Той самий поповер став більшим, а не замінився новим. Стрілка лишилася на кнопці, край відсунувся плавно." : "Є ще що сказати." }
            SButton { text: growingPopover.more ? "Менше" : "Більше"; onTriggered: growingPopover.more = !growingPopover.more }
        }
    }
    SPopover {
        id: tearPopover
        source: tearButton
        arrowEdge: "top"
        detachable: true
        label: "Відривний"
        Lines { width: 220; heading: tearPopover.detached ? "Тепер це панель" : "Потягни мене"; text: tearPopover.detached ? "Вікно під нею працює. Закриває кнопка в куті або Esc." : "Спершу стрілка тримає, потім відпускає." }
    }

    SFullScreenCover {
        id: cover
        label: "Фото"
        Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: Theme.indigo } GradientStop { position: 1; color: Theme.pink } } }
        Column {
            anchors.centerIn: parent; spacing: 14
            SText { text: "На все вікно"; style: "largeTitle"; emphasized: true; color: "#ffffff"; anchors.horizontalCenter: parent.horizontalCenter }
            SButton { text: "Закрити"; controlSize: "extraLarge"; borderShape: "capsule"; buttonStyle: "borderedProminent"; anchors.horizontalCenter: parent.horizontalCenter; onTriggered: cover.dismiss() }
        }
    }
    SPanel {
        id: utility
        title: "Шрифт"
        resizable: true
        Column {
            width: utility.panelWidth - 24; spacing: 8
            Repeater { model: ["Звичайний", "Напівжирний", "Жирний"]
                SControl { id: face; required property string modelData; required property int index; width: parent.width; height: 26; label: modelData
                    onClicked: page.answer = "Шрифт: " + modelData
                    Rectangle { anchors.fill: parent; radius: Theme.radius.small; color: face.down ? Theme.fillPressed : face.hovered ? Theme.fill : "transparent"; SFocusRing { shown: face.focusVisible } }
                    SText { x: 8; anchors.verticalCenter: parent.verticalCenter; text: face.modelData; weight: [400, 600, 700][face.index] } } }
        }
    }
    SPanel {
        id: hud
        title: "Корекція"
        panelStyle: "hud"
        position: Qt.point(270, 90)
        panelWidth: 220
        Column {
            width: parent.width; spacing: 8
            Repeater { model: [["Експозиція", "+0,3"], ["Контраст", "12"], ["Насиченість", "−4"]]
                Item { required property var modelData; width: parent.width; height: 18
                    SText { text: parent.modelData[0]; color: hud.ink2 } SText { anchors.right: parent.right; text: parent.modelData[1]; color: hud.ink; emphasized: true } } }
        }
    }
    SNotificationBanner { id: banner }
    property int sent: 0
    function notify(): void {
        const set = [["Марія", "Глянь, будь ласка, на нові іконки, коли матимеш хвилину", "chat", Theme.green], ["Оновлення", "Нова версія готова до встановлення", "system_update", Theme.gray], ["Нагадування", "Полити квіти", "checklist", Theme.orange], ["Музика", "Зараз грає новий альбом", "music_note", Theme.pink]];
        const n = set[sent++ % set.length];
        banner.post({ title: n[0], body: n[1], icon: n[2], tint: n[3], action: () => page.answer = "Відкрито: " + n[0] });
    }

    readonly property var fakeTree: ({ name: "/", kind: "folder", children: [
        { name: "Документи", kind: "folder", date: "2026-12-20", children: [
            { name: "Звіт.pdf", kind: "pdf", size: 840, date: "2026-12-18" }, { name: "План на рік.txt", kind: "text", size: 12, date: "2026-12-01" },
            { name: "Договори", kind: "folder", date: "2026-11-11", children: [{ name: "Оренда.pdf", kind: "pdf", size: 310, date: "2026-02-03" }] },
            { name: "Обкладинка.png", kind: "image", size: 2210, date: "2026-12-15" }, { name: "Нотатки.txt", kind: "text", size: 4, date: "2026-12-22" }, { name: ".чернетка", kind: "text", size: 1, date: "2026-12-22" }] },
        { name: "Зображення", kind: "folder", date: "2026-12-10", children: Array.from({ length: 14 }, (_, i) => ({ name: `Фото ${String(i + 1).padStart(2, "0")}.jpg`, kind: "image", size: 1800 + i * 137, date: `2026-10-${String(i + 1).padStart(2, "0")}` })) },
        { name: "Завантаження", kind: "folder", date: "2026-12-23", children: [] },
        { name: "Програма.app", kind: "package", size: 51200, date: "2026-09-09", children: [{ name: "Вміст", kind: "folder", date: "2026-09-09", children: [] }] },
        { name: ".налаштування", kind: "folder", date: "2026-08-01", children: [] }, { name: "Прочитай.txt", kind: "text", size: 2, date: "2026-05-05" }] })
    function ask(options: var): void {
        files.mode = options.mode;
        files.allowedContentTypes = options.types ?? [];
        files.allowsMultipleSelection = options.many ?? false;
        files.message = options.message ?? "";
        files.includesHiddenFiles = files.enumeratesPackages = options.hidden ?? false;
        files.defaultDirectory = options.hidden ? "/" : options.types ? "/Зображення" : "/Документи";
        files.present();
    }
    SFileDialog {
        id: files
        tree: page.fakeTree
        favorites: ["/", "/Документи", "/Зображення", "/Завантаження"]
        defaultFilename: "Звіт.pdf"
        onCompleted: paths => page.dropped = ({ importer: "Відкрито: ", exporter: "Збережено: ", mover: "Переміщено до: " })[mode] + paths.join(", ")
        onCancelled: page.dropped = "Скасовано"
    }
    property alias sheets: plainSheet // For tests
}
